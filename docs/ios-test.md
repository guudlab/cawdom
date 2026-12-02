# iPhone'da test (Mac olmadan)

Crowzi'nin iOS derlemesi GitHub Actions üzerinde üretilir. Çıkan `.ipa` imzasızdır;
Sideloadly yükleme sırasında kendi Apple kimliğinle imzalar.

## 1. .ipa'yı üret ve indir

1. GitHub'da depoda **Actions** sekmesini aç, soldan **iOS derlemesi** iş akışını seç.
2. **Run workflow** düğmesine bas (ya da `ios-build` dalına bir commit it).
3. İş bitince çalıştırma sayfasının altındaki **Artifacts** bölümünden
   `Crowzi-ios-ipa` dosyasını indir. İnen dosya bir zip'tir; içinden
   `Crowzi-unsigned.ipa` çıkar.

## 2. Sideloadly ile yükle (Windows)

1. Windows'a iTunes ve iCloud'un **Apple sitesinden indirilen** sürümlerini kur
   (Microsoft Store sürümleri Sideloadly ile çalışmaz).
2. iPhone'u kabloyla bağla, telefonda "Bu bilgisayara güven" de.
3. Sideloadly'yi aç, `Crowzi-unsigned.ipa` dosyasını sürükle, Apple kimliğini yaz, **Start**.
4. Telefonda **Ayarlar > Genel > VPN ve Cihaz Yönetimi** altından kendi Apple
   kimliğine güven.
5. iOS 16 ve sonrası için **Ayarlar > Gizlilik ve Güvenlik > Geliştirici Modu**'nu aç
   (telefon yeniden başlar).

Ücretsiz Apple kimliğiyle imza 7 gün geçerlidir; süre dolunca Sideloadly ile
yeniden yüklemek yeterli. Ücretli Apple Developer hesabında süre 1 yıldır.

## 3. Oyunu dene

- **Oda kur ve oyna:** Telefon hem sunucu hem oyuncu olur. Kontrolleri ve akıcılığı
  denemek için en hızlı yol. Ağ gecikmesi olmadığı için gecikme hissini ölçmez.
- **Adrese bağlan:** Aynı Wi-Fi'daki bir bilgisayarda çalışan sunucuya IP ile bağlanır
  (bilgisayarda `godot --path game -- --server`). İlk bağlantıda iOS "yerel ağ" izni sorar.

Sol yarıya dokunup sürükleyince joystick çıkar, sağ alttaki düğme saldırıdır.

## Sınırlar

- Uygulama simgesi ve tüm görseller yer tutucudur.
- Derleme imzasızdır; App Store ya da TestFlight için uygun değildir.
- Depo özel olduğu için macOS dakikaları GitHub kotasında 10 kat sayılır. Bu yüzden
  iş akışı her commit'te değil, yalnızca elle ya da `ios-build` dalında çalışır.
