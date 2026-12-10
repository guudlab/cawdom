class_name Balance
extends RefCounted
## Denge sabitleri (Faz 0 prototipi).
##
## PLACEHOLDER: Faz 2'de bu değerler `data/` altındaki Resource dosyalarına
## taşınacak. Şimdilik tek yerde durmaları, istemci ve sunucunun aynı sayıları
## kullanmasını garanti eder.

## Sunucunun saniyedeki simülasyon adımı. project.godot içindeki
## netfox/time/tickrate ile aynı olmalıdır (testte doğrulanır).
const TICKRATE: int = 30

## Oyuncu yürüme hızı (metre/saniye).
const PLAYER_SPEED: float = 6.0

## Kare arenanın merkezden kenara uzaklığı (metre).
const ARENA_HALF_EXTENT: float = 14.0

## Yakın saldırı menzili (metre) ve yarım açısı (derece).
const MELEE_RANGE: float = 2.2
const MELEE_HALF_ANGLE_DEG: float = 60.0

## Yakın saldırının taban hasarı ve iki saldırı arası bekleme (tick).
## Kılıcın sayılarıdır; silahlar aşağıda (bkz. WeaponStats).
const MELEE_BASE_DAMAGE: int = 20
const ATTACK_COOLDOWN_TICKS: int = 12

## Eğitim kuklası.
const DUMMY_MAX_HEALTH: int = 500
const DUMMY_RADIUS: float = 0.6
const DUMMY_RESPAWN_TICKS: int = 90

# --- Faz 2: oyuncu canı ve kaçınma ---

const PLAYER_MAX_HEALTH: int = 100
const PLAYER_RADIUS: float = 0.4
## Kaldırma (revive): hayattaki bir takım arkadaşı yere düşen oyuncunun bu kadar
## yakınında (metre) bu kadar tick durursa oyuncu aşağıdaki canla kalkar.
## Yardım eden uzaklaşırsa ilerleme geri akar. Kendiliğinden kalkma yoktur;
## herkes yere düşerse av kaybedilir.
const PLAYER_REVIVE_RANGE: float = 1.8
const PLAYER_REVIVE_TICKS: int = 60
const PLAYER_REVIVE_DECAY: int = 2
const PLAYER_REVIVE_HEALTH: int = 50

## Kaçınma (dodge): kısa, hızlı bir atılma. İlk tick'lerinde hasar alınmaz.
const DODGE_SPEED: float = 14.0
const DODGE_TICKS: int = 8
const DODGE_IFRAME_TICKS: int = 7
const DODGE_COOLDOWN_TICKS: int = 30

# --- Faz 2: kovalayan düşman (ilk arketip) ---

const CHASER_MAX_HEALTH: int = 80
const CHASER_RADIUS: float = 0.5
const CHASER_SPEED: float = 3.6
## Bu mesafeye girince saldırıya hazırlanır (windup).
const CHASER_ATTACK_RANGE: float = 1.7
## Vuruşun menzili ve yarım açısı; hazırlık başladığındaki yöne göre sabittir.
const CHASER_STRIKE_RANGE: float = 2.1
const CHASER_STRIKE_HALF_ANGLE_DEG: float = 50.0
const CHASER_WINDUP_TICKS: int = 18
const CHASER_RECOVER_TICKS: int = 24
const CHASER_DAMAGE: int = 15

## Düşman vuruşu, vurulduğu tick'ten bu kadar sonra sonuçlandırılır. Böylece
## gecikmeli gelen kaçınma girdisi (ping) sunucuya ulaşmış olur ve zamanında
## kaçınan oyuncu haksız yere hasar almaz.
const STRIKE_GRACE_TICKS: int = 5

# --- Faz 2: av döngüsü ---

## Dalgalar bölüm verisindedir: res://data/chapters.json (bkz. HuntChapters).
## Oyuncu sayısına göre zorluk: ilk oyuncudan sonraki her oyuncu, dalgadaki
## sıradan düşman sayısını ve boss'un canını bu oranda artırır.
const HUNT_ENEMIES_PER_EXTRA_PLAYER: float = 0.5
const HUNT_BOSS_HEALTH_PER_EXTRA_PLAYER: float = 0.6
const HUNT_WAVE_DELAY_TICKS: int = 60
## Yeni av başlarken ekranda 3-2-1 geri sayımı (3 sn). Bu sürede oyuncular
## yerinde bekler, ilk dalga sayım bitince ("Başla!") doğar. Sunucu sayar;
## herkes aynı tick'te başlar (bkz. HuntDirector.start_tick).
const HUNT_COUNTDOWN_TICKS: int = 3 * TICKRATE
## Bir dalga temizlenince ayaktaki oyunculara verilen can. Yerdeki oyuncular da
## PLAYER_REVIVE_HEALTH ile kalkar.
const HUNT_WAVE_CLEAR_HEAL: int = 30
## Av bitince (zafer ya da yenilgi) sonuç ekranı en fazla bu kadar bekler; herkes
## "Tekrar oyna" derse daha önce başlar. Faz 3: önceden sabit 8 sn idi.
const HUNT_RESTART_DELAY_TICKS: int = 1350
## Oda sahibi tek başına oynarken yanına katılan yapay zekâ takım arkadaşı sayısı.
const SOLO_COMPANIONS: int = 1
## Sonuç ekranı en az bu kadar görünür (herkes hemen hazır dese bile).
const HUNT_RESULTS_MIN_TICKS: int = 45
## Saldırıdan sonra karakter bu kadar tick hedefine dönük kalır (yürürken de).
const ATTACK_FACE_HOLD_TICKS: int = 8

