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
GAME = ROOT / "game"


def start(godot, name, args, env=None):
    log = open(LOGS / f"backend-{name}.log", "w")
    full_env = dict(os.environ)
    full_env.update(env or {})
    cmd = [godot, "--headless", "--path", str(ROOT / "game"), "--", *args]
    return subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT, env=full_env)


def read(name):
    return (LOGS / f"backend-{name}.log").read_text(errors="replace")


def http_post(url, body, headers, method="POST"):
    data = body if isinstance(body, bytes) else json.dumps(body).encode()
    request = urllib.request.Request(url, data=data, method=method,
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

    def rpc(self, name, body):
        """Oyuncunun kendi oturumuyla RPC çağrısı."""
        self.login()
        return http_post(f"{self.backend}/v2/rpc/{name}?unwrap", body,
                         {"Authorization": f"Bearer {self.token}"})

    def progress(self):
        """Oyuncunun kendi oturumuyla okuduğu ilerleme kaydı (get_progress RPC)."""
        status, data = self.rpc("get_progress", {})
        if status != 200:
            raise RuntimeError(f"get_progress başarısız: {status} {data}")
        return data["progress"]


def check_hunt_reward(args, run_id, failures):
    """4. ve 5. adımlar: av ödülü backend'e bir kez ve yalnızca sunucu tarafından yazılır."""
    devices = [f"check-{run_id}-hunt-{name}-00000000" for name in ("a", "b")]
    guests = [Guest(args.backend, device) for device in devices]
    # İlk oyuncuya önceden Şövalye XP'si ver: sunucu odaya girişte ilerlemeyi
    # okuyup seviyeyi (ve canı) uygulamalı.
    seed_xp = 300
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
        {"hunt_id": f"hunt-{run_id}-seed-000000000", "grants": [
            {"user_id": guests[0].user_id, "gold": 500, "hero": "hero_knight", "xp": seed_xp,
             "materials": {"diken_lifi": 20, "yosun_kabugu": 20, "bogurtlen_taci_parcasi": 5},
             "item": {"template": "zirh_kabuk", "rarity": "epic", "level": 1,
                      "perks": ["dayaniklilik"]}}]}, {})
    if status != 200 or data.get("granted") != 1:
        failures.append(f"av: başlangıç XP'si yazılamadı ({status} {data})")
    # Oyuncu çantasındaki zırhı kendi oturumuyla Şövalye'ye takar.
    armor = [i for i in guests[0].progress().get("inventory") or [] if i.get("template") == "zirh_kabuk"]
    if len(armor) != 1:
        failures.append(f"ekipman: başlangıç zırhı çantaya düşmedi: {armor}")
    else:
        status, data = guests[0].rpc("equip_item", {"hero": "hero_knight", "slot": "armor", "uid": armor[0]["uid"]})
        if status != 200:
            failures.append(f"ekipman: zırh takılamadı ({status} {data})")
        # Zırh silah yuvasına, başkasının eşyası hiç takılamamalı.
        status, _ = guests[0].rpc("equip_item", {"hero": "hero_knight", "slot": "weapon", "uid": armor[0]["uid"]})
        if status == 200:
            failures.append("ekipman: zırh silah yuvasına takılabildi")
        status, _ = guests[1].rpc("equip_item", {"hero": "hero_knight", "slot": "armor", "uid": armor[0]["uid"]})
        if status == 200:
            failures.append("ekipman: başka oyuncunun eşyası takılabildi")
    # Yetenek dalları: 3. seviyede 1 puan var. 2 puan reddedilmeli, 1 puan kaydedilmeli.
    status, _ = guests[0].rpc("set_skills", {"hero": "hero_knight", "skills": {"koruma": 2}})
    if status == 200:
        failures.append("yetenek: açılan puandan fazlası kaydedilebildi")
    status, _ = guests[0].rpc("set_skills", {"hero": "hero_knight", "skills": {"sahte_dal": 1}})
    if status == 200:
        failures.append("yetenek: bilinmeyen dal kaydedilebildi")
    status, data = guests[0].rpc("set_skills", {"hero": "hero_knight", "skills": {"koruma": 1}})
    if status != 200:
        failures.append(f"yetenek: geçerli dağılım kaydedilemedi ({status} {data})")
    skills = ((guests[0].progress().get("heroes") or {}).get("hero_knight") or {}).get("skills")
    if skills != {"koruma": 1}:
        failures.append(f"yetenek: kayıtta {skills} var, {{'koruma': 1}} bekleniyordu")
    before = [guest.gold() for guest in guests]
    progress_before = [guest.progress() for guest in guests]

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
            "--hunt-bot", "--hero=0", f"--metrics-at={duration}", f"--quit-after={duration + 2}"]))
    for proc in procs:
        try:
            proc.wait(timeout=duration + 40)
        except subprocess.TimeoutExpired:
            proc.kill()
            failures.append("av: bir süreç zamanında kapanmadı")

    server = read("hunt-server")
    won = re.search(r"\[reward\] av=(hunt-[0-9a-f]+) oyuncu=2 kayıt=2 kaydedildi=true", server)
    if not won:
        failures.append("av: sunucu ödülü backend'e kaydetmedi (zafer yok ya da istek başarısız)")
        return
    hunt_id = won.group(1)
    if "grants_persisted=2 grants_failed=0" not in server:
        failures.append("av: sunucu 2 ödül kaydı bildirmedi")
    lines = re.findall(rf"\[reward\] av={hunt_id} oyuncu=\d+ zafer=true altın=(\d+) xp=(\d+) "
                       r"malzeme=(\{.*?\}) sandık=true eşya=(\w+:\w+) kaydedildi=true", server)
    if len(lines) != 2:
        failures.append(f"av: iki oyuncu için ödül satırı bekleniyordu, {len(lines)} bulundu")
        return
    reported_gold = sorted(int(g) for g, _, _, _ in lines)
    reported_materials = sorted(sum(json.loads(m).values()) for _, _, m, _ in lines)
    reported_items = sorted(i for _, _, _, i in lines)

    after = [guest.gold() for guest in guests]
    gained = sorted(a - b for a, b in zip(after, before))
    if gained != reported_gold:
        failures.append(f"av: cüzdan artışı {gained}, sunucunun bildirdiği {reported_gold}")

    # Yan etki: takılı Destansı zırhın "dayaniklilik" perki sunucuda etkin olmalı.
    if not re.search(r"\[progress\] oyuncu=\d+ kahraman=hero_knight seviye=3 can=169 .*perk=dayaniklilik", server):
        failures.append("ekipman: sunucu zırhın yan etkisini (dayaniklilik) uygulamadı")
    # Yetenek dalı: kaydedilen "koruma" puanı sunucuda etkin olmalı (her puan 0.08).
    if not re.search(r"\[progress\] oyuncu=\d+ kahraman=hero_knight seviye=3 .*koruma0\.08", server):
        failures.append("yetenek: sunucu kayıtlı yetenek dalını (koruma) uygulamadı")
    # Seviye: önceden XP verilen oyuncu odaya girince 3. seviyeye çıkmalı.
    # Şövalye 130 can (heroes.json) x seviye 3 (1,06) x Destansı zırh (+%22,4) = 169.
    if not re.search(r"\[progress\] oyuncu=\d+ kahraman=hero_knight seviye=3 can=169", server):
        failures.append("av: sunucu kayıtlı XP ve zırhtan canı uygulamadı (seviye=3 can=169 bekleniyordu)")

    # İlerleme kaydı: XP, malzeme ve bugünkü boss sandığı sunucunun bildirdiğiyle aynı.
    def total_xp(p):
        return sum(h.get("xp", 0) for h in (p.get("heroes") or {}).values())

    def total_materials(p):
        return sum((p.get("materials") or {}).values())

    progress = [guest.progress() for guest in guests]
    xp = sorted(total_xp(a) - total_xp(b) for a, b in zip(progress, progress_before))
    if xp != sorted(int(x) for _, x, _, _ in lines):
        failures.append(f"av: kahraman XP'si {xp}, sunucunun bildirdiği {[x for _, x, _, _ in lines]}")
    # Boss sandığı her oyuncuya bir eşya düşürür; çantaya sunucunun bildirdiği eşya eklenmeli.
    def items(p):
        return [f"{i['rarity']}:{i['template']}" for i in (p.get("inventory") or [])]
    new_items = sorted(x for a, b in zip(progress, progress_before) for x in items(a)[len(items(b)):])
    if new_items != reported_items:
        failures.append(f"av: çantaya eklenen {new_items}, sunucunun bildirdiği {reported_items}")
    materials = sorted(total_materials(a) - total_materials(b) for a, b in zip(progress, progress_before))
    if materials != reported_materials:
        failures.append(f"av: malzeme toplamı {materials}, sunucunun bildirdiği {reported_materials}")
    if any((p.get("daily") or {}).get("boss_chests") != 1 for p in progress):
        failures.append(f"av: bugünkü boss sandığı sayısı 1 olmalıydı: {[p.get('daily') for p in progress]}")

    # Aynı av için isteği yinele: cüzdan ve ilerleme değişmemeli.
    grants = [{"user_id": guest.user_id, "gold": 10, "hero": "hero_knight", "xp": 10,
               "materials": {"diken_lifi": 1}, "boss_chest": True} for guest in guests]
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
        {"hunt_id": hunt_id, "grants": grants}, {})
    if status != 200 or data.get("granted") != 0 or data.get("skipped") != 2:
        failures.append(f"av: yinelenen ödül isteği atlanmalıydı ({status} {data})")
    if [guest.gold() for guest in guests] != after:
        failures.append("av: yinelenen istek cüzdanı değiştirdi")
    if [guest.progress() for guest in guests] != progress:
        failures.append("av: yinelenen istek ilerlemeyi değiştirdi")

    # Bölümler sırayla açılır: açılmamış bölümün bossu sayılmaz, açık olanınki
    # sıradakini açar, eskisini tekrar yenmek geri götürmez. (Altın 0: cüzdan değişmez.)
    # Yukarıdaki gerçek av ilk bölümü zaten açmış olabilir; sayılar ona göredir.
    opened = guests[0].progress().get("chapters_cleared", 0)
    for suffix, chapter, expected in (("skip", opened + 1, opened), ("open", opened, opened + 1),
                                      ("again", opened, opened + 1), ("old", 0, opened + 1)):
        status, data = http_post(
            f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
            {"hunt_id": f"hunt-{run_id}-{suffix}-000000",
             "grants": [{"user_id": guests[0].user_id, "gold": 0, "chapter_cleared": chapter}]}, {})
        cleared = guests[0].progress().get("chapters_cleared", 0)
        if status != 200 or cleared != expected:
            failures.append(f"bölüm: {suffix} sonrası açılan {cleared}, beklenen {expected} ({status} {data})")
    status, data = http_post(
        f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
        {"hunt_id": f"hunt-{run_id}-badch-000000",
         "grants": [{"user_id": guests[0].user_id, "gold": 0, "chapter_cleared": -1}]}, {})
    if status == 200:
        failures.append("bölüm: geçersiz bölüm sırası kabul edildi")

    # Bilinmeyen malzeme ve sınır dışı XP reddedilmeli.
    for bad in ({"materials": {"sahte_tas": 1}}, {"xp": 999999}, {"hero": "hero_yok"},
                {"item": {"template": "zirh_kabuk", "rarity": "common", "level": 1, "perks": ["kor_vurus"]}},
                {"item": {"template": "zirh_kabuk", "rarity": "legendary", "level": 1,
                          "perks": ["dayaniklilik", "dayaniklilik"]}}):
        grant = dict(grants[0], **bad)
        status, data = http_post(
            f"{args.backend}/v2/rpc/grant_hunt_reward?http_key={args.http_key}&unwrap",
            {"hunt_id": f"hunt-{run_id}-invalid-0000000", "grants": [grant]}, {})
        if status == 200:
            failures.append(f"av: geçersiz ödül kabul edildi: {bad}")

    # Oyuncu ilerleme kaydını kendisi yazamamalı.
    guests[0].login()
    status, data = http_post(
        f"{args.backend}/v2/storage", {"objects": [{
            "collection": "progress", "key": "profile",
            "value": json.dumps({"heroes": {"hero_knight": {"xp": 999999}}})}]},
        {"Authorization": f"Bearer {guests[0].token}"}, method="PUT")
    if status == 200:
        failures.append("av: oyuncu ilerleme kaydını kendisi yazabildi")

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

    # Ekonomi cüzdanı değiştirir; cüzdan karşılaştırmalarından sonra çalışır.
    check_economy(guests[0], failures)


