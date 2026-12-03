# Cawdom logo kılavuzu

## 1. Logo
**Fikir:** Kahramanların gagalı başlığı önden görünüyor ve tacını takmış. Caw (karga sesi) + Kingdom.

**Versiyonlar:** yatay (ana), dikey, yalnız sembol, yalnız yazı.

**Dosyalar**
- Bu klasördeki SVG'ler asıl çizimlerdir. Her yerleşimin beş hali var: `color` (açık zemin), `on-dark` (koyu zemin), `black`, `white`, `mono-night` (tek renk mor).
- `appicon-master.svg` uygulama ikonu, `appicon-small.svg` 64 px ve altı için sade çizim, `android-*.svg` adaptive icon katmanları.
- Oyunun kullandığı PNG'ler `game/assets/brand/` içinde: `cawdom_icon.png` (1024, proje ve iOS ikonu) ve `cawdom_logo_on_dark.png` (lobi başlığı).

## 2. Boşluk payı
Logonun dört yanında en az **taç yüksekliği** kadar boş alan bırak. Logo büyüdükçe bu pay da büyür.

## 3. En küçük boyut
| Versiyon | Ekran |
|---|---|
| Yatay logo | 120 px genişlik |
| Dikey logo | 72 px genişlik |
| Sembol | 24 px. Daha küçüğü için `cawdom-symbol-small-black.svg` (kaşsız, iri gözlü sade çizim) |

Küçük ikon boyutları gerektiğinde `appicon-small.svg` kullanılmalı.

## 4. Renk
| Ad | HEX | RGB | Kullanım |
|---|---|---|---|
| Gece moru | #2B1A55 | 43, 26, 85 | Başlık, yazı, koyu zemin |
| Altın | #FFC83D | 255, 200, 61 | Gaga, koyu zeminde taç |
| Koyu altın | #F5A623 | 245, 166, 35 | Açık zeminde taç, ikon zemini |
| Açık altın | #FFE08A | 255, 224, 138 | İkon zemininin parlak merkezi |
| Krem | #FFF6E0 | 255, 246, 224 | Gözler, koyu zeminde başlık ve yazı |

CMYK ve Pantone karşılıkları belirlenmedi; baskı gerekirse matbaayla birlikte seçilmeli.

**Onaylı eşleşmeler:** renkli logo beyaz ya da krem zeminde · `on-dark` gece moru ya da siyah zeminde · `mono-night` altın zeminde · fotoğraf ve oyun görseli üstünde `white` ya da `black`.

## 5. Yazı
CAWDOM yazısı font değildir, harfler tek tek çizildi. Bu yüzden lisans gerekmez ama yazıyı klavyeden yazıp taklit etme, dosyayı kullan. Oyun içi metinler için ayrı bir font seçilmedi.

## 6. Yapma
Esnetme ya da basıklaştırma · palet dışı renge boyama · döndürme · gölge, kontur, parlama ekleme · sembol ile yazının oranını ya da arasını değiştirme · karışık zeminde kutusuz kullanma.

## 7. Açık konular
- Logo için marka benzerlik taraması yapılmadı.
- Geometri kodla çizildi; istersen bir vektör editöründe (Inkscape, Illustrator) son rötuş yapılabilir.