# --- Faz 2: tüküren düşman (menzilli arketip) ---

const SPITTER_MAX_HEALTH: int = 50
const SPITTER_RADIUS: float = 0.45
const SPITTER_SPEED: float = 2.8
## Bu mesafeye girince durur ve hedefin bulunduğu noktaya nişan alır.
const SPITTER_ATTACK_RANGE: float = 7.5
## Yere düşen atışın yarıçapı. Nişan noktası hazırlık başında sabitlenir.
const SPITTER_BLAST_RADIUS: float = 1.5
const SPITTER_WINDUP_TICKS: int = 27
const SPITTER_RECOVER_TICKS: int = 45
const SPITTER_DAMAGE: int = 20

# --- Faz 2: yetenek (dönen darbe) ---

## Karakterin çevresindeki tüm düşmanlara vuran alan saldırısı.
## PLACEHOLDER: Tek ve sabit yetenek. Sınıfa ve ekipmana bağlı yetenekler gelecek.
const SKILL_RADIUS: float = 3.2
const SKILL_DAMAGE: int = 35
const SKILL_COOLDOWN_TICKS: int = 150

# Av ödülleri (altın, XP, malzeme) Faz 4A'dan beri res://data/loot.json ve
# res://data/progression.json dosyalarında (bkz. LootRules, ProgressionRules).

# --- Faz 2: ilk boss (Diken Kral) ---

## Boss iki saldırıyı sırayla kullanır: önündeki geniş yaya vuran darbe (slam)
## ve uzaktaki oyuncunun bulunduğu noktada patlayan diken alanı (burst).
const BOSS_MAX_HEALTH: int = 450
const BOSS_RADIUS: float = 1.2
const BOSS_SPEED: float = 2.4
const BOSS_SLAM_ATTACK_RANGE: float = 2.9
const BOSS_SLAM_RANGE: float = 3.8
const BOSS_SLAM_HALF_ANGLE_DEG: float = 65.0
const BOSS_SLAM_WINDUP_TICKS: int = 30
const BOSS_SLAM_RECOVER_TICKS: int = 36
const BOSS_SLAM_DAMAGE: int = 30
const BOSS_BURST_ATTACK_RANGE: float = 10.0
const BOSS_BURST_RADIUS: float = 2.6
const BOSS_BURST_WINDUP_TICKS: int = 36
const BOSS_BURST_RECOVER_TICKS: int = 30
const BOSS_BURST_DAMAGE: int = 25

# --- Faz 2: silahlar (kahramana bağlı) ve elementler ---

## Şövalye: kılıç. Fiziksel, yakın, en yüksek tek hedef hasarı.
const SWORD_DAMAGE: int = MELEE_BASE_DAMAGE
const SWORD_COOLDOWN_TICKS: int = ATTACK_COOLDOWN_TICKS
## Okçu: buz yayı. Düz çizgide ilk düşmana isabet eder ve onu üşütür.
const BOW_DAMAGE: int = 13
const BOW_COOLDOWN_TICKS: int = 14
const BOW_RANGE: float = 9.0
const BOW_WIDTH: float = 0.35
## Büyücü: ateş asası. Nişan noktasında küçük bir alan patlatır ve yakar.
const STAFF_DAMAGE: int = 12
const STAFF_COOLDOWN_TICKS: int = 22
const STAFF_RANGE: float = 7.5
const STAFF_BLAST_RADIUS: float = 1.6
const STAFF_FALLBACK_DISTANCE: float = 4.5
## Menzilli silahlarda otomatik nişan konisinin yarım açısı (derece).
const RANGED_AIM_HALF_ANGLE_DEG: float = 35.0

