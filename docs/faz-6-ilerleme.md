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
