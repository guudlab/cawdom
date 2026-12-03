# Faz 4A: Gelişim çekirdeği, ilerleme notları

Tasarım: "Cawdom: Gelişim ve PvP Tasarım Belgesi" (Kaan onayladı, 3 Aralık 2026).
Kaan iki mimari değişikliği onayladı: denge sayıları veri dosyalarına taşınır;
seviye, envanter ve malzemeler Nakama'da yalnızca sunucunun yazabildiği kayıtlarda tutulur.

## Parça 1: XP, malzeme ve günlük boss sandığı

Çalışan:
- `game/data/progression.json`, `materials.json`, `loot.json`: seviye eğrisi (1-30),
  av XP'si, malzemeler (Diken Lifi, Yosun Kabuğu, Böğürtlen Tacı Parçası), düşüş tabloları.
  Bütün sayılar PLACEHOLDER (ilk tahmin).
- `GameData` veri dosyalarını okur; `ProgressionRules` seviye/XP, `LootRules` düşüş hesabı.
- Av zaferle ya da yenilgiyle bitince sunucu her oyuncu için ayrı düşüş atar
  (`RewardService`). Zafer: 50 altın + ortak malzeme; boss sandığı: +70 altın +
  1 Taç Parçası. Günün ilk 3 boss sandığından sonra sandık yarıya iner.
  Yenilen av: 15 altın, 1 Diken Lifi, en az 40 XP.
- Nakama (`crowzi.lua`): `progress/profile` kaydı (kahraman XP'si, malzemeler,
  günlük sayaç), yalnızca sunucu yazar. Yeni RPC'ler: `get_progress` (oyuncu kendi
  kaydını okur), `server_get_progress` (yalnızca http_key). `grant_hunt_reward`
  artık XP ve malzeme de yazar; kilit, ilerleme ve cüzdan tek işlemde (`multi_update`).
  Bilinmeyen malzeme, bilinmeyen kahraman ve sınır üstü değerler reddedilir.
- Av sonu ekranı: altın, XP (seviye atlama), malzeme toplamı, bugünkü boss sandığı.

Henüz yok:
- Seviyenin can/hasara etkisi (sunucunun maç başında oyuncu ilerlemesini okuması gerekir).
- Ekipman, şanssızlık koruması (ekipmanla gelir), üretim, yetenek dalları, Güç Puanı.
- Lobide seviye ve envanter gösterimi.

Testler: `test_progression_rules.gd`, `test_loot_rules.gd`, `test_reward_summary.gd`;
`tools/backend_check.py` gerçek Nakama ile XP, malzeme, günlük sayaç, yinelenen
istek ve sahte istekleri doğrular (CI "Backend (Nakama) uçtan uca" işi).

## Parça 2: Seviyenin can ve hasara etkisi

Çalışan:
- `ProgressService` (sunucu): oyuncu odaya kabul edilince ilerlemesini Nakama'dan
  (`server_get_progress`) okur, kahramanının seviyesini avatara uygular. Kahraman
  değişince ve av ödülü kaydedilince seviye yeniden hesaplanır.
- `Player.level` eşitlenir; can (`max_health`), kaldırılınca gelen can ve saldırı/özel
  güç hasarı seviye başına %3 büyür (`ProgressionRules.scaled`).
- Yapay zekâ takım arkadaşı odadaki en yüksek oyuncu seviyesini alır.
- Oyuncu adının yanında "Sv N" görünür (baş üstü ve sol üst kart).
- `ServerBackend`: sunucudan Nakama'ya http_key ile yapılan çağrılar tek yerde.

Bilinen sınır: backend olmayan odalarda (telefonda tek başına deneme, yerel ağ)
ilerleme okunmaz ve herkes 1. seviyededir. Kalıcı ilerleme sunucu barındırma
(hosting) kararından sonra cihazda görünür.

Test: `backend_check.py` oyuncuya önceden 300 XP yazar; sunucu odaya girişte
seviye 3 ve 106 can uygulamalı.

## Parça 3: Ekipman (yuvalar, nadirlik, düşüş, takma)

