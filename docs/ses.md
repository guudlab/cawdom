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
(uyarıdan itibaren) **boss**, av bitince ve sonuç ekranında **results**. Bölüm 2-6'nın
her haritasının kendi av ve boss parçası vardır (`hunt_<harita>`, `boss_<harita>`;
`MusicCatalog.for_map`); ormanda (bölüm 1) eski **hunt** ve **boss** çalar. Parçalar arasında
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
| chest_land | 0,8 s | Heavy wooden treasure chest dropping onto a stone floor, solid deep thump with a short metallic clank of iron bands, mobile game UI, no reverb tail |
| chest_shake | 0,6 s | Wooden treasure chest rattling and shaking violently, coins and gems jingling inside, short burst, mobile game |
| chest_burst | 1,5 s | Magical treasure chest bursting open, bright sparkling whoosh with a punchy impact and shimmering magic chime, rewarding, mobile game UI |
| card_flip | 0,5 s | Quick crisp playing card flip swish with a light magical sparkle, mobile game UI |
| reward_shine | 1,6 s | Rare legendary item reveal, shimmering ascending magical chime with a warm choir sparkle, triumphant, short, mobile game |
| burn_tick | 0,5 s | Very short soft crackle of small flames burning, quiet, subtle |
| freeze_hit | 0,5 s | Short sharp ice crack and frost crystallizing on impact |

Müzik (hepsi `force_instrumental`, `generation_mode: loop`):

| Parça | Süre | İstem özeti |
| --- | --- | --- |
| lobby | 60 s | Sıcak, davetkâr ana menü teması; 100 BPM, pizzicato yaylılar, ukulele, flüt, klarnet, glockenspiel |
| hunt | 90 s | Büyülü ormanda enerjik macera; 128 BPM, orkestra vurmalıları, staccato yaylılar, oyuncu bakır, hafif Kelt havası |
| boss | 75 s | Dev dikenli ağaç kral (Bramble King) savaşı; 140 BPM, taiko/timpani, acil yaylı ostinato, bakır, sözsüz koro |
| results | 30 s | Av sonrası huzurlu ödül anı; 90 BPM, arp, müzik kutusu, yumuşak yaylılar, flüt |

## Bölüm müzikleri ve düşman sesleri (2026-12-05)

ElevenLabs'e Composio üzerinden istek atıldı (`ELEVENLABS_COMPOSE_MUSIC`, `music_v1`,
`force_instrumental`, loop; `ELEVENLABS_GENERATE_SOUND_EFFECTS`). Toplam yaklaşık 2,5 $
(müzik 0,15 $/dk, efekt 0,12 $/dk). İşleme adımları yukarıdakiyle aynı.

| Parça | Süre | İstem özeti |
| --- | --- | --- |
| hunt_marsh / boss_marsh | 90 / 75 s | Sisli bataklık: alçak klarnet ve bas yaylılar, kabarcıklı vurmalılar; boss'ta ağır davul ve koro |
| hunt_frost / boss_frost | 90 / 75 s | Donmuş geçit: celesta, buzlu çanlar, soğuk yaylılar; boss'ta timpani ve bakır |
| hunt_canyon / boss_canyon | 90 / 75 s | Kor kanyonu: tribal davullar, kızgın bakır, alçak yaylı ostinato |
| hunt_desert / boss_desert | 90 / 75 s | Kum harabeleri: ud, darbuka, ney; boss'ta hızlı darbuka ve orkestra |
| hunt_grove / boss_grove | 90 / 75 s | Çürük koru: tekinsiz müzik kutusu, koyu tahta üflemeliler; boss'ta gıcırdayan tahta vurmalılar ve koro |

