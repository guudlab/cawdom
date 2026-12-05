# Marka görselleri: GUUDLAB stüdyo logosu

Oyun açılırken önce stüdyo logosu (GUUDLAB), sonra Cawdom logosu, sonra lobi
görünür. Kod: `game/ui/studio_intro.gd`.

## Dosyalar

| Dosya | Ne |
| --- | --- |
| `docs/brand/guudlab-logo.svg` | Logonun vektör aslı (Kaan'ın PDF'inden `pdftocairo -svg` ile). |
| `game/assets/brand/guudlab/guudlab_badge.png` | Yeşil kare ve noktalar. |
| `game/assets/brand/guudlab/guudlab_monster.png` | Yaratık (açılışta zıplar). |
| `game/assets/brand/guudlab/guudlab_wordmark.png` | "GUUDLAB GAME STUDIO" yazısı. |
| `game/assets/brand/guudlab/guudlab_splash.png` | Motorun açılış görüntüsü (boot splash): 1600x900 saydam tuval, logo ortada 880 piksel. |
| `game/assets/audio/sfx/studio_sting.wav` | Logo tınısı (kendi sentezimiz: üç notalı kısa marimba tınısı, lisans sorunu yok). |

Katman PNG'leri SVG'nin 2 katı ölçeğinde (logo 1222,5 x 340,5) üretilip
kendi sınırlarına kırpıldı. Katmanların logodaki yerleri `StudioIntro`
içindeki `BADGE_RECT`, `MONSTER_RECT`, `WORDMARK_RECT` sabitleridir; logo
değişirse PNG'lerle birlikte bunlar da güncellenmelidir.

## Akış

1. iOS açılış ekranı ve motorun boot splash'i: açık zemin (`#f4f6f1`) üstünde
   duran stüdyo logosu (`project.godot`, `boot_splash/*`).
2. `StudioIntro` aynı logoyu aynı yerde devralır: yaratık zıplar, yazının
   üstünden parıltı geçer, tını çalar.
3. Mor zeminli Cawdom logosu belirir, sonra ekran açılır ve lobi görünür.
   Lobi müziği açılış bitince başlar.

Toplam yaklaşık 3,5 saniye; ekrana dokunmak açılışı kısaltır. Sunucuda,
ekransız süreçte ve doğrudan oyuna giren test açılışlarında (`--solo`,
`--connect`) gösterilmez.

## iOS açılış ekranı

Logo üç aşamada da aynı boyutta durmalıdır: iOS açılış ekranı (storyboard),
motorun boot splash'i ve `StudioIntro`. `export_presets.cfg` içindeki
`storyboard/image_scale_mode=2` (Scale to Fit) bunu sağlar. Varsayılan
"Same as Logo" ayarında Godot 4.7 storyboard'a `center` yazar (eski
`boot_splash/fullsize` ayarına bakar); logo telefonda önce küçük görünür,
motor devralınca büyür.

## Görmek için

```
xvfb-run godot --path game --resolution 1560x720 -s tools/capture.gd -- \
    --intro --shots=0.1,0.6,1.2,2.7 --shot-dir=/tmp/shots
```

`tools/capture.gd` açılışı olağan çekimlerde atlar; `--intro` ile gösterir.