## Yanma: her BURN_INTERVAL_TICKS'te bir BURN_DAMAGE, toplam BURN_TICKS boyunca.
## Yeniden yakılırsa süre yenilenir, üst üste binmez.
const BURN_DAMAGE: int = 4
const BURN_INTERVAL_TICKS: int = 15
const BURN_TICKS: int = 90
## Üşüme: yürüme hızı bu oranla çarpılır, CHILL_TICKS boyunca. Boss daha az yavaşlar.
const CHILL_SPEED_FACTOR: float = 0.55
const CHILL_TICKS: int = 60
## Elit düşman (Faz 5): daha büyük, daha dayanıklı, daha sert vuran altın
## parıltılı sıradan düşman. Dalga tanımının 4. sayısı dalgadaki elit sayısıdır.
## PLACEHOLDER: ilk tahmin, telefonda denenecek.
const ELITE_HEALTH: float = 2.5
const ELITE_RADIUS: float = 1.25
const ELITE_SPEED: float = 1.1
const ELITE_DAMAGE: float = 1.4

## Boss öfkesi (ikinci aşama): canı bu oranın altına inince saldırıları hızlanır.
## PLACEHOLDER: ilk tahmin, telefonda denenecek.
const BOSS_ENRAGE_BELOW: float = 0.5
const BOSS_ENRAGE_SPEED: float = 1.25
const BOSS_ENRAGE_WINDUP: float = 0.75
const BOSS_ENRAGE_RECOVER: float = 0.6
const BOSS_ENRAGE_DAMAGE: float = 1.2
const BOSS_CHILL_SPEED_FACTOR: float = 0.8

# --- Faz 2: kahramanlara özel güçler (bkz. SkillStats) ---

## Okçu: Buz yelpazesi. Her ok çizgideki ilk düşmana vurur; aynı düşmana
## birden çok ok değebilir.
const FAN_ARROWS: int = 5
const FAN_SPREAD_HALF_ANGLE_DEG: float = 28.0
const FAN_ARROW_DAMAGE: int = 18
## Büyücü: Meteor. Uzaktaki hedefe büyük ateş patlaması.
const METEOR_DAMAGE: int = 40
const METEOR_RADIUS: float = 3.0
const METEOR_RANGE: float = 9.0
const METEOR_FALLBACK_DISTANCE: float = 5.0

# Barbar (Toygar): iki elli balta ve Öfke Sıçrayışı. Kılıçtan %60 ağır,
# %50 yavaş vurur; yayı daha geniştir.
const AXE_DAMAGE: int = 32
const AXE_COOLDOWN_TICKS: int = 18
const AXE_RANGE: float = 2.5
const AXE_HALF_ANGLE_DEG: float = 75.0
const LEAP_DAMAGE: int = 45
const LEAP_RADIUS: float = 2.6
const LEAP_RANGE: float = 5.0
const LEAP_FALLBACK_DISTANCE: float = 4.0
## Sıçrayış havada geçen süre; hasar inişte verilir.
const LEAP_TICKS: int = 12

# Gölge (Saksağan): ikiz bıçaklar ve Gölge Atılışı. Kısa menzil, çok hızlı,
# hafif vuruş. Atılış boyunca hasar almaz.
const KNIFE_DAMAGE: int = 10
const KNIFE_COOLDOWN_TICKS: int = 7
const KNIFE_RANGE: float = 1.9
const KNIFE_HALF_ANGLE_DEG: float = 55.0
const DASH_DAMAGE: int = 32
const DASH_RANGE: float = 6.0
const DASH_HALF_WIDTH: float = 0.9
const DASH_TICKS: int = 7
const DASH_COOLDOWN_TICKS: int = 120


# --- Bölüm 2: Sisli Bataklık (PLACEHOLDER: ilk tahmin, telefonda denenecek) ---

## Yarasa: hızlı, canı az. Uzaktan hedefe kilitlenir, yerdeki şeridi boyunca dalar.
const BAT_MAX_HEALTH: int = 45
const BAT_RADIUS: float = 0.45
const BAT_SPEED: float = 4.2
## Bu uzaklığa gelince dalışa hazırlanır.
const BAT_ATTACK_RANGE: float = 5.0
## Dalış şeridinin boyu (yarasa sonunda şeridin ucuna varır) ve yarı genişliği.
const BAT_DIVE_LENGTH: float = 6.0
const BAT_DIVE_HALF_WIDTH: float = 0.65
const BAT_WINDUP_TICKS: int = 24
const BAT_RECOVER_TICKS: int = 40
const BAT_DAMAGE: int = 14

## Zehir balçığı: yavaş yürür, yanına gelince şişer ve patlar (kendisi de ölür).
const SLIME_MAX_HEALTH: int = 60
const SLIME_RADIUS: float = 0.5
const SLIME_SPEED: float = 2.6
const SLIME_ATTACK_RANGE: float = 1.6
const SLIME_BLAST_RADIUS: float = 2.4
const SLIME_WINDUP_TICKS: int = 36
const SLIME_RECOVER_TICKS: int = 10
const SLIME_DAMAGE: int = 28

