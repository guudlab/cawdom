#!/usr/bin/env python3
"""Av döngüsü uçtan uca doğrulaması.

Bir sunucu ve düşmanlarla savaşan iki bot istemci çalıştırır. Av bittikten
sonra (sunucu `--hunt-once` ile zaferde bekler) herkesin aynı sonucu gördüğünü
kontrol eder:
  - Sunucu boss dalgası dahil dört dalgayı bitirip zafere ulaştı.
  - Sunucunun bilerek yere düşürdüğü oyuncuyu takım arkadaşı kaldırdı (revive).
  - Düşmanlar oyunculara saldırdı (isabet ya da kaçınılan vuruş var).
  - İstemciler oyuncu canlarını, konumları ve av durumunu sunucuyla aynı görüyor.
  - Yerel tahmin düzeltmeleri sınırın altında.
  - Botlar sonuç ekranında "Tekrar oyna" der; sunucu hepsini hazır sayar.
  - Savaş Lütufları: her dalga arasında herkes bir kart seçer (botlar ilk turda
    bir kez "Yenile" der); seçilen lütuflar istemcilerde sunucuyla aynı görünür.
  - `--reconnect-at=N` ile client1 N. saniyede kopar; sunucu yuvasını tutar ve
    client1 kendiliğinden geri bağlanıp kaldığı yerden devam eder.

`--solo` ile tek bir cihaz oda kurup oynar: yanına yapay zekâ takım arkadaşı
gelmeli, düşmanlara vurmalı ve av zaferle bitmeli.

Kullanım:
  python3 tools/hunt_check.py --godot /path/to/godot [--delay 75 --loss 2]
  python3 tools/hunt_check.py --godot /path/to/godot --solo
  python3 tools/hunt_check.py --godot /path/to/godot --chapter 2   # Sisli Bataklık
  python3 tools/hunt_check.py --godot /path/to/godot --tower       # Karga Kulesi

`--evolve` ile tek başına av, Ayaz Dokunuşu ve Kor Alevi elde başlar: ilk lütuf
turunda Buzul Alevi evrimi sunulmalı, bot onu seçmeli ve evrim vuruşlarda
tetiklenmeli.

`--deal` ile tek başına av, Kor ailesinin üç lütfuyla (aile gücü açık) başlar ve
ilk lütuf turunda Kuzgun Pazarlığı kartı kesin çıkar: bot önce yeniler (kart
kalmalı), sonra pazarlığı seçer; en yüksek can düşmeli ve destansı bir lütuf
gelmeli.

`--daily` ile tek bir cihaz Günün Avı'nı oynar: tek boss, herkese günün
lütufları, boss ölmez, süre dolunca puan test kaydına yazılmalı ve sonuç
ekranında herkes "Tekrar dene" deyince yeni koşu başlamalı.

`--tower` ile tek bir cihaz Karga Kulesi'ne 4. kattan başlar; 5. kat boss
katıdır. 7. kat başlarken sunucu herkesi yere düşürür (`--tower-fall`): koşu
kat 6 rekoruyla bitmeli, rekor test kaydına yazılmalı, kat 5 sandığı alınabilir
olmalı, lütuflar katlar boyunca birikmeli ve sonraki koşu 6. kattan başlamalı.
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
WAVES = 4
# game/data/chapters.json'daki bölüm sayısı (son bölümden sonra "Sonraki bölüm" yok).
CHAPTERS = len(__import__("json").loads((GAME / "data" / "chapters.json").read_text())["chapters"])
# Bölüm kuralları (chapters.json "rule"): bölüm (1'den) -> tür.
RULES = {i + 1: c["rule"]["type"] for i, c in enumerate(
    __import__("json").loads((GAME / "data" / "chapters.json").read_text())["chapters"]) if "rule" in c}
# Kuralın av boyunca en az kaç kez tamamlanması beklenir (kırılan yuva...).
RULE_GOALS = {"nests": 3, "defend": 1, "lanterns": 4}
# Sunucu `--test-down` ile bir dalga arasında bir oyuncuyu yere düşürür; diğer
# botun onu kaldırması beklenir.


def parse_metrics(text):
    rows = []
    for line in text.splitlines():
        if line.startswith("METRIC "):
            rows.append(dict(part.split("=", 1) for part in line.split()[1:] if "=" in part))
    return rows


def boon_slots(rows):
    """Yuva -> seçilen lütuflar ("-" ise yok)."""
    return {r["boon_slot"]: r["boons"] for r in rows if "boon_slot" in r}


def check_boons(check, pick, rows, players, waves, humans):
    """Lütuf seçimi: her dalga arasında bir tur, herkes seçti, yenileme işledi."""
    stats = pick(rows, "boon_rounds")
    rounds = int(stats.get("boon_rounds", 0))
    picks = int(stats.get("boon_picks", 0))
    check(rounds >= waves - 1, f"her dalga arasında lütuf turu açıldı ({rounds} tur)")
    check(picks == rounds * players, f"her oyuncu her turda bir lütuf seçti ({picks}/{rounds * players})")
    check(int(stats.get("boon_auto", -1)) == 0, f"kimse süreye kalmadı (otomatik {stats.get('boon_auto')})")
    check(int(stats.get("boon_rerolls", 0)) >= humans,
          f"\"Yenile\" kartları değiştirdi ({stats.get('boon_rerolls')} yenileme, "
          f"lütuf etkisi {stats.get('boon_triggers')} kez)")
    slots = boon_slots(rows)
    check(len(slots) == players and all(v != "-" for v in slots.values()),
          f"herkesin lütfu var ({slots})")
    return slots


def check_quests(check, text, humans):
    """Görev olayları: av sonunda her gerçek oyuncu için sayaçlar yazıldı."""
    import re
    lines = [l for l in text.splitlines() if l.startswith("[quest] oyuncu")]
    kills = sum(int(m) for l in lines for m in re.findall(r'"kills": (\d+)', l))
    # İlk av kaybedilip "Tekrar oyna" ile yeniden oynandıysa sayaçlar her av
    # sonunda bir kez daha yazılır; satır sayısı oyuncu sayısının katı olur.
    check(len(lines) >= humans and len(lines) % humans == 0 and kills > 0,
          f"görev sayaçları yazıldı ({len(lines)} oyuncu, toplam {kills} düşman)")


def check_social(check, pick, rows, clients, away=""):
    """İfadeler herkese ulaştı; Karga Yoldaş yerdeki altını topladı.

    `away`: koşu sırasında kopup geri gelen istemci. Koptuğu saniyelerde
    gönderilen ifade ve toplama ona ulaşamaz; ondan hepsini değil, bir kısmını
    (ama gönderilenden fazlasını değil) görmüş olması beklenir.
    """
    stats = pick(rows, "emotes_sent")
    sent = int(stats.get("emotes_sent", 0))
    check(sent > 0, f"hızlı ifadeler gönderildi ({sent}, sınıra takılan {stats.get('emotes_limited')})")
    dropped = int(stats.get("coins_dropped", 0))
    collected = int(stats.get("coins_collected", 0))
    check(dropped > 0 and collected > 0, f"karga yerdeki altını topladı ({collected}/{dropped})")
    for name, client_rows in clients.items():
        seen = pick(client_rows, "emotes_seen")
        emotes = int(seen.get("emotes_seen", -1))
        pickups = int(seen.get("pickups_seen", -1))
        if name == away:
            check(0 < emotes <= sent and 0 < pickups <= collected,
                  f"{name}: bağlıyken gönderilen ifadeleri ve toplamaları gördü ({emotes}/{sent}, "
                  f"{pickups}/{collected}; koptuğu sürede gönderilenler ulaşmaz)")
            continue
        check(emotes == sent and pickups == collected,
              f"{name}: ifadeleri ve toplamaları gördü ({emotes}/{sent}, {pickups}/{collected})")


def run_solo(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    at = args.duration
    path = logs / "hunt-solo.log"
    extra = ["--boons=ayaz_dokunusu=1;kor_alevi=1"] if args.evolve else []
    if args.deal:
        extra = ["--boons=kor_alevi=1;kor_izi=1;alev_dili=1", "--boon-deal"]
    proc = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", "--companion", "--hunt-bot", "--hunt-once", "--hero=0",
         f"--chapter={args.chapter}", *extra,
         f"--port={args.port}", f"--metrics-at={at}", f"--quit-after={at + 2}"],
        cwd=GAME, stdout=open(path, "w"), stderr=subprocess.STDOUT, env=env)
    try:
        proc.wait(timeout=at + 40)
    except subprocess.TimeoutExpired:
        proc.kill()
        print("FAIL  tek başına oyun zamanında kapanmadı")
        return 1
    text = path.read_text(errors="replace")
    rows = parse_metrics(text)
    failed = False

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    def pick(key):
        return next((r for r in rows if key in r), {})

    stats = pick("victories")
    hunt = pick("hunt_phase")
    players = {r["player"]: int(r["health"]) for r in rows if "player" in r}
    companions = [p for p in players if int(p) < 0]
    check(len(players) == 2 and len(companions) == 1,
          f"oda sahibi ve 1 yapay zekâ takım arkadaşı var (oyuncular {sorted(players)})")
    check(int(stats.get("victories", 0)) == 1 and hunt.get("hunt_phase") == "VICTORY",
          f"av zaferle bitti (durum {hunt.get('hunt_phase')})")
    hits = int(pick("companion_hits").get("companion_hits", 0))
    check(hits > 0, f"takım arkadaşı düşmanlara vurdu ({hits} isabet)")
    ready = int(pick("ready_count").get("ready_count", -1))
    check(ready == 2, f"sonuç ekranında herkes hazır ({ready}/2)")
    check_quests(check, text, 1)
    check_social(check, lambda rs, key: next((r for r in rs if key in r), {}), rows, {})
    # Oda sahibi bot yeniler; yapay zekâ takım arkadaşı hemen seçer.
    check_boons(check, lambda rs, key: next((r for r in rs if key in r), {}), rows, 2, WAVES, 1)
    if args.evolve:
        check("[boon] başlangıç lütufları: ayaz_dokunusu=1;kor_alevi=1" in text, "av iki parçayla başladı")
        check("[boon] oyuncu 1 evrim aldı: buzul_alevi" in text, "Buzul Alevi sunuldu ve seçildi")
        evolutions = int(pick("boon_evolutions").get("boon_evolutions", 0))
        check(evolutions >= 1, f"evrim sayacı ({evolutions})")
        mine = next((r.get("boons", "") for r in rows if r.get("boon_slot") == "0"), "")
        check("buzul_alevi=1" in mine and "ayaz_dokunusu" not in mine and "kor_alevi" not in mine,
              f"parçalar gitti, evrim kaldı ({mine})")
    if args.deal:
        check("[boon] oyuncu 1 pazarlık kartı aldı" in text, "pazarlık kartı sunuldu")
        check("[boon] oyuncu 1 pazarlık yaptı:" in text, "yenilemeden sonra pazarlık seçildi")
        taken = int(pick("boon_deals_taken").get("boon_deals_taken", 0))
        check(taken >= 1, f"pazarlık sayacı ({taken}; yapay zekâ da alabilir)")
        mine = next((r.get("boons", "") for r in rows if r.get("boon_slot") == "0"), "")
        check("kuzgun_pazarligi=1" in mine, f"pazarlık lütuflarda ({mine})")
        triggers = int(pick("boon_triggers").get("boon_triggers", 0))
        check(triggers > 0, f"lütuf ve aile etkileri tetiklendi ({triggers})")
    if args.chapter < CHAPTERS:
        # Bot sonuç ekranında "Sonraki bölüm"e basar; sunucu yeni bölümü seçmeli.
        check("[hunt] sonraki bölüm seçildi" in text, "sonuç ekranından sonraki bölüme geçildi")
    errors = text.count("SCRIPT ERROR")
    check(errors == 0, f"betik hatası yok ({errors})")
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + "  (tek başına + yapay zekâ)")
    return 1 if failed else 0


def run_daily(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    # Puan test kaydına yazılır.
    env["CROWZI_TEST_SAVE"] = "1"
    at = args.duration
    path = logs / "hunt-daily.log"
    proc = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", "--companion", "--hunt-bot", "--hero=0", "--daily", "--daily-seconds=25",
         f"--port={args.port}", f"--metrics-at={at}", f"--quit-after={at + 2}"],
        cwd=GAME, stdout=open(path, "w"), stderr=subprocess.STDOUT, env=env)
    try:
        proc.wait(timeout=at + 40)
    except subprocess.TimeoutExpired:
        proc.kill()
        print("FAIL  Günün Avı testi zamanında kapanmadı")
        return 1
    text = path.read_text(errors="replace")
    rows = parse_metrics(text)
    failed = False

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    check("[hunt] günün avı:" in text, "Günün Avı modu açıldı")
    spawns = [l for l in text.splitlines() if l.startswith("[hunt] dalga 1:")]
    check(len(spawns) >= 2 and all("boss=1" in l for l in spawns), f"her koşu tek boss ({len(spawns)} koşu)")
    check(text.count("[boon] başlangıç lütufları:") >= 2, "herkes günün lütuflarıyla başladı")
    check("boss yenildi" not in text, "boss ölmedi")
    end = next((l for l in text.splitlines() if l.startswith("[daily] süre doldu: puan ")), "")
    score = int(end.rsplit(" ", 1)[-1]) if end else 0
    check(score > 0, f"süre doldu, puan {score}")
    record = next((l for l in text.splitlines() if l.startswith("[daily] kayıt:")), "")
    best = int(record.split('"best":', 1)[1].split(",", 1)[0]) if '"best":' in record else 0
    check(best >= score > 0, f"puan test kaydına yazıldı ({record.strip()})")
    check("[summary] zafer=true" in text, "sonuç ekranı gönderildi")
    stats = next((r for r in rows if "boon_rounds" in r), {})
    check(int(stats.get("boon_rounds", -1)) == 0, f"Günün Avı'nda lütuf seçimi yok ({stats.get('boon_rounds')})")
    errors = text.count("SCRIPT ERROR")
    check(errors == 0, f"betik hatası yok ({errors})")
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + "  (Günün Avı)")
    return 1 if failed else 0


def run_tower_quit(args):
    """Kule koşusu yarıda bırakılır: rekor her katta yazılmış olmalı, ödül verilmeli
    (Kaan 60. kata çıkıp ayrılınca kule hâlâ 1. katı gösteriyordu, 2026-12-06)."""
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    env["CROWZI_TEST_SAVE"] = "1"
    at = args.duration
    path = logs / "hunt-tower-quit.log"
    proc = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", "--companion", "--hunt-bot", "--hero=0",
         "--tower-floor=4", "--tower-quit=7",
         f"--port={args.port}", f"--metrics-at={at}", f"--quit-after={at + 2}"],
        cwd=GAME, stdout=open(path, "w"), stderr=subprocess.STDOUT, env=env)
    try:
        proc.wait(timeout=at + 40)
    except subprocess.TimeoutExpired:
        proc.kill()
        print("FAIL  kule (yarıda bırakma) testi zamanında kapanmadı")
        return 1
    text = path.read_text(errors="replace")
    failed = False

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    before_quit = text.split("koşu yarıda bırakıldı", 1)[0]
    floor_saves = [l for l in before_quit.splitlines() if l.startswith("[tower] kat kaydı:")]
    # Kayıt dosyası önceki koşulardan kalmış olabilir (rekor zaten yüksek); kat satırı yeterli.
    check(any("kat 4 ->" in l for l in floor_saves), "4. kat geçilince rekor hemen yazıldı")
    check(any("kat 6 ->" in l for l in floor_saves), "6. kat geçilince rekor hemen yazıldı")
    check("kat 7 başında koşu yarıda bırakıldı" in text, "koşu 7. katta yarıda bırakıldı")
    check("koşu yarıda bırakıldı: kat 6'e ulaşıldı, sonraki başlangıç 6" in text,
          "yarıda bırakılan koşu kat 6 rekoruyla bitti")
    after = text.split("koşu yarıda bırakıldı", 1)[-1]
    reward = next((l for l in after.splitlines() if l.startswith("[reward]")), "")
    check("kaydedildi=true" in reward, f"yarıda bırakınca ödül kaydedildi ({reward.strip()[:120]})")
    record = next((l for l in after.splitlines() if l.startswith("[tower] kayıt:")), "")
    check('"best": ' in record, f"koşu sonu kaydı ({record.strip()})")
    check("[summary] zafer=false" in after, "sonuç ekranı gönderildi")
    errors = text.count("SCRIPT ERROR")
    check(errors == 0, f"betik hatası yok ({errors})")
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + "  (Karga Kulesi, yarıda bırakma)")
    return 1 if failed else 0


def run_tower(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    # Kule rekoru test kaydına yazılır; geçici bir kullanıcı klasörü kullanılır.
    env["CROWZI_TEST_SAVE"] = "1"
    at = args.duration
    path = logs / "hunt-tower.log"
    proc = subprocess.Popen(
        [args.godot, "--headless", "--", "--solo", "--companion", "--hunt-bot", "--hero=0",
         "--tower-floor=4", "--tower-fall=7",
         f"--port={args.port}", f"--metrics-at={at}", f"--quit-after={at + 2}"],
        cwd=GAME, stdout=open(path, "w"), stderr=subprocess.STDOUT, env=env)
    try:
        proc.wait(timeout=at + 40)
    except subprocess.TimeoutExpired:
        proc.kill()
        print("FAIL  kule testi zamanında kapanmadı")
        return 1
    text = path.read_text(errors="replace")
    rows = parse_metrics(text)
    failed = False

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    check("kule modu: kat 4'den" in text, "kule 4. kattan başladı")
    for floor in (4, 5, 6):
        check(f"[tower] kat {floor}:" in text, f"kat {floor} doğdu")
    boss_line = next((l for l in text.splitlines() if l.startswith("[tower] kat 5:")), "")
    check("boss=1" in boss_line, f"5. kat boss katı ({boss_line.strip()})")
    check("[tower] kat 5 geçildi" in text, "boss katı geçildi")
    check("koşu bitti: kat 6'e ulaşıldı" in text, "koşu kat 6 rekoruyla bitti")
    check("sonraki başlangıç 6" in text, "sonraki koşu 6. kattan başlar")
    record = next((l for l in text.splitlines() if l.startswith("[tower] kayıt:")), "")
    check('"best": 6' in record, f"rekor test kaydına yazıldı ({record.strip()})")
    check("kat 7 başında herkes yere düşürüldü" in text, "test düşürmesi kat 7'de")
    # Bot sonuç ekranında "Tekrar oyna" der; yeni koşu 6. kattan başlar.
    check("[tower] kat 6:" in text.split("koşu bitti", 1)[-1],
          "tekrar oynayınca koşu 6. kattan başladı")
    stats = next((r for r in rows if "boon_rounds" in r), {})
    check(int(stats.get("boon_rounds", 0)) >= 3, f"her kattan sonra lütuf turu ({stats.get('boon_rounds')})")
    errors = text.count("SCRIPT ERROR")
    check(errors == 0, f"betik hatası yok ({errors})")
    print("SONUÇ: " + ("BAŞARISIZ" if failed else "BAŞARILI") + "  (Karga Kulesi)")
    return 1 if failed else 0


def run(args):
    logs = Path(args.logs)
    logs.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.pop("CROWZI_TICKET_SECRET", None)
    godot = [args.godot, "--headless"]
    procs = []

    def start(name, cmd):
        path = logs / f"hunt-{name}.log"
        procs.append((name, subprocess.Popen(cmd, cwd=GAME, stdout=open(path, "w"),
                                             stderr=subprocess.STDOUT, env=env), path))

    server_port = args.port
    client_port = server_port
    at = args.duration
    start("server", godot + ["--", "--server", "--hunt-once", f"--port={server_port}",
                             f"--chapter={args.chapter}", f"--tier={args.tier}",
                             "--test-down",
                             f"--metrics-at={at + 1.5}", f"--quit-after={at + 4}"])
    proxy = None
    if args.delay > 0 or args.loss > 0:
        client_port = server_port + 1
        proxy = subprocess.Popen(
            godot + ["-s", "tools/lag_proxy.gd", "--", f"--listen={client_port}",
                     f"--target=127.0.0.1:{server_port}", f"--delay={args.delay}", f"--loss={args.loss}"],
            cwd=GAME, stdout=open(logs / "hunt-proxy.log", "w"), stderr=subprocess.STDOUT, env=env)
    time.sleep(1.5)
    heroes = [int(h) for h in args.heroes.split(",")]
    clients = [f"client{i + 1}" for i in range(len(heroes))]
    for index, hero in enumerate(heroes, start=1):
        extra = [f"--test-reconnect-at={args.reconnect_at}"] if args.reconnect_at > 0 and index == 1 else []
        start(f"client{index}", godot + ["--", "--connect=127.0.0.1", f"--port={client_port}",
                                          f"--hero={hero}",
                                          "--hunt-bot", f"--metrics-at={at}", f"--quit-after={at + 2}"] + extra)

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
            print(f"FAIL  {name} ölçüm üretmedi (log: {logs}/hunt-{name}.log)")
            failed = True
    if failed:
        return 1

    def check(ok, message):
        nonlocal failed
        print(("ok    " if ok else "FAIL  ") + message)
        failed = failed or not ok

    def pick(rows, key):
        return next((r for r in rows if key in r), {})

    server = metrics["server"]
    stats = pick(server, "victories")
    hunt = pick(server, "hunt_phase")
    victories = int(stats.get("victories", 0))
    defeats = int(stats.get("defeats", 0))
    waves_cleared = int(stats.get("waves_cleared", 0))
    player_hits = int(stats.get("player_hits", 0))
    dodged = int(stats.get("strikes_dodged", 0))
    check(victories == 1 and hunt.get("hunt_phase") == "VICTORY",
          f"sunucu avı zaferle bitirdi (zafer {victories}, yenilgi {defeats}, durum {hunt.get('hunt_phase')})")
    check(waves_cleared >= WAVES, f"en az {WAVES} dalga temizlendi ({waves_cleared})")
    check(int(hunt.get("active_enemies", -1)) == 0, "av bitince etkin düşman kalmadı")
    # Savrulan vuruş sayılır: botlar düşmanları vuruş menziline girmeden
    # öldürebilir, isabet ve kaçınma sayısı o zaman şansa kalır.
    strikes = int(stats.get("enemy_strikes", 0))
    check(strikes > 0,
          f"düşmanlar saldırdı (vuruş {strikes}, isabet {player_hits}, kaçınılan vuruş {dodged})")
    check(int(pick(server, "hits").get("hits", 0)) > 0, "oyuncular düşmanlara hasar verdi")
    ready = int(pick(server, "ready_count").get("ready_count", -1))
    check(ready == len(heroes), f"sonuç ekranında herkes \"Tekrar oyna\" dedi ({ready}/{len(heroes)})")
    server_boons = check_boons(check, pick, server, len(heroes), WAVES, len(heroes))
    check_quests(check, (logs / "hunt-server.log").read_text(errors="replace"), len(heroes))
    check_social(check, pick, server, {name: metrics[name] for name in clients},
                 away="client1" if args.reconnect_at > 0 else "")
    revives = int(pick(server, "revives").get("revives", 0))
    check(revives >= 1, f"yere düşürülen oyuncuyu takım arkadaşı kaldırdı ({revives} kaldırma)")
    if revives < 1:
        for line in (logs / "hunt-server.log").read_text(errors="replace").splitlines():
            if line.startswith("[hunt]"):
                print("       " + line)

    if args.reconnect_at > 0:
        server_log = (logs / "hunt-server.log").read_text(errors="replace")
        client_log = (logs / "hunt-client1.log").read_text(errors="replace")
        check("tutuluyor" in server_log and "yeniden bağlandı: yuva" in server_log,
              "sunucu kopan oyuncunun yuvasını tuttu ve geri verdi")
        check("[session] yeniden bağlandı" in client_log, "client1 koptu ve kendiliğinden yeniden bağlandı")
        for line in server_log.splitlines():
            if "[roster] yuva" in line and "tutuluyor" in line or "yeniden bağlandı: yuva" in line:
                print("       " + line)

    server_health = {r["player"]: int(r["health"]) for r in server if "player" in r}
    server_avatars = {r["avatar"]: (float(r["x"]), float(r["z"])) for r in server if "avatar" in r}
    check(len(server_health) == len(heroes), f"sunucuda {len(heroes)} oyuncu var ({len(server_health)})")
    weapons = pick(server, "sword_hits")
    new_heroes = pick(server, "axe_hits")
    weapons.update(new_heroes)
    names = {0: ("sword_hits", "kılıç"), 1: ("bow_hits", "buz yayı"), 2: ("staff_hits", "ateş asası"),
             3: ("axe_hits", "balta"), 4: ("knife_hits", "ikiz bıçaklar")}
    for hero in sorted(set(heroes)):
        key, label = names[hero]
        check(int(weapons.get(key, 0)) > 0, f"{label} düşmanlara isabet etti ({weapons.get(key, 0)})")
    if 3 in heroes:
        check(int(new_heroes.get("leaps_landed", 0)) > 0,
              f"Öfke Sıçrayışı indi ve vurdu ({new_heroes.get('leaps_landed', 0)} kez)")
    if 4 in heroes:
        check(int(new_heroes.get("passive_first_blood", 0)) > 0,
              f"İlk Kan canı tam düşmana fazla vurdu ({new_heroes.get('passive_first_blood', 0)} kez)")
    if 3 in heroes:
        print(f"bilgi Kan Öfkesi: {new_heroes.get('passive_blood_rage', '?')}")
    if 2 in heroes:
        check(int(weapons.get("burn_hits", 0)) > 0, f"ateş düşmanları yaktı ({weapons.get('burn_hits', 0)} yanma vuruşu)")
    if 1 in heroes:
        check(int(weapons.get("chills", 0)) > 0, f"buz düşmanları üşüttü ({weapons.get('chills', 0)} kez)")

    # Kahraman pasifleri ve Çatlama (Okçu + Büyücü birlikteyse ikisi de devreye girmeli).
    passives = pick(server, "shatters")
    if 1 in heroes:
        check(int(passives.get("passive_keen_eye", 0)) > 0,
              f"Keskin Göz uzaktaki hedefe fazla vurdu ({passives.get('passive_keen_eye', 0)} kez)")
    if 1 in heroes and 2 in heroes:
        check(int(passives.get("shatters", 0)) > 0,
              f"Çatlama: üşümüş düşmana ateş vurdu ({passives.get('shatters', 0)} kez)")
    print(f"bilgi pasifler: Sarsılmaz {passives.get('passive_steadfast', '?')}, "
          f"Kor Zinciri {passives.get('passive_ember_chain', '?')}")
    # Bilgi: süreç duraklamaları (yoğun işlemcide netfox saati atlatır; düzeltmenin nedeni olabilir).
    print(f"bilgi sunucu duraklaması: {pick(server, 'stalls').get('stalls', '?')}")
    rule = RULES.get(args.chapter, "")
    server_rule = pick(server, "rule_state")
    if rule:
        check(server_rule.get("rule") == rule, f"bölüm kuralı açık ({server_rule.get('rule')})")
        done = int(pick(server, "rule_done").get("rule_done", 0))
        goal = RULE_GOALS.get(rule, 1)
        check(done >= goal, f"kuralın hedefi tamamlandı ({rule}: {done}/{goal})")
    for name in clients:
        rows = metrics[name]
        health = {r["player"]: int(r["health"]) for r in rows if "player" in r}
        check(health == server_health, f"{name}: oyuncu canları sunucuyla aynı ({health})")
        check(boon_slots(rows) == server_boons, f"{name}: lütuflar sunucuyla aynı ({boon_slots(rows)})")
        client_hunt = pick(rows, "hunt_phase")
        check((client_hunt.get("hunt_phase"), client_hunt.get("wave"), client_hunt.get("active_enemies"))
              == (hunt.get("hunt_phase"), hunt.get("wave"), hunt.get("active_enemies")),
              f"{name}: av durumu sunucuyla aynı ({client_hunt.get('hunt_phase')})")
        if rule:
            mine = pick(rows, "rule_state").get("rule_state")
            check(mine == server_rule.get("rule_state"), f"{name}: kural durumu sunucuyla aynı ({mine})")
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
              f"(sınır {args.max_correction} m, istemci duraklaması {net.get('stalls', '?')})")

    for name, _, log in procs:
        big = [line for line in log.read_text(errors="replace").splitlines()
               if "büyük düzeltme" in line or "girdi yok" in line]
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


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=24585)
    parser.add_argument("--delay", type=int, default=0)
    parser.add_argument("--loss", type=float, default=0.0)
    parser.add_argument("--duration", type=float, default=100.0)
    # Her istemcinin kahramanı (0 Şövalye/kılıç, 1 Okçu/yay, 2 Büyücü/asa).
    parser.add_argument("--heroes", default="0,1,2")
    parser.add_argument("--max-correction", type=float, default=1.0)
    parser.add_argument("--logs", default=str(ROOT / "tmp-test-logs"))
    parser.add_argument("--solo", action="store_true")
    parser.add_argument("--tower", action="store_true")
    parser.add_argument("--tower-quit", action="store_true")
    parser.add_argument("--daily", action="store_true")
    parser.add_argument("--evolve", action="store_true")
    parser.add_argument("--deal", action="store_true")
    parser.add_argument("--chapter", type=int, default=1)
    # Zorluk kademesi: 0 Normal, 1 Zor, 2 Kâbus (elitler özellik taşır).
    parser.add_argument("--tier", type=int, default=0)
    # client1 bu saniyede bağlantısını koparır ve yeniden bağlanır (0: kapalı).
    parser.add_argument("--reconnect-at", type=float, default=0.0)
    args = parser.parse_args()
    if args.tower_quit:
        return run_tower_quit(args)
    if args.tower:
        return run_tower(args)
    if args.daily:
        return run_daily(args)
    if args.evolve or args.deal:
        args.solo = True
    return run_solo(args) if args.solo else run(args)


if __name__ == "__main__":
    sys.exit(main())