Düşman sesleri: her tür için `enemy_<tür>_attack`, `_hit`, `_die` (18 tür, 54 dosya).
İstem kalıbı (`<kim>`, `<malzeme>` türe göre değişir; örn. kaktüs "walking desert cactus
creature" / "prickly woody"):

- attack (0,8 s; boss 1,4 s): `<kim> attacking: short aggressive growl (boss: roar) and <malzeme> attack whoosh`
- hit (0,5 s): `<kim> getting hit: short <malzeme> impact thwack with a tiny pained squeak`
- die (1 s; boss 2,2 s): `<kim> defeated: cute squeaky pop and poof (boss: long dramatic collapse with fading cry and rumble), <malzeme> debris`
- Hepsinin sonu: `cute cartoon fantasy mobile game, punchy, clean, no music, no reverb tail`

Kod: `SfxCatalog.enemy_sound(tür, olay)` türün kendi sesini, yoksa ortak sesi (hit,
enemy_die) verir. Saldırı sesi düşman hazırlanmaya (windup) başladığında çalar
(`CombatWatch.enemy_attacked`).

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

## Bölüm 7-10 sesleri (2026-12-05)

Aynı kalıpla 12 yeni tür için `enemy_<tür>_attack/_hit/_die` (36 dosya) ve
güçlendirme sesleri `powerup_pickup` (orb alınınca), `powerup_end` (son güçlendirme
bitince). Müzik: `hunt_crater`, `boss_crater`, `hunt_glacier` (göktaşı/kozmik
orkestra; buzlu tırmanış). Bu sırada ElevenLabs aylık kotası (10.000 kredi) doldu;
`boss_glacier`, `hunt_farm`, `boss_farm`, `hunt_throne`, `boss_throne` henüz yok ve
`MusicCatalog.BORROW` ile frost, grove ve canyon parçalarını çalar. Kota yenilenince
üretilip BORROW'dan silinmeli.

## Av başlangıcı geri sayımı (2026-12-09)

`countdown_tick` (3-2-1'in her rakamı, ahşap marimba "tok") ve `countdown_go` ("BAŞLA!",
yükselen majör arpej ve parıltı) ElevenLabs ile değil, kendi sentezimizle yapıldı; lisans
sorunu yoktur. Yeniden üretmek için: `python3 tools/audio/countdown_sfx.py game/assets/audio/sfx`.
İlk dalganın `wave_start` sesi çalmaz, onun yerine "BAŞLA!" sesi duyulur.

## Düşman sesi çeşitleri (2026-12-13)

Her düşmanın saldırı, vuruş ve ölüm sesi artık tek dosya değil; `enemy_<tür>_<olay>_2.wav`,
`_3.wav` çeşitleri var. `SfxCatalog.VARIANTS` hangi sesin kaç çeşidi olduğunu tutar; `Sfx`
her çalışta bir çeşidi rastgele seçer (bir önceki çeşit art arda gelmez,
`SfxCatalog.pick_variant`) ve üstüne katalogdaki perde oynamasını uygular.

Çeşitler ElevenLabs ile, asıl sesin istem kalıbı farklı bir ses tonuyla üretildi
(`prompt_influence` 0,5, süreler asıl sesle aynı):

- attack: "quick high-pitched snarl and `<malzeme>` lunge whoosh" / "low guttural grunt and `<malzeme>` swipe"
  (boss: "furious bellowing roar with ... heavy slam" / "deep menacing growl rising into a short battle shout")
- hit: "short `<malzeme>` smack with a surprised yelp" / "dull `<malzeme>` thud with a tiny grunt"
  (boss: "heavy ... impact with an angry grunt" / "crunchy ... hit with a pained low groan")
- die: "little falling whine then soft `<malzeme>` poof" / "comic dizzy squeal and `<malzeme>` burst crumble"
  (boss: "huge agonized roar fading into a heavy ... crash and rumble" / "long falling wail, ... cracking apart, deep thud")

İşleme: `tools/audio/process_sfx.sh girdi.mp3 çıktı.wav` (yukarıdaki adımların aynısı).

İlk turda 15 tür tamamlandı (chaser, spitter, bat, slime, skeleton, ghost, imp, flame_skull,
cactus, crab, mushroom, bee, alien, squidle; blue_demon yalnız saldırı). ElevenLabs aylık
kotası bu sırada doldu; kalan türler (blue_demon vuruş/ölüm, pigeon, bunny, monkroose,
ninja, hywirl ve 10 boss) kota yenilenince aynı kalıpla üretilip `VARIANTS`'a eklenecek.
Yeni dosyayı koyup `VARIANTS`'taki sayıyı artırmak yeter.
