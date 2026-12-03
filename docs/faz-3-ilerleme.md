# Faz 3 ilerleme – 1. parça: Faz 2 kapanışı ve "Tekrar oyna" akışı

## Oyunda ne değişti

- **Tekrar oyna / hazırım:** Av bitince sonuç ekranı artık 8 saniye sonra kendiliğinden kapanmıyor. Herkes "Tekrar oyna"ya basınca (en erken 1,5 sn sonra) yeni av başlıyor. Basan oyuncunun düğmesi "Hazırsın" olur ve altında "Hazır 2/3 · takım bekleniyor · 31 sn" yazar. Biri hiç basmazsa yeni av en geç 45 saniye sonra başlar, böylece oda takılı kalmaz. Odadan çıkan oyuncu sayımdan düşer.
- **FPS ölçümü:** Ayarlardaki "Ağ ve FPS göstergeleri" açılınca son 10 saniyenin ortalama ve en düşük FPS'i de görünür. Telefondaki 30 FPS hedefini ölçmek için.

![Sonuç ekranı, hazır bekleme](images/faz3-tekrar-oyna.png)

## Sunucu otoriterliği

"Tekrar oyna" yalnızca bir istektir: istemci sunucuya bildirir, sunucu isteği yalnızca av bitmişken ve odadaki oyunculardan kabul eder, tick içinde sayar ve yeni avın ne zaman başlayacağına kendisi karar verir (`HuntRules.restart_due`). İstemcilere yalnızca hazır sayısı ve son başlama tick'i gönderilir.

## Doğrulama

- Birim testleri: 182/182 geçti (yeni: hazır olunca yeniden başlama, `FpsMeter`).
- Av testi 4 oyuncuyla (Şövalye, Okçu, Büyücü, Şövalye), 75 ms gecikme ve %2 kayıp: zafer, boss dahil. Faz 2'nin "4 oyunculu test" maddesi bulutta botlarla karşılandı.
- Av testi 3 oyuncuyla: botlar sonuç ekranında "Tekrar oyna" der, sunucu 3/3 hazır sayar.
- Sonuç ekranı Godot'da render edilip gözle kontrol edildi.

## Doğrulanmayanlar

- Telefonda FPS: senin ölçümün gerekiyor (Ayarlar > Ağ ve FPS göstergeleri).
- Gerçek kişilerle 4 oyunculu oyun (botlarla denendi).