## Sis Canavarı (bölüm 2 bossu): dokunaç darbesi, uzaktan zehir yağmuru ve
## balçık çağırma. Can ve hız Diken Kral'dan biraz farklı.
const FOG_BOSS_MAX_HEALTH: int = 480
const FOG_BOSS_RADIUS: float = 1.2
const FOG_BOSS_SPEED: float = 2.2
const FOG_BOSS_SWEEP_ATTACK_RANGE: float = 3.0
const FOG_BOSS_SWEEP_RANGE: float = 4.0
const FOG_BOSS_SWEEP_HALF_ANGLE_DEG: float = 80.0
const FOG_BOSS_SWEEP_WINDUP_TICKS: int = 30
const FOG_BOSS_SWEEP_RECOVER_TICKS: int = 34
const FOG_BOSS_SWEEP_DAMAGE: int = 28
const FOG_BOSS_RAIN_ATTACK_RANGE: float = 11.0
const FOG_BOSS_RAIN_RADIUS: float = 3.0
const FOG_BOSS_RAIN_WINDUP_TICKS: int = 40
const FOG_BOSS_RAIN_RECOVER_TICKS: int = 28
const FOG_BOSS_RAIN_DAMAGE: int = 24
## Çağırma: boss'un çevresinde kısa hazırlık, sonra bu kadar balçık doğar.
const FOG_BOSS_SUMMON_ATTACK_RANGE: float = 14.0
const FOG_BOSS_SUMMON_RADIUS: float = 2.2
const FOG_BOSS_SUMMON_WINDUP_TICKS: int = 30
const FOG_BOSS_SUMMON_RECOVER_TICKS: int = 30
const FOG_BOSS_SUMMON_COUNT: int = 2

# --- Bölüm 3: Donmuş Geçit (PLACEHOLDER: ilk tahmin, telefonda denenecek) ---

## Kemik muhafız: yavaş ama dayanıklı, önündeki dar ve uzun yaya vurur.
const SKELETON_MAX_HEALTH: int = 95
const SKELETON_RADIUS: float = 0.5
const SKELETON_SPEED: float = 2.9
const SKELETON_ATTACK_RANGE: float = 1.9
const SKELETON_STRIKE_RANGE: float = 2.5
const SKELETON_STRIKE_HALF_ANGLE_DEG: float = 38.0
const SKELETON_WINDUP_TICKS: int = 24
const SKELETON_RECOVER_TICKS: int = 26
const SKELETON_DAMAGE: int = 16

## Buz hayaleti: uzakta süzülür, oyuncunun yerine buz küresi atar.
const GHOST_MAX_HEALTH: int = 55
const GHOST_RADIUS: float = 0.45
const GHOST_SPEED: float = 3.0
const GHOST_ATTACK_RANGE: float = 8.5
const GHOST_BLAST_RADIUS: float = 1.7
const GHOST_WINDUP_TICKS: int = 30
const GHOST_RECOVER_TICKS: int = 40
const GHOST_DAMAGE: int = 16

## Buz Devi (bölüm 3 bossu): çevresine yer sarsıntısı, uzağa buz kayası ve
## kemik muhafız çağırma.
const YETI_MAX_HEALTH: int = 500
const YETI_RADIUS: float = 1.3
const YETI_SPEED: float = 2.3
## Yer sarsıntısı: bossun kendi çevresinde büyük daire; içindeki herkes vurulur.
const YETI_QUAKE_ATTACK_RANGE: float = 3.4
const YETI_QUAKE_RADIUS: float = 4.2
const YETI_QUAKE_WINDUP_TICKS: int = 42
const YETI_QUAKE_RECOVER_TICKS: int = 30
const YETI_QUAKE_DAMAGE: int = 26
## Buz kayası: uzaktaki oyuncunun bulunduğu noktada daire.
const YETI_ROCK_ATTACK_RANGE: float = 11.0
const YETI_ROCK_RADIUS: float = 2.6
const YETI_ROCK_WINDUP_TICKS: int = 36
const YETI_ROCK_RECOVER_TICKS: int = 30
const YETI_ROCK_DAMAGE: int = 24
const YETI_SUMMON_ATTACK_RANGE: float = 14.0
const YETI_SUMMON_RADIUS: float = 2.4
const YETI_SUMMON_WINDUP_TICKS: int = 30
const YETI_SUMMON_RECOVER_TICKS: int = 34
const YETI_SUMMON_COUNT: int = 2

# --- Bölüm 4: Kor Kanyonu (PLACEHOLDER: ilk tahmin, telefonda denenecek) ---

## Kor iblisi: yakına gelince önünde kısa bir şerit belirir, hazırlık bitince
## şerit boyunca ileri atılır (yerde koşan dalış). Yana kaçan kurtulur.
const IMP_MAX_HEALTH: int = 70
const IMP_RADIUS: float = 0.48
const IMP_SPEED: float = 3.9
const IMP_ATTACK_RANGE: float = 3.6
const IMP_CHARGE_LENGTH: float = 4.6
const IMP_CHARGE_HALF_WIDTH: float = 0.7
const IMP_WINDUP_TICKS: int = 22
const IMP_RECOVER_TICKS: int = 34
const IMP_DAMAGE: int = 17