def check_economy(guest, failures):
    """Ekipman ekonomisi: yükseltme, üretim ve eritme maliyetleri game/data/economy.json ile aynı
    düşülür; yetersiz kaynak ve takılı eşyayı eritme reddedilir."""
    economy = json.loads((GAME / "data" / "economy.json").read_text())

    def state():
        p = guest.progress()
        return guest.gold(), dict(p.get("materials") or {}), p

    gold, materials, progress = state()
    armor = next((i for i in progress.get("inventory") or [] if i["template"] == "zirh_kabuk"), None)
    if armor is None:
        failures.append("ekonomi: zırh bulunamadı")
        return
    row = economy["upgrade"]["epic"][armor["level"] - 1]
    status, data = guest.rpc("upgrade_item", {"uid": armor["uid"]})
    gold2, materials2, _ = state()
    if status != 200 or data.get("item", {}).get("level") != armor["level"] + 1:
        failures.append(f"ekonomi: yükseltme başarısız ({status} {data})")
    elif gold - gold2 != row["gold"] or materials["yosun_kabugu"] - materials2["yosun_kabugu"] != row["material"]:
        failures.append(f"ekonomi: yükseltme maliyeti yanlış düştü (altın {gold - gold2}, beklenen {row})")

    status, data = guest.rpc("salvage_item", {"uid": armor["uid"]})
    if status == 200:
        failures.append("ekonomi: takılı eşya eritilebildi")

    craft = economy["craft"]["rare"]
    status, data = guest.rpc("craft_item", {"template": "kilic_diken", "rarity": "rare"})
    gold3, materials3, _ = state()
    crafted = data.get("item") if status == 200 else None
    if not crafted:
        failures.append(f"ekonomi: üretim başarısız ({status} {data})")
        return
    if gold2 - gold3 != craft["gold"] or materials2["diken_lifi"] - materials3["diken_lifi"] != craft["material"]:
        failures.append("ekonomi: üretim maliyeti yanlış düştü")

    back = economy["salvage"]["rare"]
    status, data = guest.rpc("salvage_item", {"uid": crafted["uid"]})
    gold4, materials4, progress4 = state()
    if status != 200 or gold4 - gold3 != back["gold"] or materials4["diken_lifi"] - materials3["diken_lifi"] != back["material"]:
        failures.append(f"ekonomi: eritme yanlış ({status} {data}, altın +{gold4 - gold3})")
    if any(i["uid"] == crafted["uid"] for i in progress4.get("inventory") or []):
        failures.append("ekonomi: eritilen eşya çantada kaldı")

    status, _ = guest.rpc("craft_item", {"template": "kilic_diken", "rarity": "legendary"})
    if status == 200:
        failures.append("ekonomi: yetersiz altınla Efsanevi üretilebildi")
    status, _ = guest.rpc("craft_item", {"template": "kilic_diken", "rarity": "common"})
    if status == 200:
        failures.append("ekonomi: Sıradan eşya üretilebildi")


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
