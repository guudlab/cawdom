# Sandıklar, Mavi Elmas ve kostümler (2026-12-13)

Kaan'ın kararı (2026-12-13):

- Sandıklardan belli olasılıklarla bir şey çıkar; her sandıkta her şey çıkmaz.
- Hiçbir kostüm ücretsiz ya da Mavi Tüy ile alınmaz: kostümler Mavi Elmas ile alınır.
- Mavi Elmas yüksek seviyeli sandıklardan (Platin, Elmas), Sezon Yolu'ndan ya da
  (ileride) gerçek parayla gelir.

## Oyunda şimdi

| Sandık | Altın | Malzeme | Boss malz. | Ekipman | Mavi Elmas |
|---|---|---|---|---|---|
| Tahta | 40-80 | 2-4 | - | %8 (sıradan) | - |
| Altın | 120-200 | 5-8 | 1 | %30 (sıradan %27, nadir %3) | - |
| Platin | 300-450 | 10-14 | 2 | %30 | %30 · 5-15 |
| Elmas | 600-900 | 18-22 | 3 | %30 | %75 · 15-40 |

Sayılar `game/data/chests.json` içinde; oyundaki "Ne çıkar?" penceresi
(`ChestOddsModal`, `ChestRules.odds`) aynı tablodan okur, ayrıca elle yazılmaz.

- Dükkân: Günün Hediyesi artık **Günün Sandığı** (ücretsiz Tahta Sandık, günde bir).
  Altın Sandık her gün 600 altına satılır. Her sandık kartında "?" düğmesi olasılıkları açar.
  Mavi Elmas çıkaran sandık (Platin, Elmas) dükkânda satılmaz (`ShopRules.offers` süzer).
- Sezon Yolu: alınamayan sandık ödülüne dokununca aynı pencere açılır.
- Kostüm: `costumes.json` içinde `source: "shop"` olanlar Mavi Elmas ile alınır
  (nadir 150, destansı 350; `shop.json` `costumes.prices`), Kostümler penceresinden
  ve dükkânın haftalık vitrininden. `source: "season"` kostümler yalnızca Kraliyet
  şeridinde. Kostüm parçası (shards) ve parçayla alma kalktı; tekrar gelen kostüm
  50 Mavi Elmas olur.
- Sezon Yolu: kostüm parçası ödülleri Mavi Elmas oldu; ücretsiz şeritte de
  Mavi Elmas var (basamak 15, 26, 30).

## Gerçek para (henüz yok, plan)

Mağaza entegrasyonu yapılmadı. Sıra:

1. Apple Developer ve Google Play hesapları, ürün kimlikleri (ör. `gems_80`, `gems_500`).
2. Godot için IAP eklentisi (iOS StoreKit 2, Android Play Billing).
3. Satın almayı sunucu doğrular (Supabase Edge Function ile makbuz doğrulama);
   Mavi Elmas bakiyesi sunucuda tutulur. Şimdiki cihaz kaydı (TestSave) hileye açık.
4. Dükkâna "Mavi Elmas" sekmesi; yasal sayfalar (gizlilik, kullanım şartları).

## Sandık gerçek para ya da Mavi Elmas ile satılırsa

Şu an sandıklar yalnızca ücretsiz ya da oyunda kazanılan altınla alınıyor, bu
yüzden aşağıdakiler henüz geçerli değil. Sandık (ya da sandık veren Kraliyet
Yolu) gerçek para veya parayla alınan Mavi Elmas ile satılınca:

- **Apple (App Store kuralı 3.1.1)** ve **Google Play**: rastgele ödül veren
  ücretli her şeyde olasılıklar satın almadan önce gösterilmeli. "Ne çıkar?"
  penceresi bunu karşılıyor.
- **Yaş sınırı (PEGI, Haziran 2026'dan beri)**: ücretli rastgele içerik olan
  oyunlar varsayılan olarak **PEGI 16** alır. Hedef kitle daha gençse sandığı
  parayla satmamak gerekir.
- **Brezilya**: 18 yaş altı oyunculara ücretli rastgele içerik (loot box) satışı
  yasak (2026-03-17'den beri).
- Belçika ve Hollanda gibi ülkelerde ayrıca kumar kuralları sorun çıkarabilir.

Önerim: sandığı parayla satmamak, parayla yalnızca Mavi Elmas ve kostüm satmak.
Platin ve Elmas sandıklar oyunda ve Sezon Yolu'nda kazanılmaya devam etsin.
Kraliyet Yolu parayla satılınca içindeki sandıklar da ücretli rastgele içerik
sayılır; o gün gelince bu karar yeniden ele alınmalı.