## Alev kafatası: uzakta süzülür, oyuncunun bulunduğu noktaya ateş topu atar.
const FLAME_SKULL_MAX_HEALTH: int = 50
const FLAME_SKULL_RADIUS: float = 0.45
const FLAME_SKULL_SPEED: float = 3.2
const FLAME_SKULL_ATTACK_RANGE: float = 9.0
const FLAME_SKULL_BLAST_RADIUS: float = 1.6
const FLAME_SKULL_WINDUP_TICKS: int = 28
const FLAME_SKULL_RECOVER_TICKS: int = 38
const FLAME_SKULL_DAMAGE: int = 17

## Kül Ejderi (bölüm 4 bossu): önüne ateş nefesi (uzun koni), uzaktaki oyuncunun
## yerine lav topu ve kor iblisi çağırma.
const DRAGON_MAX_HEALTH: int = 560
const DRAGON_RADIUS: float = 1.3
const DRAGON_SPEED: float = 2.4
const DRAGON_BREATH_ATTACK_RANGE: float = 4.6
const DRAGON_BREATH_RANGE: float = 6.2
const DRAGON_BREATH_HALF_ANGLE_DEG: float = 32.0
const DRAGON_BREATH_WINDUP_TICKS: int = 36
const DRAGON_BREATH_RECOVER_TICKS: int = 30
const DRAGON_BREATH_DAMAGE: int = 28
const DRAGON_LAVA_ATTACK_RANGE: float = 12.0
const DRAGON_LAVA_RADIUS: float = 2.4
const DRAGON_LAVA_WINDUP_TICKS: int = 34
const DRAGON_LAVA_RECOVER_TICKS: int = 28
const DRAGON_LAVA_DAMAGE: int = 24
const DRAGON_SUMMON_ATTACK_RANGE: float = 15.0
const DRAGON_SUMMON_RADIUS: float = 2.4
const DRAGON_SUMMON_WINDUP_TICKS: int = 30
const DRAGON_SUMMON_RECOVER_TICKS: int = 34
const DRAGON_SUMMON_COUNT: int = 2

# --- Bölüm 5: Kum Harabeleri (PLACEHOLDER: ilk tahmin, telefonda denenecek) ---

## Dikenli kaktüs: yavaş ve dayanıklı. Yanına gelince kendi çevresine diken
## saçar (daire); dairenin dışına çıkan kurtulur.
const CACTUS_MAX_HEALTH: int = 90
const CACTUS_RADIUS: float = 0.5
const CACTUS_SPEED: float = 2.2
const CACTUS_ATTACK_RANGE: float = 1.8
const CACTUS_BURST_RADIUS: float = 2.3
const CACTUS_WINDUP_TICKS: int = 30
const CACTUS_RECOVER_TICKS: int = 30
const CACTUS_DAMAGE: int = 16

## Kum yengeci: hızlı, sert kabuklu. Kısa bir şerit boyunca yana atılır.
const CRAB_MAX_HEALTH: int = 55
const CRAB_RADIUS: float = 0.45
const CRAB_SPEED: float = 3.6
const CRAB_ATTACK_RANGE: float = 2.8
const CRAB_CHARGE_LENGTH: float = 3.4
const CRAB_CHARGE_HALF_WIDTH: float = 0.6
const CRAB_WINDUP_TICKS: int = 18
const CRAB_RECOVER_TICKS: int = 30
const CRAB_DAMAGE: int = 13

## Tek Göz (bölüm 5 bossu): gözünden uzun bir ışın (şerit), çevresine yer
## tepmesi (daire) ve kum yengeci çağırma.
const CYCLOPS_MAX_HEALTH: int = 620
const CYCLOPS_RADIUS: float = 1.3
const CYCLOPS_SPEED: float = 2.3
const CYCLOPS_BEAM_ATTACK_RANGE: float = 8.0
const CYCLOPS_BEAM_LENGTH: float = 11.0
const CYCLOPS_BEAM_HALF_WIDTH: float = 0.9
const CYCLOPS_BEAM_WINDUP_TICKS: int = 40
const CYCLOPS_BEAM_RECOVER_TICKS: int = 30
const CYCLOPS_BEAM_DAMAGE: int = 30
const CYCLOPS_STOMP_ATTACK_RANGE: float = 3.4
const CYCLOPS_STOMP_RADIUS: float = 4.0
const CYCLOPS_STOMP_WINDUP_TICKS: int = 40
const CYCLOPS_STOMP_RECOVER_TICKS: int = 30
const CYCLOPS_STOMP_DAMAGE: int = 26
const CYCLOPS_SUMMON_ATTACK_RANGE: float = 15.0
const CYCLOPS_SUMMON_RADIUS: float = 2.4
const CYCLOPS_SUMMON_WINDUP_TICKS: int = 30
const CYCLOPS_SUMMON_RECOVER_TICKS: int = 34
const CYCLOPS_SUMMON_COUNT: int = 2

