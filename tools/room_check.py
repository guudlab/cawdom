#!/usr/bin/env python3
"""Bekleme odası doğrulaması (oyundan önce arkadaş toplama).

Oda sahibi cihaz "Oda oluştur" ile oda açar (`--solo --room-start=S`), bir
istemci oda koduyla katılır. Oda sahibi S saniyede "Botlarla başla" der.
Denetlenenler:
  - oda açıldı ve oyun başlamadan önce av/düello çalışmadı, bot gelmedi,
  - istemci bekleme durumunu gördü, sonra oyunun başladığını gördü,
  - başlarken bot sayısı kurala uydu (av: iki oyuncuyla bot yok;
    düello 2v2: iki oyuncuyla iki bot),
  - oyun gerçekten başladı (avda dövüş, düelloda geri sayım),
  - düelloda: kısa maç bitince herkes bekleme odasına döndü, botlar çıktı.

Kullanım:
  python3 tools/room_check.py --godot /path/to/godot [--duel-size 2]
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=24640)
    parser.add_argument("--start", type=float, default=8.0, help="oda sahibinin başlattığı saniye")
    parser.add_argument("--duel-size", type=int, choices=(0, 1, 2), default=0, help="0: av, 1-2: düello")
    parser.add_argument("--logs", default=str(ROOT / "build" / "room-logs"))
    args = parser.parse_args()

    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    match = 8.0
    total = args.start + (match + 22.0 if args.duel_size else 10.0)
    mode = ["--duel", f"--duel-size={args.duel_size}", f"--duel-seconds={match}"] if args.duel_size \
        else ["--hunt-once"]
    host_log = logs / "room-host.log"
    client_log = logs / "room-client.log"
    host = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", *mode, f"--room-start={args.start}",
         "--hunt-bot", "--hero=0", f"--port={args.port}", f"--quit-after={total}"],
        cwd=GAME, stdout=open(host_log, "w"), stderr=subprocess.STDOUT, env=env)
    time.sleep(2.0)
    client = subprocess.Popen(
        [args.godot, "--headless", "--", "--connect=127.0.0.1", f"--port={args.port}",
         "--hunt-bot", "--hero=1", f"--quit-after={total - 2.0}"],
        cwd=GAME, stdout=open(client_log, "w"), stderr=subprocess.STDOUT, env=env)
    failed = False
    for proc, name in ((host, "oda sahibi"), (client, "istemci")):
        try:
            proc.wait(timeout=total + 30)
        except subprocess.TimeoutExpired:
            proc.kill()
            print(f"FAIL  {name} zamanında kapanmadı")
            failed = True

    host_text = host_log.read_text(errors="replace")
    client_text = client_log.read_text(errors="replace")

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    opened = host_text.find("[room] oda açıldı")
    started = host_text.find("[room] oyun başladı")
    check(opened >= 0, "oda bekleme odası olarak açıldı")
    check(started > opened >= 0, "oda sahibi oyunu başlattı")
    before = host_text[:started] if started >= 0 else host_text
    check("[hunt] durum=" not in before and "[duel] durum=" not in before,
          "başlamadan önce av ya da düello çalışmadı")
    check("yapay zekâ takım arkadaşı" not in before, "başlamadan önce bot gelmedi")
    check("oyun başladı: 2 oyuncu, botlarla" in host_text, "iki oyuncuyla başladı")
    back_at = host_text.find("[room] oyun bitti")
    bots = host_text[started:back_at if back_at > started else None].count("yapay zekâ takım arkadaşı yuva") \
        if started >= 0 else -1
    want = args.duel_size * 2 - 2 if args.duel_size else 0
    check(bots == want, f"başlarken {want} bot geldi (gelen {bots})")
    after = host_text[started:] if started >= 0 else ""
    if args.duel_size:
        check("[duel] durum=COUNTDOWN" in after, "düello geri sayımı başladı")
    else:
        check("[hunt] durum=FIGHT" in after, "av dövüşü başladı")
    if args.duel_size:
        back = host_text.find("[room] oyun bitti, odaya dönüldü")
        check(back > started >= 0, "maç bitince odaya dönüldü")
        after_back = host_text[back:] if back >= 0 else ""
        check(after_back.count("takım arkadaşı çıktı") == want, f"odaya dönünce {want} bot çıktı")
        check(client_text.count("[room] istemci: oda oyuncu topluyor") >= 2, "istemci odaya döndüğünü gördü")
    seen_wait = client_text.find("[room] istemci: oda oyuncu topluyor")
    seen_start = client_text.find("[room] istemci: oyun başladı")
    check(seen_wait >= 0, "istemci bekleme odasını gördü")
    check(seen_start > seen_wait >= 0, "istemci oyunun başladığını gördü")
    label = f"düello {args.duel_size}v{args.duel_size}" if args.duel_size else "av"
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + f"  (bekleme odası, {label})")
    if failed:
        print(f"loglar: {logs}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
