# Ses ve müzik

Oyundaki bütün ses efektleri ve müzikler **ElevenLabs** ile üretildi (Sound Effects
`eleven_text_to_sound_v2`, Music `music_v1`, 2026-12-03). Hiçbiri başka bir oyunun
sesinden alınmadı.

## Nerede ne var

| Ne | Dosyalar | Kod |
| --- | --- | --- |
| Ses efektleri | `game/assets/audio/sfx/*.wav` | `core/sfx_catalog.gd` (ad, düzey, perde oynaması), `audio/sfx.gd` (autoload `Sfx`) |
| Müzik | `game/assets/audio/music/*.ogg` | `core/music_catalog.gd` (parçalar, hangi ekranda hangisi), `audio/music.gd` (autoload `Music`) |
| Ayarlar | `user://profile.cfg` | `LocalProfile.sound`, `LocalProfile.music`; lobide ve oyun içi menüde "Ses" ve "Müzik" düğmeleri |

Müzik kuralı (`MusicCatalog.track_for`): lobide **lobby**, avda **hunt**, boss dalgasında
(uyarıdan itibaren) **boss**, av bitince ve sonuç ekranında **results**. Parçalar arasında
1,2 saniyelik yumuşak geçiş vardır.

## İşleme adımları

ElevenLabs MP3 (44,1 kHz) verir. Oyuna girmeden önce `ffmpeg` ile:

- **Efektler:** baştaki sessizlik kesilir, tepe düzeyi -1 dBFS'e çekilir, 5 ms açılış ve
  30 ms kapanış sönümü eklenir, tek kanal 44,1 kHz 16 bit WAV yazılır. Efektlerin birbirine
  göre dengesi `SfxCatalog`'daki dB değerleriyle ayarlanır.
- **Müzik:** `loudnorm` ile -16 LUFS'e eşitlenir, stereo OGG Vorbis (q4) yazılır; `.import`
  dosyasında `loop=true` açıktır.

Bir sesi değiştirmek için aynı adla yeni dosya koymak yeter; kod adlara bağlıdır.

## İstemler (prompt)

| Ad | Süre | İstem |
| --- | --- | --- |
| ui_tap | 0,5 s | Soft, cute mobile game UI button tap: short rounded wooden 'pop' click, bright and friendly, no reverb |
| ui_confirm | 0,8 s | Cute fantasy mobile game UI confirm sound: bright cheerful two-note chime with a soft sparkle |
| ui_open | 0,6 s | Menu panel opening: soft paper and wood whoosh rising upward with a tiny magical shimmer |
| ui_close | 0,5 s | Menu panel closing: soft descending paper whoosh with a gentle wooden thud at the end |
| ui_toggle | 0,5 s | Settings toggle switch flip: crisp small plastic click with tiny bubbly blip |
| swing | 0,5 s | Quick light sword swing whoosh, single short swish, cartoon fantasy, no impact |
| skill | 1,2 s | Hero special spin attack: magical whirlwind sword spin with rising sparkle and wind burst |
| dodge | 0,5 s | Quick dodge roll: fast cloth and feather whoosh with light footstep scuff |
| hit | 0,5 s | Sword hitting a leafy wooden plant creature: short punchy thwack with leaf rustle |
| hit_strong | 0,8 s | Heavy critical hit on a wooden monster: crunchy impact, bark crack, magical sparkle tail |
| enemy_die | 0,9 s | Small thorny plant monster defeated: cute squeaky pop then puff of leaves and twigs |
| hurt | 0,5 s | Cartoon hero taking damage: muffled body thump, cloth hit, small crow-like caw grunt |
| down | 1,2 s | Cartoon hero knocked down: descending sad wobbly tone, soft thud on grass and feathers |
| revive | 1,5 s | Teammate revived: warm rising magical healing chime with sparkles and gentle wind |
| wave_start | 1,5 s | New enemy wave: short heroic war horn blast with a drum hit |
| boss_warning | 2,5 s | Boss incoming: deep ominous drum hits, low brass stinger, creaking giant tree branches |
| victory | 3 s | Short triumphant cheerful orchestral brass and bells fanfare |
| defeat | 2,5 s | Short sad descending cartoon tuba and xylophone, gentle not scary |
| coin | 0,6 s | Gold coin collected: bright clinking coin pickup with sparkle |
| bow_shot | 0,6 s | Crisp wooden bow string release and arrow launch with a light icy whoosh |
| staff_cast | 0,7 s | Magic staff casting a small fire bolt: fiery whoosh ending in a small flame burst |
| frost_fan | 1 s | Several arrows released at once in a fan volley with a frosty crystalline shimmer |
| meteor | 1 s | Small meteor: deep descending whistle into a heavy fiery explosion impact |
| burn_tick | 0,5 s | Very short soft crackle of small flames burning, quiet, subtle |
| freeze_hit | 0,5 s | Short sharp ice crack and frost crystallizing on impact |

Müzik (hepsi `force_instrumental`, `generation_mode: loop`):

| Parça | Süre | İstem özeti |
| --- | --- | --- |
| lobby | 60 s | Sıcak, davetkâr ana menü teması; 100 BPM, pizzicato yaylılar, ukulele, flüt, klarnet, glockenspiel |
| hunt | 90 s | Büyülü ormanda enerjik macera; 128 BPM, orkestra vurmalıları, staccato yaylılar, oyuncu bakır, hafif Kelt havası |
| boss | 75 s | Dev dikenli ağaç kral (Bramble King) savaşı; 140 BPM, taiko/timpani, acil yaylı ostinato, bakır, sözsüz koro |
| results | 30 s | Av sonrası huzurlu ödül anı; 90 BPM, arp, müzik kutusu, yumuşak yaylılar, flüt |

## Lisans notu

ElevenLabs ücretli planlarda üretilen içerik için ticari kullanım hakkı verir ve
abonelik bitse de o dönemde üretilenler için hak sürer. Dikkat edilecekler:

- Bu sesler hesabın **pay-as-you-go** katmanıyla üretildi. Yardım sayfaları "paid plan"
  için ticari hak tanıyor; yalnız kullandıkça öde katmanının buna açıkça dahil olduğu
  yazmıyor. Yayın öncesi ElevenLabs destekten yazılı teyit alınmalı.
- Eleven Music şartlarına göre Enterprise dışındaki planlar "Studio Game" (gelir
  > 500.000 $) kullanımını kapsamaz; "Indie Game" eşiğinin altındaki oyunlar kapsanır.
  Oyun bu eşiği geçerse 60 gün içinde uygun plana geçilmesi gerekir.
- Ücretli planlarda atıf (credit) zorunlu değil.

Kaynaklar: [Can I publish the content I generate?](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform),
[Eleven Music terms](https://elevenlabs.io/music-terms),
[Billing](https://elevenlabs.io/docs/overview/administration/billing). Hukuki tavsiye değildir.