## Vaha: içinde duran ayaktaki oyuncu her saniye biraz iyileşir.
const OASIS_HEAL_INTERVAL_TICKS: int = 30
const OASIS_HEAL_AMOUNT: int = 5

# --- Bölüm 6: Çürük Koru (PLACEHOLDER: ilk tahmin, telefonda denenecek) ---

## Çürük mantar: yanına gelince spor püskürtür (kendi çevresinde daire) ve
## yerde birkaç saniye kalan zehir bulutu bırakır. Bulutun içinde kalan her
## yarım saniyede hasar alır.
const MUSHROOM_MAX_HEALTH: int = 60
const MUSHROOM_RADIUS: float = 0.5
const MUSHROOM_SPEED: float = 2.4
const MUSHROOM_ATTACK_RANGE: float = 1.7
const MUSHROOM_BURST_RADIUS: float = 2.0
const MUSHROOM_WINDUP_TICKS: int = 34
const MUSHROOM_RECOVER_TICKS: int = 40
const MUSHROOM_DAMAGE: int = 12
const POISON_CLOUD_TICKS: int = 120
const POISON_CLOUD_INTERVAL_TICKS: int = 15
const POISON_CLOUD_DAMAGE: int = 4
## Aynı anda yerde en çok bu kadar bulut olur (eskisi silinir).
const POISON_CLOUD_MAX: int = 6

## Öfkeli arı: sürü hâlinde gelir. Canı az, çok hızlı; kısa bir iğne atılışı.
const BEE_MAX_HEALTH: int = 22
const BEE_RADIUS: float = 0.35
const BEE_SPEED: float = 4.4
const BEE_ATTACK_RANGE: float = 2.4
const BEE_CHARGE_LENGTH: float = 2.8
const BEE_CHARGE_HALF_WIDTH: float = 0.45
const BEE_WINDUP_TICKS: int = 14
const BEE_RECOVER_TICKS: int = 26
const BEE_DAMAGE: int = 7

## Yaşlı Kök (bölüm 6 bossu): dallarıyla önünde geniş süpürme (yay), uzaktaki
## oyuncunun altından kök dikenleri (daire) ve çürük mantar çağırma.
const OLD_ROOT_MAX_HEALTH: int = 680
const OLD_ROOT_RADIUS: float = 1.4
const OLD_ROOT_SPEED: float = 2.0
const OLD_ROOT_SWEEP_ATTACK_RANGE: float = 3.6
const OLD_ROOT_SWEEP_RANGE: float = 5.0
const OLD_ROOT_SWEEP_HALF_ANGLE_DEG: float = 70.0
const OLD_ROOT_SWEEP_WINDUP_TICKS: int = 36
const OLD_ROOT_SWEEP_RECOVER_TICKS: int = 30
const OLD_ROOT_SWEEP_DAMAGE: int = 26
const OLD_ROOT_SPIKES_ATTACK_RANGE: float = 12.0
const OLD_ROOT_SPIKES_RADIUS: float = 2.4
const OLD_ROOT_SPIKES_WINDUP_TICKS: int = 34
const OLD_ROOT_SPIKES_RECOVER_TICKS: int = 28
const OLD_ROOT_SPIKES_DAMAGE: int = 24
const OLD_ROOT_SUMMON_ATTACK_RANGE: float = 15.0
const OLD_ROOT_SUMMON_RADIUS: float = 2.4
const OLD_ROOT_SUMMON_WINDUP_TICKS: int = 30
const OLD_ROOT_SUMMON_RECOVER_TICKS: int = 34
const OLD_ROOT_SUMMON_COUNT: int = 2


# --- Bölüm 7-10 düşmanları ve bossları (PLACEHOLDER: dengelenecek) ---

## Uzaylı Gözcü (bölüm 7).
const ALIEN_MAX_HEALTH: int = 45
const ALIEN_RADIUS: float = 0.5
const ALIEN_SPEED: float = 2.9
const ALIEN_ATTACK_RANGE: float = 8.0
const ALIEN_BLAST_RADIUS: float = 1.7
const ALIEN_WINDUP_TICKS: int = 28
const ALIEN_RECOVER_TICKS: int = 40
const ALIEN_DAMAGE: int = 13

## Yıldız Mürekkepçisi (bölüm 7).
const SQUIDLE_MAX_HEALTH: int = 35
const SQUIDLE_RADIUS: float = 0.45
const SQUIDLE_SPEED: float = 4.4
const SQUIDLE_ATTACK_RANGE: float = 5.0
const SQUIDLE_DIVE_LENGTH: float = 6.0
const SQUIDLE_DIVE_HALF_WIDTH: float = 0.65
const SQUIDLE_WINDUP_TICKS: int = 22
const SQUIDLE_RECOVER_TICKS: int = 36
const SQUIDLE_DAMAGE: int = 10

