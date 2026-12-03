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

# 2. parça: yapay zekâ takım arkadaşı (Yoldaş)

## Oyunda ne değişti

- "Ava çık" ile tek başına oynayınca yanına yapay zekâ ile oynayan bir takım arkadaşı, **Yoldaş**, gelir. Senin seçmediğin bir kahramanı alır (Şövalyenin yanına Okçu, Okçunun yanına Büyücü).
- Yoldaş en yakın düşmana saldırır, düşmanın vuruşundan kaçar, menzilli silahla mesafe korur, özel gücünü kullanır ve yere düşen oyuncuyu kaldırır. Düşman yokken senin yanında durur.
- Bir arkadaşın odana katılınca Yoldaş yerini ona bırakır; arkadaşın çıkarsa geri gelir.
- Sonuç ekranında Yoldaş her zaman "hazır" sayılır.
- Ayarlarda "Yapay zekâ takım arkadaşı" ile kapatılabilir (varsayılan açık).
- Düşman sayısı ve boss canı Yoldaş'ı da oyuncu sayar (2 kişilik av).

![Yoldaş takım panelinde ve sahada](images/faz3-yoldas.png)

## Sunucu otoriterliği

Yoldaş ağda gerçek bir oyuncu değildir: kimliği negatiftir (-1) ve girdisi sunucuda üretilir (`CompanionInputSource`). Bu girdi de diğer oyuncularınki gibi sunucu kurallarından geçer. Ödül hesabı yalnızca gerçek oyunculara yazılır.

## Doğrulama

- Birim testleri: 185/185 (yeni `test_companion_rules.gd`).
- `hunt_check.py --solo` (CI'ya eklendi): oda sahibi + 1 Yoldaş, av zaferle bitti, Yoldaş 98 kez isabet etti, sonuçta 2/2 hazır, betik hatası yok.
- Elle: tek başına oda kuruldu, bir istemci katıldı. Yoldaş yuvasını bıraktı; istemci çıkınca geri geldi.

## Yer tutucular ve eksikler

- Yoldaş'ın davranışı test botunun davranışıdır; daha "insan gibi" tepki gecikmesi ve hedef seçimi sonra ayarlanabilir.
- Adanmış sunucu odalarında (eşleştirme) eksik oyuncu yerine Yoldaş koymak eşleştirme işiyle gelecek.

# 3. parça: bağlantı koparsa ava geri dönme

## Oyunda ne değişti

- Bağlantın koparsa (Wi-Fi gitti, uygulama arka plana alındı ve bağlantı düştü) oyun kendiliğinden yeniden bağlanmayı dener: 3 saniye arayla 6 deneme. Lobide "Bağlantı koptu, yeniden bağlanılıyor (1/6)..." yazar.
- Sunucu, kopan oyuncunun yerini 60 saniye tutar. Geri gelince aynı kahramanla, aynı yerde, aynı canla devam edersin. Bu sürede karakterin olduğu yerde bekler; düşmanlar ona da vurabilir, takım arkadaşları kaldırabilir.
- 60 saniye içinde dönmezsen yer boşalır (tek başına odada yerine Yoldaş gelir).
- Sonuç ekranında verdiğin "Tekrar oyna" oyu da yeni bağlantına taşınır.

## Sunucu otoriterliği

Sunucu oyuncuyu hesabından tanır: backend ile girildiyse bilet içindeki oyuncu kimliği (yeniden bağlanırken yeni bilet alınır; eski bilet ikinci kez kabul edilmez), biletsiz odada uygulamanın açılışta ürettiği rastgele kimlik. Aynı oyuncu gelince eski bağlantı bırakılır ve yuva yeni bağlantıya geçer; karakterin durumu (can, konum, yerde olma) sunucuda kalır, sıfırlanmaz.

## Doğrulama

- Birim testleri: 190/190.
- `hunt_check.py --reconnect-at 15 --delay 75 --loss 2` (CI'ya eklendi): client1 15. saniyede kopar, sunucu yerini tutar, client1 kendiliğinden geri bağlanır, av zaferle biter, herkes aynı durumu görür.
- `hunt_check.py --solo`, `hunt_check.py --delay 75 --loss 2`, `net_check.py --delay 75 --loss 2`: başarılı.

## Doğrulanmayanlar

- Biletli (backend) yeniden bağlanma yalnızca CI'daki backend testinde dolaylı denendi; kopma senaryosu orada yok.
- Telefonda gerçek kopma (uçak modu, arka plan).
- Oda sahibinin (tek başına ya da yerel ağ odası) kendisi koparsa oda kapanır; buna yeniden bağlanma yok.