Çalışan:
- `game/data/items.json`: 5 şablon (Diken Kılıcı, Yosun Yayı, Kor Asası, Kabuk Zırh,
  Tüy Tılsımı), 4 nadirlik (Sıradan/Nadir/Destansı/Efsanevi, ağırlık 60/30/9/1),
  düşüş şansı (boss sandığı %100, azaltılmış sandık %50, bosssuz zafer %25), çanta sınırı 60.
- `GearRules`: bonus = taban x nadirlik gücü x seviye; silah hasar, zırh can, tılsım
  özel güç bekleme süresini (en fazla %40) azaltır. Silahlar kahramana özel.
- Şanssızlık koruması: 10 boss sandığında Destansı çıkmadıysa 10. sandık en az Destansı.
- Nakama: çanta (`inventory`), takılı eşyalar (`equipped`), sayaç (`pity`).
  `equip_item` RPC'si eşyanın oyuncuya ait olduğunu ve yuvaya uyduğunu doğrular.
- Oyun sunucusu takılı eşyaları odaya girişte okur (`ProgressService`); bonuslar
  `Player.gear_*` ile eşitlenir. Hasar = taban x seviye x (1 + silah).
- Lobide "Ekipman" penceresi: üç yuva, çanta, Tak/Çıkar, malzemeler.
- Av sonu ekranında düşen eşya nadirlik rengiyle görünür.

Henüz yok: perkler (yan etkiler), ekipman seviyesi yükseltme, üretim, eritme.
Çanta dolarsa yeni eşya şimdilik atlanır (eritme gelince malzemeye dönecek).
Telefonda backend olmadığı için Ekipman penceresi bunu söyleyen bir mesaj gösterir.

## Parça 4: Ekipman seviyesi, eritme ve üretim

- `game/data/economy.json`: seviye yükseltme tablosu (nadirlik başına her seviye için
  altın, şablon malzemesi, Destansı/Efsanevi'de her 5 seviyede 1 Taç Parçası), eritme
  ve üretim (Nadir, Destansı, Efsanevi) maliyetleri. Eritmek her zaman üretmekten ucuz.
- Bu dosya artık tek kaynak: Nakama da aynı `game/data` klasörünü okuyor
  (`docker-compose.yml` onu `gamedata` olarak bağlar, `crowzi.lua` `nk.file_read` ile okur).
  Malzeme, şablon ve nadirlik listeleri Lua'da ayrıca yazılmıyor.
- Nakama RPC'leri: `upgrade_item`, `salvage_item` (takılı eşya eritilemez), `craft_item`.
  Maliyet ve sahiplik Nakama'da doğrulanır; kayıt ve cüzdan tek işlemde yazılır.
- Ekipman penceresi: eşyaya dokununca seçilir; Yükselt ve Erit maliyetleriyle, Üret
  penceresi şablon x nadirlik düğmeleriyle. Yetmeyen kaynakta düğme kapalı.

Yayına alırken: Nakama sunucusuna `game/data` klasörü de `modules/gamedata` olarak
kopyalanmalı (yoksa modül açılışta hata verir).

## Geçici test kaydı (PLACEHOLDER, TEST MODU)

Sunucu barındırma (VPS) gelene kadar telefonda ilerleme kaybolmasın diye
eklendi. Backend adresi yokken (tek başına deneme ya da yerel ağ odasının
sahibi) XP, seviye, altın, malzeme ve eşyalar `user://test_save.json`
dosyasında saklanır (`game/backend/test_save.gd`). Kurallar Nakama ile aynıdır
ama dosya cihazdadır, yani **hileye açıktır** ve yalnızca test içindir.

- Backend'e bağlanınca hiç kullanılmaz; gerçek kayıt her zaman Nakama'dır.
- Yalnızca odayı açan bu cihazdaki oyuncuya yazar.
- Başsız (headless) süreçlerde kapalıdır; yerelde denemek için `CROWZI_TEST_SAVE=1`.
- Sonuç ekranında altın "Altın (test kaydı)", Ekipman penceresinde "Test modu" yazar.
- Kaldırmak için: `test_save.gd`, testi ve `TestSave` geçen satırlar silinir.
