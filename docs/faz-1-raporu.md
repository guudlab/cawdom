# Faz 1 raporu – Temel altyapı

Tarih: 2 Aralık 2026

## Yapılanlar

| Konu | Durum | Nasıl doğrulandı |
|---|---|---|
| Sunucu atamalı karakter yuvaları (4 oyuncu) | Çalışıyor | Ağ doğrulaması, 150 ms ping ve %2 kayıpta |
| Dokunmatik joystick ve saldırı düğmesi | Çalışıyor, cihazda his onayı bekliyor | Birim testleri (joystick matematiği), ekransız çalıştırma |
| Telefonda tek başına deneme modu | Çalışıyor | Bot ile çalıştırma |
| iOS `.ipa` derlemesi (Mac'siz) | Derleniyor, cihazda açılış onayı bekliyor | GitHub Actions, 26 MB imzasız `.ipa` |
| Dedicated server dışa aktarımı ve Docker imajı | Çalışıyor | CI: imaj derlenir, konteynere bot istemci bağlanır |
| Nakama + PostgreSQL (docker compose) | Çalışıyor | CI: compose ile ayağa kalkar |
| Misafir girişi | Çalışıyor | CI: iki bot ayrı hesapla giriş yapar |
| Biletle doğrulanan oyun sunucusu bağlantısı | Çalışıyor | CI: biletliler kabul, biletsiz ret; birim testleri |

Toplam 49 birim testi geçiyor. CI her PR'da üç iş çalıştırır: birim testleri ve ağ
doğrulaması, dedicated server imajı, backend uçtan uca.

## Güvenlik modeli (bu fazda eklenen)

- Oyun sunucusu, backend'in imzaladığı kısa ömürlü (60 sn) bileti doğrulamadan
  hiçbir bağlantıya karakter vermez. İmza anahtarı istemcide bulunmaz.
- Bilet tek kullanımlıktır; aynı hesap aynı odaya iki kez giremez.
- Anahtar tanımlı değilse sunucu geliştirme modundadır ve bunu loga yazar.

## Doğrulanmayanlar

- Hiçbir şey gerçek bir iPhone'da denenmedi: uygulamanın açılışı, dokunmatik his,
  kare hızı ve pil/ısı ölçümü Kaan'ın cihaz testini bekliyor.
- Android dışa aktarımı yapılmadı.
- Docker imajı bir registry'ye gönderilmiyor ve hiçbir yerde barındırılmıyor;
  barındırma seçimi (sağlayıcı, bölge) henüz yapılmadı.
- Bilet tekrar kullanımı (replay) ve aynı hesapla çift giriş, kod incelemesiyle
  doğrulandı; otomatik testi yok.

## Yer tutucular

- Tüm görseller, uygulama simgesi ve menü.
- Tek sabit oyun sunucusu adresi (eşleştirme Faz 4).
- Misafir kimliği cihazda düz dosyada; kalıcı hesap bağlama yok.
- Nakama varsayılan `server_key` değeri.
- Oyun trafiği şifresiz (DTLS yok), Nakama API'si HTTP (TLS için ters vekil gerekir).
- Reddedilen bağlantı kesilirken sunucu logunda birkaç zararsız "Unable to send
  packet" satırı görülür.

## Sonraki adım

Faz 2 (çekirdek oynanış): gerçek karakter kontrolcüsü, yetenekler, düşman yapay
zekâsı ve ilk av döngüsü. Ondan önce Kaan'ın iPhone'daki his değerlendirmesi
bekleniyor; kontrol ya da gecikme hissi kötüyse önce o düzeltilir.
