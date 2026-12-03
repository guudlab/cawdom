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
