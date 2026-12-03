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
