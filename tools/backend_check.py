#!/usr/bin/env python3
"""Backend uçtan uca doğrulaması.

Çalışan bir Nakama'ya karşı (bkz. backend/docker-compose.yml) şunları dener:
  1. Bilet doğrulaması açık bir oyun sunucusu başlatılır.
  2. İki bot istemci misafir girişi yapar, bilet alır ve odaya kabul edilir.
  3. Biletsiz bağlanan üçüncü istemci reddedilir ve karakter alamaz.

Kullanım:
  python3 tools/backend_check.py --godot /path/to/godot \
      --backend http://127.0.0.1:7350 --secret <CROWZI_TICKET_SECRET>
"""
import argparse
import os
import pathlib
import re
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOGS = ROOT / "tmp-test-logs"


def start(godot, name, args, env=None):
    log = open(LOGS / f"backend-{name}.log", "w")
    full_env = dict(os.environ)
    full_env.update(env or {})
    cmd = [godot, "--headless", "--path", str(ROOT / "game"), "--", *args]
    return subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT, env=full_env)


def read(name):
    return (LOGS / f"backend-{name}.log").read_text(errors="replace")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--backend", default="http://127.0.0.1:7350")
    parser.add_argument("--secret", required=True)
    parser.add_argument("--port", type=int, default=24565)
    args = parser.parse_args()
    LOGS.mkdir(exist_ok=True)

    run_id = f"{int(time.time()):x}"
    procs = []
    failures = []
    try:
        procs.append(start(args.godot, "server", ["--server", f"--port={args.port}", "--quit-after=22"],
                           {"CROWZI_TICKET_SECRET": args.secret}))
        time.sleep(2)
        for name in ("a", "b"):
            procs.append(start(args.godot, f"client-{name}", [
                f"--backend={args.backend}", "--login",
                f"--guest-id=check-{run_id}-{name}-0000000000",
                f"--port={args.port}", "--bot", "--metrics-at=9", "--quit-after=11"]))
        procs.append(start(args.godot, "client-noticket", [
            "--connect=127.0.0.1", f"--port={args.port}", "--bot", "--metrics-at=9", "--quit-after=11"]))
        for proc in procs:
            try:
                proc.wait(timeout=40)
            except subprocess.TimeoutExpired:
                proc.kill()
                failures.append("bir süreç zamanında kapanmadı")
    finally:
        for proc in procs:
            if proc.poll() is None:
                proc.kill()

    server = read("server")
    if "bilet doğrulaması AÇIK" not in server:
        failures.append("sunucuda bilet doğrulaması açılmadı")
    admitted = re.findall(r"\[admission\] peer (\d+) kabul edildi, oyuncu=([0-9a-f-]{36})", server)
    if len(admitted) != 2:
        failures.append(f"2 oyuncu kabul edilmeliydi, {len(admitted)} kabul edildi")
    if len({user for _, user in admitted}) != len(admitted):
        failures.append("iki istemci aynı oyuncu kimliğini aldı")
    if len(re.findall(r"\[admission\] peer \d+ reddedildi: Giriş bileti gönderilmedi", server)) != 1:
        failures.append("biletsiz istemci reddedilmedi")

    for name in ("a", "b"):
        log = read(f"client-{name}")
        if "misafir girişi yapıldı" not in log:
            failures.append(f"istemci {name} giriş yapamadı")
        avatars = re.findall(r"METRIC role=client peer=(\d+) avatar=(\d+)", log)
        own = [a for peer, a in avatars if peer == a]
        if len(avatars) != 2 or len(own) != 1:
            failures.append(f"istemci {name}: 2 karakter (biri kendisi) bekleniyordu, görülen {avatars}")

    noticket = read("client-noticket")
    if "sunucu reddetti" not in noticket:
        failures.append("biletsiz istemciye ret bildirilmedi")
    if re.search(r"METRIC role=client peer=\d+ avatar=", noticket):
        failures.append("biletsiz istemci karakter gördü")

    if failures:
        print("BACKEND CHECK: BAŞARISIZ")
        for failure in failures:
            print("  -", failure)
        return 1
    print("BACKEND CHECK: geçti (2 biletli istemci kabul edildi, biletsiz istemci reddedildi)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
