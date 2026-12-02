#!/usr/bin/env python3
"""Backend uçtan uca doğrulaması.

Çalışan bir Nakama'ya karşı (bkz. backend/docker-compose.yml) şunları dener:
  1. Bilet doğrulaması açık bir oyun sunucusu başlatılır.
  2. İki bot istemci misafir girişi yapar, bilet alır ve odaya kabul edilir.
  3. Biletsiz bağlanan üçüncü istemci reddedilir ve karakter alamaz.
  4. İki biletli bot bir avı bitirir; sunucu ödülü backend'e yazar ve her
     oyuncunun cüzdanı tam olarak ödül kadar artar.
  5. Aynı av için ödül isteği yinelenirse cüzdan değişmez; oyuncu oturumuyla
     yapılan ödül isteği reddedilir.

Kullanım:
  python3 tools/backend_check.py --godot /path/to/godot \
      --backend http://127.0.0.1:7350 --secret <CROWZI_TICKET_SECRET> \
      --http-key <NAKAMA_HTTP_KEY>
"""
import argparse
import base64
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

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


HUNT_REWARD_GOLD = 50


def http_post(url, body, headers):
    data = body if isinstance(body, bytes) else json.dumps(body).encode()
    request = urllib.request.Request(url, data=data, method="POST",
                                     headers={"Content-Type": "application/json", **headers})
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            return response.status, json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        return error.code, json.loads(error.read() or b"{}")


class Guest:
    """Bir misafir hesabına test tarafından açılan oturum."""

    def __init__(self, backend, device_id):
        self.backend = backend
        self.device_id = device_id
        self.login()

    def login(self):
        # Oturum belirteci kısa ömürlü olabilir; her okumadan önce yenilenir.
        basic = base64.b64encode(b"defaultkey:").decode()
        status, data = http_post(f"{self.backend}/v2/account/authenticate/device?create=true",
                                 {"id": self.device_id}, {"Authorization": f"Basic {basic}"})
        if status != 200:
            raise RuntimeError(f"misafir girişi başarısız: {status} {data}")
        self.token = data["token"]
        payload = self.token.split(".")[1]
        payload += "=" * (-len(payload) % 4)
        self.user_id = json.loads(base64.urlsafe_b64decode(payload))["uid"]

    def gold(self):
        self.login()
        request = urllib.request.Request(f"{self.backend}/v2/account",
                                         headers={"Authorization": f"Bearer {self.token}"})
        with urllib.request.urlopen(request, timeout=10) as response:
            account = json.loads(response.read())
        return int(json.loads(account.get("wallet") or "{}").get("gold", 0))


def check_hunt_reward(args, run_id, failures):
    """4. ve 5. adımlar: av ödülü backend'e bir kez ve yalnızca sunucu tarafından yazılır."""
    devices = [f"check-{run_id}-hunt-{name}-00000000" for name in ("a", "b")]
    guests = [Guest(args.backend, device) for device in devices]
    before = [guest.gold() for guest in guests]

    duration = 100
    procs = [start(args.godot, "hunt-server",
                   ["--server", "--hunt-once", f"--port={args.port}",
                    f"--metrics-at={duration + 1.5}", f"--quit-after={duration + 4}"],
                   {"CROWZI_TICKET_SECRET": args.secret, "CROWZI_BACKEND_URL": args.backend,
                    "CROWZI_BACKEND_HTTP_KEY": args.http_key})]
    time.sleep(2)
    for name, device in zip(("a", "b"), devices):
        procs.append(start(args.godot, f"hunt-client-{name}", [
            f"--backend={args.backend}", "--login", f"--guest-id={device}", f"--port={args.port}",
            "--hunt-bot", f"--metrics-at={duration}", f"--quit-after={duration + 2}"]))
    for proc in procs:
        try:
            proc.wait(timeout=duration + 40)
        except subprocess.TimeoutExpired:
            proc.kill()
            failures.append("av: bir süreç zamanında kapanmadı")

    server = read("hunt-server")
    won = re.search(r"\[reward\] av=(hunt-[0-9a-f]+) oyuncu=2 altın=(\d+) kaydedildi=true", server)
    if not won:
        failures.append("av: sunucu ödülü backend'e kaydetmedi (zafer yok ya da istek başarısız)")
        return
    hunt_id = won.group(1)
    if "grants_persisted=2 grants_failed=0" not in server:
        failures.append("av: sunucu 2 ödül kaydı bildirmedi")

    after = [guest.gold() for guest in guests]
    gained = [a - b for a, b in zip(after, before)]
    if gained != [HUNT_REWARD_GOLD, HUNT_REWARD_GOLD]:
        failures.append(f"av: cüzdanlar {HUNT_REWARD_GOLD} altın artmalıydı, artış {gained}")

    # Aynı av için isteği yinele: cüzdan değişmemeli.
    grants = [{"user_id": guest.user_id, "gold": HUNT_REWARD_GOLD} for guest in guests]
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
        {"hunt_id": hunt_id, "grants": grants}, {})
    if status != 200 or data.get("granted") != 0 or data.get("skipped") != 2:
        failures.append(f"av: yinelenen ödül isteği atlanmalıydı ({status} {data})")
    if [guest.gold() for guest in guests] != after:
        failures.append("av: yinelenen istek cüzdanı değiştirdi")

    # Oyuncu kendi oturumuyla ödül yazamamalı.
    guests[0].login()
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?unwrap",
        {"hunt_id": f"hunt-{run_id}-forged-000000", "grants": grants[:1]},
        {"Authorization": f"Bearer {guests[0].token}"})
    if status == 200:
        failures.append("av: oyuncu oturumuyla ödül isteği kabul edildi")
    # Yanlış sunucu anahtarı da reddedilmeli.
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?http_key=yanlis-anahtar&unwrap",
        {"hunt_id": f"hunt-{run_id}-forged-111111", "grants": grants[:1]}, {})
    if status == 200:
        failures.append("av: yanlış sunucu anahtarıyla ödül isteği kabul edildi")
    if [guest.gold() for guest in guests] != after:
        failures.append("av: reddedilmesi gereken istek cüzdanı değiştirdi")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--backend", default="http://127.0.0.1:7350")
    parser.add_argument("--secret", required=True)
    parser.add_argument("--http-key", required=True)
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

    if not failures:
        check_hunt_reward(args, run_id, failures)

    if failures:
        print("BACKEND CHECK: BAŞARISIZ")
        for failure in failures:
            print("  -", failure)
        return 1
    print("BACKEND CHECK: geçti (biletli istemciler kabul edildi, biletsiz istemci reddedildi, "
          "av ödülü cüzdanlara bir kez yazıldı)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
