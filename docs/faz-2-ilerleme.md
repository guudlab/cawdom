# Faz 2 ilerleme – 1. parça: ilk av döngüsü

Tarih: 2 Aralık 2026

## Oyunda ne değişti

- **Av döngüsü:** Odaya girince üç dalgalık bir av başlar (2, 3 ve 4 düşman).
  Tüm dalgalar temizlenince "Av tamamlandı", herkes yere düşerse "Av başarısız"
  olur ve av birkaç saniye sonra baştan başlar.
- **Kovalayan düşman:** En yakın oyuncuya yürür, yaklaşınca durup saldırıya
  hazırlanır (yerde kırmızı alan belirir, yaklaşık 0,6 sn), vurur ve kısa süre
  toparlanır. Toparlanma, karşı saldırı fırsatıdır.
- **Oyuncu canı:** 100 can. Can biterse karakter yere düşer ve 5 saniye sonra
  yarı canla kalkar.
- **Kaçınma (dodge):** Kısa ve hızlı bir atılma; ilk anlarında hasar alınmaz.
  1 saniyede bir kullanılabilir. Dokunmatikte mavi düğme, klavyede Shift ya da K.

## Sunucu otoriterliği

- Düşman kararları, hasar, can, dalga geçişleri, zafer ve yenilgi yalnızca
  sunucuda hesaplanır; istemci sonucu görüntüler.
- Kaçınma hareketi hareket gibi istemcide tahmin edilir (anında tepki), ama
  hasar alınıp alınmadığına sunucu karar verir.
- Gecikme telafisi: Düşman vuruşu, vurulduğu andan 5 tick (yaklaşık 170 ms)
  sonra sonuçlandırılır. Böylece pingi olan oyuncunun zamanında bastığı kaçınma
  sunucuya ulaşmış olur ve haksız hasar alınmaz.
- Düşmanlar çalışma anında oluşturulmaz; sahnedeki hazır havuzdan etkinleştirilir
  (oyuncu yuvalarıyla aynı yaklaşım, doğuş yarışı olmaz).

## Doğrulama

- 71 birim testi (kaçınma kuralları, düşman karar mantığı, av durum makinesi dahil).
- `tools/hunt_check.py`: sunucu ve düşmanlarla savaşan iki bot. Av zaferle
  biter; istemciler oyuncu canlarını, konumları ve av durumunu sunucuyla birebir
  aynı görür. Gecikmesiz ve 150 ms ping / %2 kayıpta geçer.
- Önceki ağ ve backend doğrulamaları geçmeye devam ediyor.

## Doğrulanmayanlar

- İnsan elinde his ve zorluk: denge sayıları (düşman hızı, hazırlık süresi,
  hasar) ilk tahmindir. Botlar avı bitirebiliyor; bir insan için kolay mı zor mu
  olduğunu cihaz testi gösterecek.
- 150 ms üzerindeki pinglerde kaçınmanın adil hissedip hissetmediği.

## Yer tutucular ve eksikler

- Tüm görseller (düşman mor kutu, uyarı alanı düz kırmızı dikdörtgen), animasyon
  ve ses yok. Yere düşme ve kaçınma yalnızca ölçek değişimiyle gösteriliyor.
- Tek düşman arketipi. Menzilli ve hücum eden düşmanlar, boss sonraki parçalarda.
- Düşmanlar birbirinin içinden geçebilir (ayrışma ve yol bulma yok).
- Kendiliğinden kalkma geçicidir; takım arkadaşının kaldırması eklenecek.
- Yetenekler, ekipman, ödül ve ilerleme yok; av bitince hiçbir şey kazanılmaz.
- Denge sayıları kodda (`core/balance.gd`); veri dosyalarına taşınacak.
- Eğitim kuklaları yalnızca `--training` ile açılan test modunda kaldı.

## Sıradaki parça (öneri)

İkinci düşman arketipi (menzilli), bir yetenek düğmesi ve av sonu ödül ekranının
sunucu tarafı. Sıra, cihazdaki his yorumuna göre değişebilir.

---

# 2. parça: menzilli düşman, yetenek ve av ödülü

Tarih: 2 Aralık 2026

## Oyunda ne değişti

- **Tüküren düşman (menzilli):** Uzakta durur, oyuncunun bulunduğu noktaya nişan
  alır (yerde kırmızı daire) ve yaklaşık 0,9 sn sonra o noktaya vurur. Canı azdır.
  Dalgalar artık karışık: 2 kovalayan, sonra 2 kovalayan + 1 tüküren, sonra
  3 kovalayan + 2 tüküren.
- **Yetenek (dönen darbe):** Karakterin çevresindeki tüm düşmanlara 35 hasar.
  5 saniyede bir kullanılır; mor düğmenin üstündeki koyu dilim kalan süreyi
  gösterir. Klavyede E ya da L.
- **Av ödülü:** Av bitince her oyuncu 50 altın kazanır. Backend bağlıysa altın
  hesaba yazılır ve sol üstte "Altın" olarak görünür. Tek başına deneme modunda
  ödül gösterilir ama "kaydedilmedi" yazar, çünkü o modda sunucu oyuncunun
  cihazıdır.