## Buz İblisi (bölüm 8).
const BLUE_DEMON_MAX_HEALTH: int = 75
const BLUE_DEMON_RADIUS: float = 0.55
const BLUE_DEMON_SPEED: float = 2.8
const BLUE_DEMON_ATTACK_RANGE: float = 2.0
const BLUE_DEMON_STRIKE_RANGE: float = 2.6
const BLUE_DEMON_STRIKE_HALF_ANGLE_DEG: float = 45.0
const BLUE_DEMON_WINDUP_TICKS: int = 26
const BLUE_DEMON_RECOVER_TICKS: int = 26
const BLUE_DEMON_DAMAGE: int = 15

## Zirve Güvercini (bölüm 8).
const PIGEON_MAX_HEALTH: int = 18
const PIGEON_RADIUS: float = 0.38
const PIGEON_SPEED: float = 4.8
const PIGEON_ATTACK_RANGE: float = 2.6
const PIGEON_CHARGE_LENGTH: float = 3.0
const PIGEON_CHARGE_HALF_WIDTH: float = 0.5
const PIGEON_WINDUP_TICKS: int = 14
const PIGEON_RECOVER_TICKS: int = 24
const PIGEON_DAMAGE: int = 6

## Lanetli Tavşan (bölüm 9).
const BUNNY_MAX_HEALTH: int = 40
const BUNNY_RADIUS: float = 0.45
const BUNNY_SPEED: float = 4.3
const BUNNY_ATTACK_RANGE: float = 1.6
const BUNNY_BURST_RADIUS: float = 2.0
const BUNNY_WINDUP_TICKS: int = 20
const BUNNY_RECOVER_TICKS: int = 28
const BUNNY_DAMAGE: int = 11

## Kudurmuş Gelincik (bölüm 9).
const MONKROOSE_MAX_HEALTH: int = 60
const MONKROOSE_RADIUS: float = 0.5
const MONKROOSE_SPEED: float = 3.6
const MONKROOSE_ATTACK_RANGE: float = 3.6
const MONKROOSE_CHARGE_LENGTH: float = 4.8
const MONKROOSE_CHARGE_HALF_WIDTH: float = 0.7
const MONKROOSE_WINDUP_TICKS: int = 22
const MONKROOSE_RECOVER_TICKS: int = 32
const MONKROOSE_DAMAGE: int = 13

## Gölge Ninja (bölüm 10).
const NINJA_MAX_HEALTH: int = 60
const NINJA_RADIUS: float = 0.48
const NINJA_SPEED: float = 4.6
const NINJA_ATTACK_RANGE: float = 4.5
const NINJA_CHARGE_LENGTH: float = 6.0
const NINJA_CHARGE_HALF_WIDTH: float = 0.6
const NINJA_WINDUP_TICKS: int = 18
const NINJA_RECOVER_TICKS: int = 30
const NINJA_DAMAGE: int = 14

## Fırtına Ruhu (bölüm 10).
const HYWIRL_MAX_HEALTH: int = 45
const HYWIRL_RADIUS: float = 0.45
const HYWIRL_SPEED: float = 3.2
const HYWIRL_ATTACK_RANGE: float = 9.0
const HYWIRL_BLAST_RADIUS: float = 2.0
const HYWIRL_WINDUP_TICKS: int = 30
const HYWIRL_RECOVER_TICKS: int = 38
const HYWIRL_DAMAGE: int = 13

## Yıldız Kralı (boss).
const STAR_KING_MAX_HEALTH: int = 620
const STAR_KING_RADIUS: float = 1.3
const STAR_KING_SPEED: float = 2.2
const STAR_KING_RAIN_ATTACK_RANGE: float = 12.0
const STAR_KING_RAIN_RADIUS: float = 2.6
const STAR_KING_RAIN_WINDUP_TICKS: int = 34
const STAR_KING_RAIN_RECOVER_TICKS: int = 26
const STAR_KING_RAIN_DAMAGE: int = 24
const STAR_KING_BURST_ATTACK_RANGE: float = 3.6
const STAR_KING_BURST_RADIUS: float = 4.2
const STAR_KING_BURST_WINDUP_TICKS: int = 38
const STAR_KING_BURST_RECOVER_TICKS: int = 28
const STAR_KING_BURST_DAMAGE: int = 24
const STAR_KING_SUMMON_ATTACK_RANGE: float = 15.0
const STAR_KING_SUMMON_RADIUS: float = 2.4
const STAR_KING_SUMMON_WINDUP_TICKS: int = 30
const STAR_KING_SUMMON_RECOVER_TICKS: int = 34
const STAR_KING_SUMMON_COUNT: int = 2
const STAR_KING_SUMMON_KIND: String = "alien"

