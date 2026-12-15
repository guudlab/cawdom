# Sayfa sistemi ("Sahne" görünüşü)

Kaan'ın 2026-12-10 kararı: ayarlar gibi küçük iletişim kutuları dışında bütün
pencereler tam sayfa olur ve "A · Sahne" görünüşünü kullanır (koyu, doygun
zemin; ortada ışık alan 3B model). Bu belge her sayfanın uyduğu kuralları ve
ortak parçaları anlatır. Sayfalar: Ekipman (`ui/lobby/gear_page.gd`), Günün
Avı (`ui/lobby/daily_page.gd`), Karga Kulesi (`ui/lobby/tower_page.gd`), Dükkân
(`ui/lobby/shop_page.gd`), Sezon Yolu (`ui/lobby/season_page.gd`), Modlar
(`ui/lobby/mode_page.gd`, lobideki Modlar düğmesi açar).

## Altı kural

1. **Tek yıldız.** Her sayfada bir tane 3B model vardır (kahraman, canavar,
   silah) ve zemindeki ışık onun arkasından yayılır.
2. **Sayfanın kendi rengi.** Zemin, sayfanın renginde bir noktadan yayılan
   ışık ve yavaş dönen hüzmelerdir. Ekipman lacivert, Günün Avı kor kırmızısı,
   Karga Kulesi gece moru, Canavar Defteri orman yeşili, Dükkân deniz yeşili,
   Sezon Yolu altın turuncu.
3. **Kutu içinde kutu yok.** Sayfada en çok bir panel bulunur (ör. seçili
   eşya). Geri kalan her şey doğrudan zeminde ya da tek kat plakada durur.
4. **Tek parlak düğme.** Ana eylem turuncudur (`ButtonSkin.Role.PRIMARY`) ve
   sağ alttadır. "Al" her zaman yeşildir. İkincil düğmeler beyazdır
   (`Role.LIGHT`). Gri yalnızca kilitli ya da karşılanamayan, kırmızı yalnızca
   rozet ve silme içindir.
5. **Yazı yerine sayı ve resim.** Paragraf yok; ikon, sayı, çubuk var.
   Geliştirici notları oyuncuya gösterilmez.
6. **Aynı iskelet.** Sol üstte geri düğmesi ve başlık, yanında hap biçimli
   sekmeler ya da kısa bir not (kalan süre), sağ üstte yalnızca o sayfayla
   ilgili para birimleri.

Yazılarda ve kartlarda dış çizgi (kontür) yoktur; kalınlık hissini plakanın
alt kenarı ve yumuşak gölge verir.

## Parçalar

| Parça | Dosya | Ne yapar |
| --- | --- | --- |
| `UiPage` | `ui/widgets/ui_page.gd` | İskelet: zemin ışığı, geri, başlık, sekmeler (`set_tabs`, `tab_changed`, `set_tab_badge`), başlık notu (`set_note`), cüzdan (`set_wallet`), güvenli alan içinde `body`. |
| `PageSkin` | `ui/theme/page_skin.gd` | Renkler (nadirlik, panel, satır), plaka, hap çip, rozet, eşya karosu, maliyetli düğme. |
| `UiPlate` | `ui/widgets/ui_plate.gd`, `ui/theme/plate.gdshader` | Dış çizgisiz, alt kenarlı plaka. İçine çocuk konabilir. |
| `ModelView` | `ui/widgets/model_view.gd` | 3B modeli saydam zeminle gösterir; kamerayı kendisi sığdırır. Ekransız süreçte model kurmaz. |
| `ChestTrack` | `ui/widgets/chest_track.gd` | Ödül yolu: ilerleme çubuğu, eşit aralıklı sandıklar, ulaşılanda yeşil "Al". |
| `Role.LIGHT` | `ui/theme/button_skin.gd` | Beyaz ikincil düğme. |

## Yeni sayfa nasıl kurulur

