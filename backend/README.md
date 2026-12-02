# Backend (Nakama + PostgreSQL)

Oyuncu hesapları ve oyun sunucusuna giriş biletleri burada yönetilir.

## Çalıştırma

```
cd backend
cp .env.example .env     # değerleri değiştir (openssl rand -hex 32)
docker compose up -d
```

- İstemci API'si: `http://<makine>:7350`
- Yönetim konsolu: `http://127.0.0.1:7351` (yalnızca aynı makineden)

Oyun sunucusu aynı bilet anahtarıyla başlatılır:

```
CROWZI_TICKET_SECRET=<.env içindeki değer> godot --headless --path game -- --server
```

Anahtar verilmezse sunucu geliştirme modunda açılır ve bağlanan herkesi kabul
eder; bu durum sunucu logunda "bilet doğrulaması KAPALI" olarak görünür.

## Akış

1. İstemci cihaz kimliğiyle misafir girişi yapar (`/v2/account/authenticate/device`).
2. İstemci `issue_match_ticket` RPC'sini çağırır. Nakama, oyuncu kimliğini ve 60
   saniyelik bitiş zamanını içeren bileti `CROWZI_TICKET_SECRET` ile imzalar.
3. İstemci oyun sunucusuna bağlanır ve bileti gönderir.
4. Oyun sunucusu imzayı, süreyi ve tek kullanımı doğrular. Geçerliyse oyuncuya
   karakter yuvası verir; 5 saniye içinde geçerli bilet gelmezse bağlantıyı keser.

Anahtar yalnızca Nakama'da ve oyun sunucusunda bulunur, istemciye gönderilmez.

## Doğrulama

```
python3 tools/backend_check.py --godot <godot> --secret <CROWZI_TICKET_SECRET>
```

İki biletli bot istemcinin kabul edildiğini ve biletsiz istemcinin reddedildiğini
kontrol eder. CI'da her PR'da çalışır.

## Yer tutucular ve bilinen sınırlar

- `CROWZI_GAME_SERVER` tek bir sabit oyun sunucusu adresidir. Eşleştirme ve oda
  başına sunucu ataması Faz 4'te gelecek.
- Misafir kimliği cihazda düz dosyada durur; uygulama silinince hesap kaybolur.
  Apple/Google ile hesap bağlama henüz yok.
- Nakama API'si HTTP üzerinden çalışır. Yayın ortamında önüne TLS (HTTPS)
  sonlandıran bir ters vekil konmalı; iOS da düz HTTP'ye yalnızca yerel ağda izin verir.
- Oyun trafiği (ENet/UDP) henüz şifreli değil; DTLS sonraki adımdır.
- Kabul edilmemiş bir bağlantı, kesilene kadar (en fazla 5 saniye) odanın durum
  yayınını alabilir; hiçbir şeyi değiştiremez.
- Bilet tekrar kullanımı (replay) koruması tek sunucu sürecinin belleğindedir.
