# Cawdom

**Build Your Kingdom. Rule the Battle.**

Cawdom (çalışma adı: Crowzi), 2-4 kişilik çevrimiçi co-op odaklı özgün bir mobil aksiyon RPG'dir.
Sunucu otoriter (server-authoritative) mimariyle geliştirilir: can, hasar,
ödül ve ekonomi gibi kritik veriler istemciye bırakılmaz.

## Durum

**Faz 0 – Prototip ve doğrulama.** Gri kutu arena, ağ üzerinden çalışan
karakter hareketi ve yakın saldırı, yapay gecikme altında otomatik doğrulama.
Ayrıntılar: [docs/faz-0-raporu.md](docs/faz-0-raporu.md).

## Teknoloji

| Katman | Seçim |
| --- | --- |
| Motor | Godot 4.7 (Compatibility renderer), statik tipli GDScript |
| Gerçek zamanlı ağ | Godot multiplayer (ENet) + [netfox](https://github.com/foxssake/netfox) |
| Oyun sunucusu | Headless Godot, oda başına bir süreç |
| Backend (Faz 1) | Nakama + PostgreSQL |
| Test | [GUT](https://github.com/bitwes/Gut) + `tools/net_check.py` |

Kararların gerekçesi: [docs/adr/0001-teknoloji-yigini.md](docs/adr/0001-teknoloji-yigini.md).

## Klasörler

```text
game/        Godot projesi (istemci ve headless sunucu aynı proje)
  core/      Saf oyun kuralları: sahneden bağımsız, testlerle korunur
  gameplay/  Karakter, düşman ve arena
  net/       Oturum, karakter oluşturma, ağ ölçümleri
  server/    Yalnızca sunucuda sonuç üreten kod (hasar)
  ui/        Arayüz (şimdilik geliştirme HUD'u)
  tests/     GUT birim testleri
  tools/     Geliştirme araçları (yapay gecikme vekili)
tools/       Depo düzeyi betikler (ağ doğrulama)
docs/        Raporlar ve mimari kararlar
```

Bağımlılık yönü tektir: `core` hiçbir şeye bağlı değildir; `gameplay` yalnızca
`core`'a; `net`, `server` ve `ui` ise `gameplay` ve `core`'a bağlıdır.

## Çalıştırma

[Godot 4.7.1](https://godotengine.org/download) gerekir. `game/project.godot`
dosyasını editörle açıp F5'e basabilir veya komut satırını kullanabilirsin.

Aynı bilgisayarda iki oyunculu deneme (üç terminal):

```bash
cd game
godot --headless -- --server            # 1) sunucu
godot -- --connect=127.0.0.1            # 2) birinci oyuncu
godot -- --connect=127.0.0.1            # 3) ikinci oyuncu
```

Kontroller: WASD veya ok tuşları ile hareket, Boşluk veya J ile saldırı.

Kötü ağ koşulunu denemek için araya gecikme vekili koy (tek yön 75 ms = 150 ms
ping, %2 paket kaybı) ve oyuncuları vekilin portuna bağla:

```bash
godot --headless -s tools/lag_proxy.gd -- --listen=24566 --target=127.0.0.1:24565 --delay=75 --loss=2
godot -- --connect=127.0.0.1 --port=24566
```

## Testler

```bash
cd game
godot --headless --import                               # ilk kez veya dosya eklenince
godot --headless -s addons/gut/gut_cmdln.gd -gexit      # birim testleri
cd ..
python3 tools/net_check.py --godot godot --delay 75 --loss 2   # ağ doğrulaması
```

`net_check.py` bir sunucu ve iki bot istemci başlatır; sonunda herkesin aynı
konumları ve aynı düşman canlarını gördüğünü, hasarın yalnızca sunucuda
hesaplandığını doğrular.

## Üçüncü taraf kod

`game/addons/netfox`, `game/addons/netfox.internals` (v1.49.12, MIT) ve
`game/addons/gut` (v9.6.1, MIT) depoya kopyalanmıştır; lisansları kendi
klasörlerindedir.
