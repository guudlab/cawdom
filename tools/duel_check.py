#!/usr/bin/env python3
"""Dost Düellosu uçtan uca doğrulaması (Faz 4B).

Düello modunda bir sunucu ve birbirine saldıran iki bot istemci çalıştırır.
Sunucu `--hunt-once` ile ilk maç bitince sonuçta bekler. Kontroller:
  - Maç süre dolunca bitti, en az bir oyuncu yere düştü ve yeniden doğdu.
  - Oyuncular birbirine vurdu; skor yere düşme sayısıyla aynı.
  - Botlar sonuçta "Tekrar oyna" dedi; sunucu ikisini de hazır saydı.
  - İstemciler skoru, kazananı, canları ve konumları sunucuyla aynı görüyor.
  - Yerel tahmin düzeltmeleri sınırın altında (yeniden doğma sıçraması sayılmaz).

`--solo` ile tek cihaz oda kurar: rakip bot gelmeli ve maç oynanmalı.
`--size 2` ile 2v2: sunucuya 4 bot istemci bağlanır; `--solo --size 2` ile
tek cihaza 1 yoldaş ve 2 rakip bot gelir.

Kullanım:
  python3 tools/duel_check.py --godot /path/to/godot [--delay 75 --loss 2]
  python3 tools/duel_check.py --godot /path/to/godot --solo [--size 2]
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"


def parse_metrics(text):
    rows = []
    for line in text.splitlines():
        if line.startswith("METRIC "):
            rows.append(dict(part.split("=", 1) for part in line.split()[1:] if "=" in part))
    return rows


def pick(rows, key):
    return next((r for r in rows if key in r), {})


class Checker:
    def __init__(self):
        self.failed = False

    def __call__(self, ok, message):
        print(("ok    " if ok else "FAIL  ") + message)
        self.failed = self.failed or not ok


def check_server(check, server, expect_players):
    duel = pick(server, "duel_phase")
    stats = pick(server, "knockdowns")
    knockdowns = int(stats.get("knockdowns", 0))
    check(duel.get("duel_phase") == "FINISHED" and int(stats.get("matches", 0)) == 1,
          f"maç süre dolunca bitti (durum {duel.get('duel_phase')}, maç {stats.get('matches')})")
    check(int(stats.get("pvp_hits", 0)) > 0, f"oyuncular birbirine vurdu ({stats.get('pvp_hits')} isabet, "
          f"{stats.get('pvp_blocked')} kaçınma/koruma)")
    check(knockdowns >= 1, f"en az bir oyuncu yere düştü ({knockdowns})")
    check(int(stats.get("respawns", 0)) >= 1, f"yere düşen yeniden doğdu ({stats.get('respawns')})")
    score = int(duel.get("score_0", -1)) + int(duel.get("score_1", -1))
    check(score == knockdowns, f"skor yere düşme sayısıyla aynı ({duel.get('score_0')}-{duel.get('score_1')})")
    winner = int(duel.get("winner", -2))
    s0, s1 = int(duel.get("score_0", 0)), int(duel.get("score_1", 0))
    expected = -1 if s0 == s1 else (0 if s0 > s1 else 1)
    check(winner == expected, f"kazanan skora göre doğru ({winner})")
    ready = int(stats.get("duel_ready", -1))
    check(ready == expect_players, f"sonuçta herkes \"Tekrar oyna\" dedi ({ready}/{expect_players})")
    check(int(pick(server, "hits").get("hits", 0)) == 0, "düelloda düşman yok, düşmana isabet yok")
    return duel


def run_solo(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    at = args.duration
    path = logs / "duel-solo.log"
    proc = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", "--duel", f"--duel-size={args.size}",
         f"--duel-seconds={args.match}",
         "--hunt-bot", "--hunt-once", "--hero=0", f"--port={args.port}",
         f"--metrics-at={at}", f"--quit-after={at + 2}"],
        cwd=GAME, stdout=open(path, "w"), stderr=subprocess.STDOUT, env=env)
    try:
        proc.wait(timeout=at + 40)
    except subprocess.TimeoutExpired:
        proc.kill()
        print("FAIL  tek başına düello zamanında kapanmadı")
        return 1
    text = path.read_text(errors="replace")
    rows = parse_metrics(text)
    check = Checker()
    seats = args.size * 2
    for slot in range(1, seats):
        check(f"yapay zekâ takım arkadaşı yuva {slot}" in text, f"tek başına düelloda yuva {slot} bota verildi")
    check(f"yapay zekâ takım arkadaşı yuva {seats}" not in text, f"{seats}. yuvadan fazlası açılmadı")
    check(f"düello modu: {args.size}v{args.size}" in text, f"oda {args.size}v{args.size} açıldı")
    check_server(check, rows, seats)
    print("SONUÇ: " + ("BAŞARISIZ" if check.failed else "BAŞARILI") + f"  (tek başına {args.size}v{args.size}, botlarla)")
    return 1 if check.failed else 0


def run(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    godot = [args.godot, "--headless"]
    procs = []

    def start(name, cmd):
        path = logs / f"duel-{name}.log"
        procs.append((name, subprocess.Popen(cmd, cwd=GAME, stdout=open(path, "w"),
                                             stderr=subprocess.STDOUT, env=env), path))

    server_port = args.port
    client_port = server_port
    at = args.duration
    start("server", godot + ["--", "--server", "--duel", f"--duel-size={args.size}",
                             f"--duel-seconds={args.match}", "--hunt-once",
                             f"--port={server_port}", f"--metrics-at={at + 1.5}", f"--quit-after={at + 4}"])
    proxy = None
    if args.delay > 0 or args.loss > 0:
        client_port = server_port + 1
        proxy = subprocess.Popen(
            godot + ["-s", "tools/lag_proxy.gd", "--", f"--listen={client_port}",
                     f"--target=127.0.0.1:{server_port}", f"--delay={args.delay}", f"--loss={args.loss}"],
            cwd=GAME, stdout=open(logs / "duel-proxy.log", "w"), stderr=subprocess.STDOUT, env=env)
    time.sleep(1.5)
    heroes = [int(h) for h in (args.heroes or ("0,2" if args.size == 1 else "0,2,1,0")).split(",")]
    clients = [f"client{i + 1}" for i in range(len(heroes))]
    for index, hero in enumerate(heroes, start=1):
        start(f"client{index}", godot + ["--", "--connect=127.0.0.1", f"--port={client_port}",
                                          f"--hero={hero}", "--hunt-bot",
                                          f"--metrics-at={at}", f"--quit-after={at + 2}"])

    failed = False
    for name, proc, _ in procs:
        try:
            proc.wait(timeout=at + 40)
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
            print(f"FAIL  {name} ölçüm üretmedi (log: {logs}/duel-{name}.log)")
            failed = True
    if failed:
        return 1

    check = Checker()
    server = metrics["server"]
    duel = check_server(check, server, len(heroes))
    server_health = {r["player"]: int(r["health"]) for r in server if "player" in r}
    server_avatars = {r["avatar"]: (float(r["x"]), float(r["z"])) for r in server if "avatar" in r}
    check(len(server_health) == len(heroes), f"sunucuda {len(heroes)} oyuncu var ({len(server_health)})")
    for name in clients:
        rows = metrics[name]
        mine = pick(rows, "duel_phase")
        same = all(mine.get(k) == duel.get(k) for k in ("duel_phase", "score_0", "score_1", "winner"))
        check(same, f"{name}: düello durumu sunucuyla aynı ({mine.get('duel_phase')} "
                    f"{mine.get('score_0')}-{mine.get('score_1')})")
        health = {r["player"]: int(r["health"]) for r in rows if "player" in r}
        if not health:
            print(f"bilgi {name}: ölçüm anında kadro boş; bağlantı kopmuş olabilir (log: {logs}/duel-{name}.log)")
        check(health == server_health, f"{name}: oyuncu canları sunucuyla aynı ({health})")
        avatars = {r["avatar"]: (float(r["x"]), float(r["z"])) for r in rows if "avatar" in r}
        worst = 0.0
        for avatar, (sx, sz) in server_avatars.items():
            if avatar in avatars:
                worst = max(worst, abs(avatars[avatar][0] - sx), abs(avatars[avatar][1] - sz))
        check(set(avatars) == set(server_avatars) and worst <= 0.05,
              f"{name}: konumlar sunucuyla aynı (en büyük fark {worst:.4f} m)")
        net = pick(rows, "max_correction")
        max_correction = float(net.get("max_correction", 99))
        check(max_correction <= args.max_correction,
              f"{name}: tahmin düzeltmesi {net.get('corrections')} kez, en büyük {max_correction:.3f} m "
              f"(sınır {args.max_correction} m)")
    for name, _, log in procs:
        for line in [l for l in log.read_text(errors="replace").splitlines() if "büyük düzeltme" in l][:8]:
            print(f"bilgi {name}: {line.strip()}")
    print("SONUÇ: " + ("BAŞARISIZ" if check.failed else "BAŞARILI")
          + f"  (gecikme tek yön {args.delay} ms, kayıp %{args.loss})")
    return 1 if check.failed else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=24620)
    parser.add_argument("--match", type=float, default=25.0, help="maç süresi (sn)")
    parser.add_argument("--duration", type=float, default=38.0, help="ölçüm anı (sn)")
    parser.add_argument("--delay", type=int, default=0)
    parser.add_argument("--loss", type=float, default=0.0)
    parser.add_argument("--heroes", default="", help="istemci kahramanları (varsayılan 1v1: 0,2; 2v2: 0,2,1,0)")
    parser.add_argument("--size", type=int, choices=(1, 2), default=1, help="takım başına oyuncu")
    parser.add_argument("--max-correction", type=float, default=1.0)
    parser.add_argument("--solo", action="store_true")
    parser.add_argument("--logs", default=str(ROOT / "build" / "duel-logs"))
    args = parser.parse_args()
    return run_solo(args) if args.solo else run(args)


if __name__ == "__main__":
    sys.exit(main())