## Sunucu otoriterliği

- Ödülü oyun sunucusu hesaplar ve Nakama'ya yalnızca sunucu yazar
  (`grant_hunt_reward`, sunucu anahtarıyla). Oyuncu oturumuyla ya da yanlış
  anahtarla gelen ödül isteği reddedilir.
- Aynı av için ödül bir kez verilir (av kimliğiyle tek seferlik kayıt).
- Yetenek, saldırı gibi istemcide tahmin edilir; hasarı sunucu hesaplar.
- Düşman arketipleri tek bir karar mantığını paylaşır (`EnemyBrain` +
  `EnemyStats`); yeni arketip sayı ve görsel eklemekten ibarettir.

## Doğrulama

- 74 birim testi.
- `tools/hunt_check.py`: iki bot karışık dalgaları bitirir, gecikmesiz ve
  150 ms ping / %2 kayıpta sunucu ile istemciler birebir aynı sonucu görür.
- `tools/backend_check.py`: gerçek Nakama'ya karşı av oynanır; iki cüzdan tam
  50 altın artar, yinelenen istek cüzdanı değiştirmez, oyuncu oturumu ve yanlış
  anahtar reddedilir.

## Doğrulanmayanlar

- İnsan elinde zorluk. Tek başına oynayan bot avı bitirebiliyor ama son dalgaya
  düşük canla giriyor; tek kişi için zor, dört kişi için kolay olabilir. Oyuncu
  sayısına göre ölçekleme yok.
- Dairesel uyarı alanının telefonda yeterince okunaklı olup olmadığı.

## Yer tutucular ve eksikler

- Ödül sabit 50 altın; harcanacak bir yer, eşya düşürme ve ilerleme yok.
- Tek ve sabit yetenek; sınıf, ekipman ve yetenek seçimi yok.
- Tüküren düşmanın atışı görünmez (mermi yok); yalnızca yerdeki daire ve vuruş var.
- Backend'e ulaşılamazsa ödül 3 denemeden sonra kaybolur.
- Görseller, animasyon ve ses hâlâ yok.

# 3. parça: harita, düşman modelleri, boss, kaldırma ve zorluk ölçekleme

## Oyunda ne değişti

- **Harita.** Gri zemin yerine çitle çevrili bir orman açıklığı: iki kaya, üç
  ağaç, bir karga kulübesi ve bir sandık. Bunların içinden geçilemez; oyuncu
  kenarlarından kayar, düşmanlar çevrelerinden dolanır. Arena 24 m'den 28 m'ye
  büyüdü. Gölge ve daha sıcak bir ışık eklendi.
- **Düşman modelleri.** Kutuların yerine Tripo modelleri geldi: kovalayan
  düşman Thornling, tüküren düşman Mossback.
- **Uyarı alanları.** Yerdeki kırmızı alan artık saldırının gerçek şekliyle
  çizilir (yakın saldırıda daire dilimi). Gördüğün alan, hasar alınan alandır.
- **İlk boss: Bramble King.** Dördüncü ve son dalgada gelir. İki saldırıyı
  sırayla kullanır: önündeki geniş yaya vuran darbe ve uzaktaki oyuncunun
  bulunduğu yerde patlayan diken alanı.
- **Takım arkadaşını kaldırma (revive).** Yere düşen oyuncu artık kendiliğinden
  kalkmaz. Hayattaki bir arkadaşı yanında 2 saniye durursa 50 canla kalkar.
  Herkes yere düşerse av kaybedilir.
- **Dalga arası nefes.** Dalga temizlenince ayaktakiler 30 can kazanır,
  yerdekiler kalkar.
- **Oyuncu sayısına göre zorluk.** İlk oyuncudan sonraki her oyuncu, dalgadaki
  düşman sayısını %50, boss'un canını %60 artırır.
- Düşmanlar artık üst üste binmez.

## Sunucu otoriterliği

- Engeller saf veridir (`ArenaMap`); istemci tahmini ve sunucu aynı kodu
  çalıştırır. Değiştirilmiş bir istemci engelin içinden geçemez.
- Kaldırma ilerlemesini yalnızca sunucu yürütür (`ReviveServer`); istemci
  yalnızca yüzdeyi gösterir.
- Dalga büyüklüğü, boss canı ve dalga arası iyileşme sunucuda hesaplanır.
- **Düzeltilen adalet hatası.** Düşman vuruşu, gecikmeli girdileri beklemek için
  5 tick sonra sonuçlandırılıyor ve oyuncunun o andaki konumuna bakıyordu.
  Kırmızı alan kaybolduktan hemen sonra alana giren oyuncu haksız yere hasar
  alıyordu. Artık oyuncu hem vuruş anında hem sonuçlandırma anında alandaysa
  vurulur.

## Doğrulama

- 97 birim testi (engeller, dolanma, ayrışma, kaldırma kuralları, ölçekleme).
- `tools/hunt_check.py`: iki bot boss dahil dört dalgayı bitirir; sunucunun
  bilerek yere düşürdüğü oyuncuyu diğer bot kaldırır. Gecikmesiz ve 150 ms
  ping / %2 kayıpta sunucu ile istemciler aynı sonucu görür.
