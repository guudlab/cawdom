#!/usr/bin/env python3
"""Faz 0 ağ doğrulama testi.

Bir headless sunucu ve iki headless bot istemci başlatır; istenirse araya
yapay gecikme ve paket kaybı ekleyen vekili (game/tools/lag_proxy.gd) koyar.
Sonunda sunucu ile istemcilerin aynı dünyayı gördüğünü doğrular:

  * Her karakterin konumu sunucuda ve iki istemcide aynı mı?
  * Kuklaların canı her yerde aynı mı ve hasar gerçekten uygulandı mı?
  * Ölçülen ping, eklenen gecikmeyle tutarlı mı?
  * Yerel tahmin kaç kez ve en fazla ne kadar düzeltildi?

Kullanım:
  python3 tools/net_check.py --godot /path/to/godot --delay 75 --loss 2
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
GAME = REPO / "game"
METRIC = re.compile(r"^METRIC (.*)$")
POSITION_TOLERANCE_M = 0.05
# game/core/balance.gd ile aynı olmalı.
DUMMY_MAX_HEALTH = 500
MELEE_DAMAGE = 20


def parse_metrics(text: str) -> list[dict[str, str]]:
    rows = []
    for line in text.splitlines():
        match = METRIC.match(line.strip())
        if match:
            rows.append(dict(pair.split("=", 1) for pair in match.group(1).split()))
    return rows


def run(args: argparse.Namespace) -> int:
    server_port = args.port
    client_port = server_port
    env = dict(os.environ)
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    procs: list[tuple[str, subprocess.Popen, Path]] = []

    def start(name: str, cmd: list[str]) -> None:
        log_path = logs / f"{name}.log"
        handle = open(log_path, "w")
        proc = subprocess.Popen(cmd, cwd=GAME, stdout=handle, stderr=subprocess.STDOUT, env=env)
        procs.append((name, proc, log_path))

    godot = [args.godot, "--headless"]
    start("server", godot + ["--", "--server", "--training", f"--port={server_port}", "--metrics-at=12.5", "--quit-after=16"])

    proxy = None
    if args.delay > 0 or args.loss > 0:
        client_port = server_port + 1
        proxy_log = open(logs / "proxy.log", "w")
        proxy = subprocess.Popen(
            godot + ["-s", "tools/lag_proxy.gd", "--", f"--listen={client_port}",
                     f"--target=127.0.0.1:{server_port}", f"--delay={args.delay}", f"--loss={args.loss}"],
            cwd=GAME, stdout=proxy_log, stderr=subprocess.STDOUT, env=env)

    time.sleep(1.5)
    for index in (1, 2):
        start(f"client{index}", godot + ["--", "--connect=127.0.0.1", f"--port={client_port}",
                                          "--bot", "--metrics-at=11", "--quit-after=13"])

    failed = False
    for name, proc, _ in procs:
        try:
            proc.wait(timeout=60)
        except subprocess.TimeoutExpired:
            proc.kill()
            print(f"FAIL  {name} zamanında kapanmadı")
            failed = True
    if proxy is not None:
        proxy.terminate()
        proxy.wait(timeout=10)

    metrics = {name: parse_metrics(path.read_text(errors="replace")) for name, _, path in procs}
    for name, rows in metrics.items():
        if not rows:
            print(f"FAIL  {name} ölçüm üretmedi (log: {logs / (name + '.log')})")
            failed = True
    if failed:
        return 1

    def check(ok: bool, message: str) -> None:
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    server_rows = metrics["server"]
    server_avatars = {r["avatar"]: (float(r["x"]), float(r["z"])) for r in server_rows if "avatar" in r}
    server_dummies = {r["dummy"]: int(r["health"]) for r in server_rows if "dummy" in r}
    hits = next((int(r["hits"]) for r in server_rows if "hits" in r), 0)

    check(len(server_avatars) == 2, f"sunucuda 2 karakter var (bulunan: {len(server_avatars)})")
    check(hits > 0, f"sunucu isabet sonuçlandırdı (isabet: {hits})")
    missing = sum(DUMMY_MAX_HEALTH - h for h in server_dummies.values())
    check(missing == hits * MELEE_DAMAGE,
          f"kuklaların kaybettiği can isabetlerle tutarlı ({missing} = {hits} x {MELEE_DAMAGE}; can: {server_dummies})")

    for name in ("client1", "client2"):
        rows = metrics[name]
        avatars = {r["avatar"]: (float(r["x"]), float(r["z"])) for r in rows if "avatar" in r}
        dummies = {r["dummy"]: int(r["health"]) for r in rows if "dummy" in r}
        check(set(avatars) == set(server_avatars), f"{name}: aynı karakterleri görüyor")
        for avatar, (sx, sz) in server_avatars.items():
            if avatar not in avatars:
                continue
            cx, cz = avatars[avatar]
            error = ((cx - sx) ** 2 + (cz - sz) ** 2) ** 0.5
            check(error <= POSITION_TOLERANCE_M, f"{name}: karakter {avatar} konum farkı {error:.4f} m")
        check(dummies == server_dummies, f"{name}: kukla canları sunucuyla aynı ({dummies})")

        stats = next((r for r in rows if "rtt_ms" in r), None)
        check(stats is not None, f"{name}: ağ istatistikleri var")
        if stats is None:
            continue
        rtt = float(stats["rtt_ms"])
        corrections = int(stats["corrections"])
        max_correction = float(stats["max_correction"])
        if args.delay > 0:
            expected = 2 * args.delay
            check(expected * 0.8 <= rtt <= expected * 1.6 + 30,
                  f"{name}: ölçülen ping {rtt:.0f} ms (beklenen yaklaşık {expected} ms)")
        check(max_correction <= args.max_correction,
              f"{name}: tahmin düzeltmesi {corrections} kez, en büyük {max_correction:.3f} m "
              f"(sınır {args.max_correction} m)")

    for name, _, log in procs:
        big = [line for line in log.read_text(errors="replace").splitlines() if "büyük düzeltme" in line]
        for line in big[:8]:
            print(f"bilgi {name}: {line.strip()}")
        text = log.read_text(errors="replace")
        history = text.count("past the history limit")
        panics = text.count("saat sıfırlandı")
        if history or panics:
            print(f"bilgi {name}: geçmiş sınırı aşımı {history}, saat sıfırlama {panics}")
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI")
          + f"  (gecikme tek yön {args.delay} ms, kayıp %{args.loss})")
    return 1 if failed else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"), help="Godot çalıştırılabilir dosyası")
    parser.add_argument("--port", type=int, default=24565)
    parser.add_argument("--delay", type=int, default=0, help="tek yön yapay gecikme (ms)")
    parser.add_argument("--loss", type=float, default=0.0, help="paket kaybı (yüzde)")
    parser.add_argument("--max-correction", type=float, default=1.0,
                        help="yerel tahminde kabul edilen en büyük düzeltme (metre)")
    parser.add_argument("--logs", default=str(REPO / "tmp-test-logs"))
    return run(parser.parse_args())


if __name__ == "__main__":
    sys.exit(main())
