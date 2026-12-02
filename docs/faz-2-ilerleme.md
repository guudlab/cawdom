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