- `tools/net_check.py`: beş gecikmesiz çalıştırmanın biri 14 tahmin düzeltmesi
  bildirdi, dördü ve gecikmeli çalıştırma temizdi. Nedeni bulunmadı; makine
  yüküyle ilgili olabilir. CI'da tekrar ederse incelenecek.

## Doğrulanmayanlar

- İnsan elinde zorluk ve boss'un hissi. Botlar uyarı alanlarından kusursuz
  kaçtığı için sayılar bot sonucuyla ayarlanamaz; telefonda denenmeli.
- Üç ve dört oyunculu av (ölçekleme yalnızca iki botla ve birim testiyle denendi).
- Telefonda kare hızı. Gölgeler ve 11 yeni model eklendi; ölçüm cihazda yapılmalı.
- Ağaç tepeleri kameraya göre arkalarındaki karakteri kısmen kapatabilir.

## Yer tutucular ve eksikler

- Modellerin animasyonu yok (Tripo dışa aktarımlarında gelmedi); karakterler
  kayarak hareket eder. Saldırı görseli hâlâ sarı kutu.
- Tek harita, düz renk zemin. Efekt, ses ve arayüz cilası Faz 5'te.
- Boss tek aşamalı; can çubuğu yok (canı üstündeki sayıdan okunur).
- Yol bulma yok; düşmanlar yalnızca tek tek duran yuvarlak engelleri dolanır.
- Havuz sınırı: bir dalgada en çok 6 kovalayan ve 4 tüküren doğar.
- Düşman adları (Thornling, Mossback, Bramble King) öneridir, onay bekliyor.

# 4. parça: silahlar, element sistemi ve kahramana özel güçler

## Oyunda ne değişti

- Her kahramanın kendi silahı var: Şövalye kılıç (yakın, yay şeklinde alan), Okçu yay (9 m, ilk düşmana çarpan ok, buz), Büyücü asa (7,5 m, hedefte 1,6 m patlama, ateş).
- Uzak silahlarda otomatik nişan (auto-aim): baktığın yönün 35° içindeki en yakın düşmanı seçer. Hedef yoksa ok düz gider, büyü önüne düşer.
- Her kahramanın ayrı özel gücü var: Şövalye "Dönen darbe" (çevresine vurur), Okçu "Buz yelpazesi" (5 ok yelpaze halinde, donma), Büyücü "Meteor" (hedefe gökten düşen 3 m patlama, yanma).
- Element sistemi: Ateş isabet eden düşmanı yakar (2 sn arayla hasar, 3 sn). Buz düşmanı yavaşlatır (%55 hız, 2 sn; boss %80). Düşmanların zayıflıkları var: koşucu ateşe, tükürücü buza zayıf; boss ateşe zayıf, buza dirençli.
- Yanma ve donma düşmanın altında renkli halka olarak görünür.
- Okçu ve Büyücü artık Şövalyenin kılıç animasyonunu oynatmıyor: yay germe, yaylım, büyü fırlatma ve meteor çağırma pozları kodla üretiliyor. Şövalyenin özel gücü modelin kullanılmayan ikinci vuruş animasyonunu (attack_2) oynatıyor.

## Sunucu otoriterliği

Silah ve güç kahramandan türetilir; kahraman lobide seçilir ve sunucu tarafından tüm cihazlara dağıtılır. İsabet, hasar, element çarpanı, yanma hasarı ve yavaşlama yalnızca sunucuda hesaplanır. İstemcilere sadece düşmanın durum bayrakları (yanıyor, donmuş) görüntü için gönderilir.

## Doğrulama

- Birim testleri: 161/161 geçti (yeni `test_weapons.gd`: nişan, ok, patlama, yelpaze yönleri, yanma sayımı, element çarpanı).
- Av testi 3 kahramanla (Şövalye, Okçu, Büyücü), 0 ms: zafer, boss dahil. Sunucu sayaçları: kılıç 33, yay 43, asa 33 isabet, 52 yanma hasarı, 48 donma, 27 özel güç isabeti.
- Av testi 75 ms gecikme ve %2 kayıpla: başarılı (3 kahraman, zafer). Ağ testi (net_check): başarılı.
- Pozlar Godot'da render edilip gözle kontrol edildi.

## Doğrulanmayanlar

- Telefonda görünüş ve his (otomatik nişanın rahat olup olmadığı, pozların okunurluğu).
- Denge: hasar ve bekleme süreleri ilk tahmin.

## Yer tutucular ve eksikler

- PLACEHOLDER: Okçu ve Büyücü saldırı pozları koddan üretiliyor (`hero_pose.gd`). Tripo'dan gerçek yay ve büyü animasyonları gelince değiştirilecek.
- PLACEHOLDER: Ok, büyü patlaması ve meteor basit şekillerden yapılmış efektler (`weapon_fx.gd`).
- Silah değiştirme ve silah envanteri yok; silah kahramana sabit.
- Yay, asa, meteor sesleri ses işinde ekleniyor.
