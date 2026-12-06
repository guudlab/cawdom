#!/usr/bin/env python3
"""Çıkıp geri girme doğrulaması (uygulama arka plana alınıp geri gelince).

Telefonda uygulama arka plandayken işletim sistemi ağ soketini kapatır. Oda
sahibinin cihazında bu, odanın sessizce ölmesi ve oyuncunun kendi odasında
"Bağlanılıyor..." yazısında kalması demekti. Denetlenen senaryolar:
  1. Tek başına av, uygulama arka plandan döner (`--test-resume-at`): soket
     yenilenir, av ve oyuncunun karakteri olduğu gibi kalır.
  2. Oda sahibi arka plandan döner, odada bir arkadaş vardır: arkadaş
     kendiliğinden geri bağlanır ve aynı yuvada devam eder; av yeniden başlamaz.
  3. Soket yine de sessizce kapanırsa (`--test-socket-loss-at`): oturum açık
     kalmaz, lobiye dönülür.
  4. Avdan ayrılıp yeniden ava çıkma (`--test-rejoin-at`): oyuncu karakterini alır.

Kullanım:
  python3 tools/resume_check.py --godot /path/to/godot
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"


def metrics(text):
    rows = []
    for line in text.splitlines():
        if line.startswith("METRIC "):
            rows.append(dict(part.split("=", 1) for part in line.split()[1:] if "=" in part))
    return rows


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=24660)
    parser.add_argument("--logs", default=str(ROOT / "build" / "resume-logs"))
    args = parser.parse_args()

    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    failed = False

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    def start(name, game_args):
        log = logs / f"{name}.log"
        proc = subprocess.Popen([args.godot, "--headless", "--", *game_args],
                                cwd=GAME, stdout=open(log, "w"), stderr=subprocess.STDOUT, env=env)
        return proc, log

    def finish(proc, log, name):
        try:
            proc.wait(timeout=90)
        except subprocess.TimeoutExpired:
            proc.kill()
            check(False, f"{name} zamanında kapandı")
        return log.read_text(errors="replace")

    def has_avatar(rows, peer):
        return any(r.get("avatar") == peer for r in rows)

    def tick(rows):
        return max((int(r["tick"]) for r in rows if "tick" in r), default=-1)

    # 1. Tek başına av, arka plandan dönüş.
    proc, log = start("solo-resume", ["--solo", f"--port={args.port}", "--test-resume-at=6",
                                      "--metrics-at=12", "--quit-after=14"])
    text = finish(proc, log, "tek başına av")
    rows = metrics(text)
    print("-- tek başına av, uygulama arka plandan döndü")
    check("[session] sunucu soketi yenilendi" in text, "soket yenilendi")
    check(has_avatar(rows, "1"), "oyuncunun karakteri yerinde (\"Bağlanılıyor...\" yok)")
    check(any(r.get("role") == "server" for r in rows), "cihaz hâlâ oda sahibi")
    check(text.count("[hunt] av modu") == 1, "av yeniden başlamadı")
    check(tick(rows) > 300, f"oyun saati durmadı (tick {tick(rows)})")

    # 2. Oda sahibi arka plandan döner, arkadaş geri bağlanır.
    port = args.port + 1
    host, host_log = start("host-resume", ["--solo", f"--port={port}", "--hunt-bot", "--hero=0",
                                           "--test-resume-at=8", "--metrics-at=18", "--quit-after=21"])
    time.sleep(2.0)
    client, client_log = start("client-resume", ["--connect=127.0.0.1", f"--port={port}", "--hunt-bot",
                                                 "--hero=1", "--metrics-at=16", "--quit-after=18"])
    client_text = finish(client, client_log, "arkadaş")
    host_text = finish(host, host_log, "oda sahibi")
    host_rows = metrics(host_text)
    client_rows = metrics(client_text)
    print("-- oda sahibi arka plandan döndü, odada bir arkadaş var")
    check("düşen oyuncu=1" in host_text, "soket yenilendi, arkadaşın bağlantısı düştü")
    check("[roster] yeniden bağlandı: yuva 1" in host_text, "arkadaş aynı yuvaya geri bağlandı")
    check(has_avatar(host_rows, "1"), "oda sahibinin karakteri yerinde")
    check(sum(1 for r in host_rows if "avatar" in r) == 2, "odada yine iki oyuncu var")
    check(host_text.count("[hunt] av modu") == 1, "av yeniden başlamadı")
    check("[session] yeniden bağlandı" in client_text, "arkadaş kendiliğinden geri bağlandı")
    check(sum(1 for r in client_rows if "avatar" in r) == 2, "arkadaş iki oyuncuyu da görüyor")

    # 3. Soket sessizce kapanırsa lobiye dönülür.
    proc, log = start("solo-socket-loss", ["--solo", f"--port={args.port + 2}", "--test-socket-loss-at=6",
                                           "--metrics-at=10", "--quit-after=12"])
    text = finish(proc, log, "soket kaybı")
    rows = metrics(text)
    print("-- soket sessizce kapandı")
    check("[session] Bağlantı koptu, oda kapandı" in text, "oturum kapandı ve nedeni bildirildi")
    check(not any("avatar" in r for r in rows) and tick(rows) == 0, "lobiye dönüldü (takılı kalmadı)")

    # 4. Avdan ayrılıp yeniden ava çıkma.
    proc, log = start("solo-rejoin", ["--solo", f"--port={args.port + 3}", "--test-rejoin-at=6",
                                      "--metrics-at=12", "--quit-after=14"])
    text = finish(proc, log, "yeniden giriş")
    rows = metrics(text)
    print("-- avdan ayrılıp yeniden ava çıkıldı")
    check(text.count("[session] sunucu dinliyor") == 2, "oda ikinci kez açıldı")
    check(has_avatar(rows, "1"), "oyuncu karakterini aldı")
    check(text.count("[hunt] av modu") == 2, "yeni av başladı")

    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + "  (çıkıp geri girme)")
    if failed:
        print(f"loglar: {logs}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