```gdscript
class_name OrnekPage
extends UiPage

func _init() -> void:
	super._init("Başlık", [Color("6fa8ff"), Color("2f55c8"), Color("141a52")])
	set_tabs(["Bir", "İki"])
	tab_changed.connect(func(_index: int) -> void: _show_tab())
	# İçerik `body` içine kurulur; ışığın merkezi `set_light` ile verilir.
```

Lobi sayfayı `add_child` ile ekler, `_cover_stage(page)` ile sayfa açıkken
kendi 3B sahnesini gizler ve `apply_safe_area` içinde sayfanınkini de çağırır.

## Önizleme

```
xvfb-run -a godot --path game --resolution 1560x720 -s tools/gear_preview.gd -- \
    --hero=0 --select=u1 --tab=0 --safe-area=108,0,108,38 --shot=/tmp/ekipman.png
xvfb-run -a godot --path game --resolution 1560x720 -s tools/page_preview.gd -- \
    --page=daily --score=5420 --safe-area=108,0,108,38 --shot=/tmp/gunun-avi.png
xvfb-run -a godot --path game --resolution 1560x720 -s tools/page_preview.gd -- \
    --page=tower --best=12 --claimed=5 --shot=/tmp/kule.png
xvfb-run -a godot --path game --resolution 1560x720 -s tools/page_preview.gd -- \
    --page=season --day=2026-12-13 --points=630 --claimed=1,2,3,4,5 --shot=/tmp/sezon.png
xvfb-run -a godot --path game --resolution 1560x720 -s tools/shop_preview.gd -- \
    --tab=0 --bought --safe-area=108,0,108,38 --shot=/tmp/dukkan.png
```

## Dükkân

Altın Dükkânı (Kaan'ın onayı 2026-12-11). Kurallar `core/shop_rules.gd`,
sayılar `data/shop.json` (PLACEHOLDER). Rastgele içerikli hiçbir şey satılmaz,
her teklifin içeriği ve fiyatı baştan görünür, gerçek para ve Mavi Elmas
satışı yoktur. "Fırsatlar": solda Günün Yıldızı (3B modeli olan nadir silah,
yan etkisi kartta yazar), sağda Günün Hediyesi (ücretsiz altın) ve beş altın
teklifi; teklifler tarihten türetilir, herkes aynı günü görür. "Kostümler":
haftalık vitrin, renk tonu kostümler Mavi Tüy, destansı kostüm Mavi Elmas ile.
Alınan şey ödül kartlarıyla (ChestOpening) gösterilir. Hediye alınmadıysa
lobideki Dükkân karosunda rozet çıkar.

## Sıradaki sayfalar

Canavar Defteri ve Kostümler, Kupa Yolu ve Giriş Ödülü, Krallık'ın üst çubuğu, son olarak lobi düğmeleri ve Oda.

## Sezon Yolu

"Sahne Vitrini" (Kaan'ın seçimi 2026-12-13; eski kasaba yolunun yerine).
Solda sayfanın yıldızı: sezonun Kraliyet kostümünü giymiş 3B kahraman
(Kraliyet sırasındaki ilk kostüm). Sağda `SeasonTrack`: üstte Kraliyet
sırası, ortada ışık rayı (`season_rail.gdshader`, ilerlemeye kadar dolu,
içinden altın ışık akar, basamaklarda numaralı ışık düğümü), altta ücretsiz
sıra. Ödüller kutusuz durur; altlarında kendi renklerinde ışık havuzu vardır.
Alınabilir ödül zıplar, yıldız kıvılcımı çıkarır, altında yeşil "Al" durur.
Alınınca resim sıkışıp parlar, ışık halkası ve yıldızlar saçılır, altın ve
para birimleri cüzdana uçar, sonra sandık açılışı gösterilir. Sayfa açılınca
ray soldan çizilir ve ödüller sırayla belirir; yeni basamağa ulaşıldıysa ray
dolar ve yeni düğüm ışıkla açılır. Efektleri azalt açıkken zıplama, kıvılcım,
akış ve uçuş olmaz.
