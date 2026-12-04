# Faz 6: Yayın hazırlığı, ilerleme

Barındırma (sunucu kiralama) kararı beklendiği için Faz 6'nın yalnızca ona bağlı olmayan
parçaları yapılıyor. Rehber: Claude-Code-Game-Studios reposundaki yayın kontrol listesi
(`launch-checklist`, `release-checklist`); çerçeve bu repoya kurulmadı.

## Dilim 1: sürüm ve hata kaydı

- `core/build_info.gd`: oyun sürümü `0.5.0` (iOS'ta da `short_version` 0.5.0). iOS derlemesi
  commit kısa kimliğini ve tarihi `build_info.txt` dosyasına yazar; lobinin sol alt köşesinde
  "v0.5.0 · a1b2c3d · 2026-12-03" görünür. Hata bildirirken bu satırı söylemek yeterli.
- Telefonda dosyaya log yazma açık (`debug/file_logging`, son 5 dosya). iOS'ta Dosyalar
  uygulamasından görmek için ayrıca paylaşım ayarı gerekir (yapılmadı).

## Dilim 2: oyundan önce bekleme odası

Kaan'ın isteği: oda kodu oyun başladıktan sonra değil, oyundan önce verilsin; oynayacak
arkadaş yoksa botlarla başlanabilsin.

- Lobide "Arkadaşlarla oyna" penceresi: **Oda kur** (Av, Düello 1v1, Düello 2v2) ve
  **Koda katıl**. "Ava çık" ve "Dost Düellosu" düğmeleri eskisi gibi hemen botlarla başlar.
- Oda kurulunca oyun başlamaz: bekleme odası ekranında büyük oda kodu, katılanlar ve boş
  yerler görünür (düelloda takımlarıyla). Oda sahibinde iki düğme var:
  - **Başla**: yalnızca odadakiler oynar (düello için en az 2 oyuncu gerekir).
  - **Botlarla başla**: boş yerlere bot gelir (düelloda iki takım tamamlanır, avda tek
    oyuncunun yanına yoldaş gelir; iki ve daha çok oyuncuyla avda bot gelmez).
  Katılan arkadaş "Oda sahibi başlatınca oyun başlar" yazısını görür.
- Sunucuda `server/room_gate.gd` (RoomGate): `gathering` eşitlenir; kapalıyken av ve düello
  yöneticileri çalışmaz, bot gelmez. Kurallar `core/room_rules.gd` içinde (birim testli).
- Doğrulama: `tools/room_check.py` (oda sahibi + katılan istemci; av ve 2v2 düello). CI'da
  iki adım olarak çalışır. Test argümanı `--room-start=S`: oda bekleme odası açılır ve oda
  sahibi S saniyede botlarla başlatır.
- Devamı (aynı gün): oyun bitince sonuç ekranındaki düğme "Odaya dön" olur; herkes hazır
  deyince ya da süre dolunca oda bekleme ekranına döner, botlar çıkar. Oda sahibi odada modu
  değiştirebilir (Av, 1v1, 2v2; odadakiler yeni moda sığmalı), herkes kendi kahramanını
  odada seçebilir. `room_check.py` düelloda kısa bir maçtan sonra odaya dönüşü de dener.
- Bilinen: oyun başladıktan sonra katılan arkadaş doğrudan oyuna girer.

## İkinci av bölümü: Sisli Bataklık (2026-12-04)

- Bölümler artık veri dosyasında: `game/data/chapters.json` (ad, boss türü ve adı,
  dalgalar, zemin/sis/ışık rengi). Okuyan sınıf `core/hunt_chapters.gd` (HuntChapters).
  `Balance.HUNT_WAVES` kaldırıldı. Yeni bölüm = JSON'a bir kayıt + düşman sahneleri.
- Lobideki av kartında ▲/▼ ile bölüm seçilir; seçim Session.chapter ile açılan odaya geçer,
  HuntDirector.chapter istemcilere eşitlenir. Test argümanı `--chapter=N` (1'den başlar).
- Yeni düşmanlar (CC0, Quaternius; bkz. assets/LICENSES-CC0.md):
  - Sis Yarasası (`bat_enemy`): önünde şerit belirir, hazırlık bitince şerit boyunca dalar
    ve ucuna varır. Yana kaçan kurtulur. Buza zayıf.
  - Zehir Balçığı (`slime_enemy`): yanına gelince kendi çevresinde daire belirir ve şişer,
    sonra patlar ve kendisi de ölür. Ateşe zayıf.
  - Sis Canavarı (`fog_boss`, BossEnemy'den): dokunaç darbesi (geniş yay), zehir yağmuru
    (uzak daire) ve balçık çağırma (mor halka; havuzdaki boş balçıklardan 2 tane doğar).
    Canı yarıya inince öfkelenir.
- Bataklık görünümü: `gameplay/chapter_look.gd` zemini yeşile çeker, sis ve ışık rengini
  bölümden alır. PLACEHOLDER: engeller ve süsler iki bölümde aynı.
- Bilinen: hazır modellerin hazırlık klibi olmadığından yarasa ve boss hazırlanırken gövde
  kodla şişer/basılır. Zehir havuzu (yerde kalan alan) yapılmadı. Sayılar ilk tahmin.
- Doğrulama: `tools/hunt_check.py --chapter 2` (sunucu + 3 istemci ve `--solo`).
- Bölümler sırayla açılır (Kaan, 2026-12-04): bir bölümün bossu yenilince sıradaki açılır.
  İlerleme kaydında `chapters_cleared` (yenilen bölüm sayısı); yalnızca sunucu yazar
  (Nakama `grant_hunt_reward` alanı `chapter_cleared`, test modunda TestSave). Sıra
  atlanamaz: açılmamış bölümün bossu sayılmaz. Lobi kaldığın (en son açılan) bölümü seçer,
  oklar yalnızca açılmış bölümler arasında gezer; sonuç ekranı "Yeni bölüm açıldı" der.
  PLACEHOLDER: oyun sunucusu odanın bölümünün açık olup olmadığını henüz denetlemiyor
  (lobi engelliyor); hileli istemci kilitli bölümü oynayabilir ama kilit açamaz.
- Her bölümün kendi haritası (2026-12-04): chapters.json `map` alanı ("forest", "marsh").
  Engeller `ArenaMap.LAYOUTS` (bataklık: MARSH_OBSTACLES, kuru ağaç, yosunlu kaya, kalıntı),
  görsel tema `MapScenery.THEMES` (zemin dokuları, süsler, dış halka, çit rengi, su
  birikintileri). Bataklık parçaları Quaternius Stylized Nature MegaKit (CC0), zemin
  dokuları `tools/gen_ground.py`. Düello her zaman orman yerleşimindedir.
- Sonuç ekranında "Sonraki bölüm" (2026-12-04): av bossu yenilerek bittiyse sunucu
  `HuntDirector.next_chapter`ı eşitler; düğmeye basan hazır sayılır ve sunucu yeni avı
  (ya da odayı) o bölümle açar. Test botu da basar; `hunt_check.py --solo` denetler.

## Yayın kontrol listesi (bugünkü durum)

| Konu | Durum |
| --- | --- |
| Sürüm numarası ve derleme kimliği | Var |
| Telefonda hata kaydı | Dosyaya yazılıyor; dışarı alma yok |
| Sunucu ve Nakama barındırma | Bekliyor (Kaan'ın kararı) |
| Apple/Google hesap bağlama | Bekliyor (barındırmadan sonra) |
| App Store / TestFlight | Apple geliştirici hesabı gerekiyor |
| Gizlilik politikası, yaş derecelendirmesi | Yok |
| Yer tutucu sesler, yer tutucu sayılar | Hâlâ PLACEHOLDER (bkz. faz belgeleri) |
| Test kaydı (TestSave) | Barındırma gelince kaldırılacak |

### Donmalar (takılma) ve ısınma

- Düşmanlar havuzda gizli beklediği için gölgelendiricileri (shader) ilk göründükleri
  anda derleniyordu; dalga başında, elit ışığında ve boss gelişinde kısa donma yapıyordu.
- `gameplay/fx/render_warmup.gd`: oyuna girerken (ve bölüm değişince) her düşman
  türünün görünümünü, gizli efekt ağlarını, patlama türlerini ve bir nokta ışığını
  4 kare boyunca zeminin altında çizer, sonra siler.
- Ölçüm: FPS göstergesi (ayarlar → "Ağ ve FPS göstergeleri") artık "takılma: N
  (en uzun X ms)" de yazar; 100 ms'den uzun her kare kayda `[takılma]` satırı düşer.
- Karşılaştırma için `--no-warmup` argümanı ısınmayı kapatır.
- Bu ortamın yazılımsal çizicisinde dalga ve zafer anlarındaki tekli sıçramalar
  kayboldu; gerçek telefonda doğrulanmadı.

### Bölüm 3: Donmuş Geçit

- Düşmanlar: Kemik Muhafız (yakın dövüş, dar ve uzun yay; kılıç ve oka zayıf) ve Buz
  Hayaleti (uzaktan buz küresi; ateşe zayıf). Modeller Quaternius CC0.
- Boss Buz Devi: yer sarsıntısı (kendi çevresinde büyük daire, dışına kaçılır), buz
  kayası (uzaktaki oyuncunun yerine) ve kemik çağrısı (2 Kemik Muhafız). Yarı canda öfkelenir.
- Çağırma artık türden bağımsız: `EnemyStats.summon_kind` (Sis Canavarı balçık, Buz Devi kemik).
- Harita `"frost"`: kar ve buz zemini (gen_ground.py), karlı çamlar, buzlu kayalar, buz
  tabakaları; tema `MapScenery.THEMES["frost"]`, yerleşim `ArenaMap.FROST_OBSTACLES`.
- Bölüm 2'nin sonunda "Sonraki bölüm" artık Donmuş Geçit'e götürür.
- PLACEHOLDER: sayılar ilk tahmin (Balance, "Bölüm 3"); telefonda denenecek.

### Ekipman penceresi ve yeni eşyalar

- Pencere üç sütun oldu, yazı yerine ikon: (1) kahraman portresi, üç yuva, Güç Puanı ve
  takılı eşyaların toplam bonus çipleri; (2) Tümü/Silah/Zırh/Tılsım sekmeli, nadirlik
  renkli ikon ızgarası (seviye rozeti, yan etki yıldızı, takılı tik, seçili halka) ve
  malzeme çipleri; (3) seçili eşya kartı: ad, nadirlik, Sv x/en çok, bonus, aynı
  yuvadaki takılı eşyaya göre ▲/▼ fark, yan etkiler, yükseltme maliyeti ikonlarla,
  Yükselt, Erit (iki dokunuşla onay) ve Tak/Çıkar.
- 1280x720 tuvaline sığar (eskisi alttan taşıyordu). Uzun yan etki açıklamaları kartın
  içinde kayar. Üretim penceresi de kayar ve özelliği ikonla gösterir.
- 12 yeni şablon (toplam 17): her kahramana 2 yeni silah, 3 yeni zırh, 3 yeni tılsım.
- Yeni özellikler: savunma (alınan hasar azalır, en çok %40) ve element gücü (ateş/buz
  hasarı artar). Yalnızca sunucuda hesaplanır (`Player.gear_defense`, `gear_elemental`,
  `CombatServer.defended_damage`).
- Yeni yan etkiler: Buz Dokunuşu (silah, her 4. isabet üşütür), Son Direniş (zırh, can
  %30'un altındayken %30 daha az hasar), Avcı Sezgisi (tılsım, elitlere %25 fazla hasar).
- İkonlar Quaternius Ultimate RPG Items Pack (CC0). Önizleme: `tools/gear_preview.gd`.
- PLACEHOLDER: yeni eşyaların ve yan etkilerin sayıları ilk tahmin; telefonda denenecek.

### Boss yenilince av biter

- Boss dalgasında boss(lar) ölünce geride kalan düşmanlar (çoğu bossun çağırdığı
  yardımcılar) dağılır ve zafer gelir. Önceden haritanın kenarında kalan tek bir
  yardımcı avın bitmesini engelleyebiliyordu: sonuç ekranı ve "Sonraki bölüm" hiç
  gelmiyor, bölüm açılmıyor, yeniden başlayınca aynı bölüm oynanıyordu (Kaan'ın
  telefonda bildirdiği). Sunucu kaydı: `[hunt] boss yenildi, kalan N düşman dağıldı`.

### "Sonraki bölüm" beklendikten sonra basılınca aynı bölüm

- Sonuç ekranında en kısa gösterim süresi (1,5 sn) dolduktan sonra basınca herkes
  o tick'te hazır oluyor ve yeni av aynı tick'te başlıyordu. Seçim adımdan sonraki
  evreye (INTERMISSION) bakıldığı için kayboluyor, aynı bölüm yeniden açılıyordu.
  Testlerde bot hemen bastığı için görünmüyordu.
- Düzeltme: `HuntRules.chosen_chapter` adımdan önceki evreye bakar. Test botu artık
  gerçek oyuncu gibi kısa bir süre bekleyip basar, böylece bu yol da denenir.