## Zirve Hükümdarı (boss).
const GLACIER_WING_MAX_HEALTH: int = 640
const GLACIER_WING_RADIUS: float = 1.35
const GLACIER_WING_SPEED: float = 2.3
const GLACIER_WING_BEAM_ATTACK_RANGE: float = 8.0
const GLACIER_WING_BEAM_LENGTH: float = 11.0
const GLACIER_WING_BEAM_HALF_WIDTH: float = 1.0
const GLACIER_WING_BEAM_WINDUP_TICKS: int = 38
const GLACIER_WING_BEAM_RECOVER_TICKS: int = 28
const GLACIER_WING_BEAM_DAMAGE: int = 26
const GLACIER_WING_SWEEP_ATTACK_RANGE: float = 3.8
const GLACIER_WING_SWEEP_RANGE: float = 4.6
const GLACIER_WING_SWEEP_HALF_ANGLE_DEG: float = 70.0
const GLACIER_WING_SWEEP_WINDUP_TICKS: int = 34
const GLACIER_WING_SWEEP_RECOVER_TICKS: int = 26
const GLACIER_WING_SWEEP_DAMAGE: int = 24
const GLACIER_WING_SUMMON_ATTACK_RANGE: float = 15.0
const GLACIER_WING_SUMMON_RADIUS: float = 2.4
const GLACIER_WING_SUMMON_WINDUP_TICKS: int = 30
const GLACIER_WING_SUMMON_RECOVER_TICKS: int = 34
const GLACIER_WING_SUMMON_COUNT: int = 3
const GLACIER_WING_SUMMON_KIND: String = "pigeon"

## Çiftlik Ağası (boss).
const FARM_LORD_MAX_HEALTH: int = 600
const FARM_LORD_RADIUS: float = 1.35
const FARM_LORD_SPEED: float = 2.2
const FARM_LORD_SWEEP_ATTACK_RANGE: float = 3.6
const FARM_LORD_SWEEP_RANGE: float = 4.4
const FARM_LORD_SWEEP_HALF_ANGLE_DEG: float = 65.0
const FARM_LORD_SWEEP_WINDUP_TICKS: int = 32
const FARM_LORD_SWEEP_RECOVER_TICKS: int = 26
const FARM_LORD_SWEEP_DAMAGE: int = 26
const FARM_LORD_STOMP_ATTACK_RANGE: float = 3.4
const FARM_LORD_STOMP_RADIUS: float = 4.2
const FARM_LORD_STOMP_WINDUP_TICKS: int = 40
const FARM_LORD_STOMP_RECOVER_TICKS: int = 30
const FARM_LORD_STOMP_DAMAGE: int = 24
const FARM_LORD_SUMMON_ATTACK_RANGE: float = 15.0
const FARM_LORD_SUMMON_RADIUS: float = 2.4
const FARM_LORD_SUMMON_WINDUP_TICKS: int = 30
const FARM_LORD_SUMMON_RECOVER_TICKS: int = 34
const FARM_LORD_SUMMON_COUNT: int = 2
const FARM_LORD_SUMMON_KIND: String = "bunny"

## Altın Ejder (boss).
const GOLD_DRAGON_MAX_HEALTH: int = 600
const GOLD_DRAGON_RADIUS: float = 1.4
const GOLD_DRAGON_SPEED: float = 2.4
const GOLD_DRAGON_BREATH_ATTACK_RANGE: float = 4.8
const GOLD_DRAGON_BREATH_RANGE: float = 6.4
const GOLD_DRAGON_BREATH_HALF_ANGLE_DEG: float = 34.0
const GOLD_DRAGON_BREATH_WINDUP_TICKS: int = 34
const GOLD_DRAGON_BREATH_RECOVER_TICKS: int = 28
const GOLD_DRAGON_BREATH_DAMAGE: int = 28
const GOLD_DRAGON_RAIN_ATTACK_RANGE: float = 12.0
const GOLD_DRAGON_RAIN_RADIUS: float = 2.6
const GOLD_DRAGON_RAIN_WINDUP_TICKS: int = 32
const GOLD_DRAGON_RAIN_RECOVER_TICKS: int = 26
const GOLD_DRAGON_RAIN_DAMAGE: int = 26
const GOLD_DRAGON_SUMMON_ATTACK_RANGE: float = 15.0
const GOLD_DRAGON_SUMMON_RADIUS: float = 2.4
const GOLD_DRAGON_SUMMON_WINDUP_TICKS: int = 30
const GOLD_DRAGON_SUMMON_RECOVER_TICKS: int = 34
const GOLD_DRAGON_SUMMON_COUNT: int = 1
const GOLD_DRAGON_SUMMON_KIND: String = "ninja"
