# Faz 0 raporu – Prototip ve doğrulama

Tarih: 2 Aralık 2026

## Sonuç

Faz 0'ın sorusu şuydu: Godot ve netfox ile sunucu otoriter hareket ve saldırı,
kötü mobil ağda doğru çalışıyor mu? Otomatik testlere göre **evet**: 300 ms
ping ve %5 paket kaybına kadar sunucu ve iki istemci aynı dünyayı görüyor.

**Henüz doğrulanmayan:** oyunun elde nasıl hissettirdiği. Bunu yalnızca bir
insan oynayarak söyleyebilir; aşağıda "Senden beklenen" bölümüne bak.

![Faz 0 prototipi](images/faz-0-prototip.png)

*Görüntü otomatik kayıt modunda alındı. Bu mod gerçek zamandan yavaş çalıştığı
için ekrandaki "düzeltme" sayısı gerçek oyunu yansıtmaz; gerçek zamanlı ölçümler
aşağıdaki tablodadır.*

## Ne yapıldı

- Godot 4.7.1 projesi, klasör yapısı ve bağımlılık yönü.
- Saf oyun kuralları: hareket, yakın saldırı isabeti, bekleme süresi, hasar.
- Ağ: headless sunucu, ENet bağlantısı, karakter oluşturma, client-side
  prediction ve reconciliation (netfox), diğer oyuncular için interpolation.
- Sunucu otoriter savaş: hasar yalnızca sunucuda hesaplanır ve uygulanır.
- Eğitim kuklası: sunucuya ait can, istemcilere eşitlenir.
- Geliştirme HUD'u: bağlantı menüsü, ping, tick, tahmin düzeltme sayacı.
- Yapay gecikme ve paket kaybı vekili.
- 30 birim testi ve headless ağ doğrulama betiği; ikisi de CI'da çalışır.

## Ölçümler

`tools/net_check.py`, bulut geliştirme makinesinde, sunucu ve iki bot istemci
aynı makinede. Botlar 5 saniye saldırır, 3 saniye daire çizer, sonra durur.

| Koşul (ping, kayıp) | Konum farkı (sunucu ve istemci) | Can tutarlılığı | Yerel tahmin düzeltmesi |
| --- | --- | --- | --- |
| Yerel, %0 | 0,0000 m | Aynı | 0 |
| 150 ms, %2 | 0,0000 m | Aynı | En fazla 1 kez, 0,20 m |
| 300 ms, %5 | 0,0000 m | Aynı | En fazla 1 kez, 0,20 m |

0,20 m tek bir tick'lik harekettir (6 m/sn ÷ 30 Hz).

## Bilinen eksikler

- **Karakter oluşturma yarışı:** Yüksek paket kaybında bir istemci, diğer
  oyuncunun karakterini oluşturmadan önce o karaktere ait veri alabiliyor ve
  kısa süre hata satırı yazıyor. Durum kendiliğinden düzeliyor. Faz 1'de
  karakter oluşturma sunucu onaylı hale getirilecek.
- **Gecikme telafisi yok:** Sunucu, saldırıyı kuklanın şimdiki konumuna göre
  değerlendirir. Kuklalar durduğu için fark etmiyor; hareketli düşmanlarla
  Faz 2'de ele alınacak.
- **Gerçek cihaz ölçümü yok:** Android ve iOS dışa aktarımı ve FPS ölçümü
  henüz yapılmadı.
- **Güvenlik:** Bağlantıda kimlik doğrulama ve şifreleme yok. Nakama bileti ve
  DTLS Faz 1'de eklenecek.
- **Yer tutucular:** Kapsül karakterler, silindir kuklalar, klavye girdisi,
  geliştirme HUD'u ve `core/balance.gd` içindeki sabitler geçicidir; kodda
  `PLACEHOLDER` ile işaretlidir.

## Senden beklenen

1. Godot 4.7.1'i kur, README'deki üç komutla sunucu ve iki oyuncu aç.
2. Gecikme vekiliyle 150 ms ping'de hareket ve saldırının nasıl hissettirdiğini
   söyle. Faz 0'ın çıkış ölçütü bu cevaptır.
3. Varsa düşük segment bir Android telefonu ve Mac erişimini bildir; Faz 1'de
   cihaz dışa aktarımı için gerekecek.

## Faz 1'de sırada

Dedicated server Docker imajı ve bulutta çalıştırma, Nakama kurulumu ve misafir
girişi, bilet doğrulamalı bağlantı, dokunmatik joystick, Android dışa aktarımı,
sunucu onaylı karakter oluşturma ve yeniden bağlanma.
