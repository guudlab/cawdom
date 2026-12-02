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
CROWZI_TICKET_SECRET=<.env içindeki değer> \
CROWZI_BACKEND_URL=http://127.0.0.1:7350 \
CROWZI_BACKEND_HTTP_KEY=<.env içindeki NAKAMA_HTTP_KEY> \
godot --headless --path game -- --server
```

Son iki değişken verilmezse av ödülü oyunculara gösterilir ama hesaba yazılmaz.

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

## Av ödülü

1. Av zaferle bitince oyun sunucusu odadaki oyuncuların ödülünü hesaplar.
2. Sunucu, `grant_hunt_reward` RPC'sini `NAKAMA_HTTP_KEY` ile çağırır. Bu RPC
   oyuncu oturumuyla çağrılamaz; istemci kendine ödül yazamaz.
3. Nakama altını oyuncunun cüzdanına ekler. Aynı av kimliği için ikinci istek
   ödül vermez, bu yüzden sunucu ağ hatasında isteği yineleyebilir.
4. Sunucu sonucu oyunculara bildirir; istemci cüzdanı backend'den yeniden okur.

## Doğrulama

```
python3 tools/backend_check.py --godot <godot> --secret <CROWZI_TICKET_SECRET> \
    --http-key <NAKAMA_HTTP_KEY>
```

İki biletli bot istemcinin kabul edildiğini, biletsiz istemcinin reddedildiğini,
av ödülünün cüzdanlara tam bir kez yazıldığını ve oyuncu oturumuyla ya da yanlış
anahtarla yapılan ödül isteğinin reddedildiğini kontrol eder. CI'da her PR'da çalışır.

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
- Ödül sabit 50 altındır ve henüz harcanacak bir yer yoktur.
- Backend'e ulaşılamazsa sunucu ödül isteğini 3 kez dener; hâlâ başarısızsa ödül
  kaybolur ve oyuncuya "kaydedilmedi" yazılır. Kalıcı yeniden deneme kuyruğu yok.
- Bilet tekrar kullanımı (replay) koruması tek sunucu sürecinin belleğindedir.
