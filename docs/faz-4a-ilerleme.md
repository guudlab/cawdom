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
