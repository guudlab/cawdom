class_name EnemyStats
extends RefCounted
## Bir düşman arketipinin sayıları. EnemyBrain ve CombatServer bu değerleri
## kullanır; böylece yeni arketip eklemek yeni karar kodu gerektirmez.
##
## PLACEHOLDER: Değerler Balance sabitlerinden gelir; veri dosyalarına taşınacak.

enum Shape {
	ARC,     ## Düşmanın önünde yay (yakın dövüş). Yön hazırlık başında kilitlenir.
	CIRCLE,  ## Nişan alınan noktada daire (menzilli). Nokta hazırlık başında kilitlenir.
	LINE,    ## Düşmanın önünde şerit (dalış). Yön hazırlık başında kilitlenir.
	SUMMON,  ## Hasar yok: düşmanın çevresinde yardımcı düşman çağırır.
}

var max_health: int = 1
var radius: float = 0.5
var speed: float = 1.0
var attack_range: float = 1.0
var windup_ticks: int = 1
var recover_ticks: int = 1
var damage: int = 1
var shape: Shape = Shape.ARC
## ARC: menzil ve yarım açı. CIRCLE: yalnızca strike_range (yarıçap) kullanılır.
var strike_range: float = 1.0
var strike_half_angle_deg: float = 45.0
## LINE: şeridin yarı genişliği.
var strike_half_width: float = 0.5
## LINE: vuruşla birlikte şeridin ucuna atılır (dalış).
var dash: bool = false
## CIRCLE: daire nişan yerine düşmanın kendi üstündedir (patlama).
var centered: bool = false
## Vuruştan sonra kendisi de ölür (patlayan balçık).
var self_destruct: bool = false
## Vuruştan sonra vuruş alanında zehir bulutu kalır (çürük mantar; bkz.
## HuntDirector.clouds).
var leaves_cloud: bool = false
## SUMMON: çağırılan düşman sayısı ve türü (havuz türü, bkz. HuntChapters.KINDS).
var summon_count: int = 0
var summon_kind: String = "slime"
## Elementlere karşı hasar çarpanı (Element.Kind -> çarpan). Listede olmayan 1'dir.
## 1'den büyük zayıflık, küçük dirençtir.
var element_multipliers: Dictionary = {}
## Üşüdüğündeki hız çarpanı.
var chill_factor: float = Balance.CHILL_SPEED_FACTOR


func element_multiplier(element: int) -> float:
	return float(element_multipliers.get(element, 1.0))


static func bat() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.BAT_MAX_HEALTH
	s.radius = Balance.BAT_RADIUS
	s.speed = Balance.BAT_SPEED
	s.attack_range = Balance.BAT_ATTACK_RANGE
	s.windup_ticks = Balance.BAT_WINDUP_TICKS
	s.recover_ticks = Balance.BAT_RECOVER_TICKS
	s.damage = Balance.BAT_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.BAT_DIVE_LENGTH
	s.strike_half_width = Balance.BAT_DIVE_HALF_WIDTH
	s.dash = true
	# Yarasa: ince kanatlı; ok ve buz onu kolay düşürür.
	s.element_multipliers = {Element.Kind.FROST: 1.5}
	return s


static func slime() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.SLIME_MAX_HEALTH
	s.radius = Balance.SLIME_RADIUS
	s.speed = Balance.SLIME_SPEED
	s.attack_range = Balance.SLIME_ATTACK_RANGE
	s.windup_ticks = Balance.SLIME_WINDUP_TICKS
	s.recover_ticks = Balance.SLIME_RECOVER_TICKS
	s.damage = Balance.SLIME_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.SLIME_BLAST_RADIUS
	s.centered = true
	s.self_destruct = true
	# Balçık: ıslak ve yapışkan; ateşte kurur.
	s.element_multipliers = {Element.Kind.FIRE: 1.5, Element.Kind.FROST: 0.75}
	return s


## Sis Canavarı'nın dokunaç süpürmesi: önündeki çok geniş yay.
static func fog_sweep() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.FOG_BOSS_MAX_HEALTH
	s.radius = Balance.FOG_BOSS_RADIUS
	s.speed = Balance.FOG_BOSS_SPEED
	s.attack_range = Balance.FOG_BOSS_SWEEP_ATTACK_RANGE
	s.windup_ticks = Balance.FOG_BOSS_SWEEP_WINDUP_TICKS
	s.recover_ticks = Balance.FOG_BOSS_SWEEP_RECOVER_TICKS
	s.damage = Balance.FOG_BOSS_SWEEP_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.FOG_BOSS_SWEEP_RANGE
	s.strike_half_angle_deg = Balance.FOG_BOSS_SWEEP_HALF_ANGLE_DEG
	# Sis Canavarı: ateşe zayıf, buza dayanıklı.
	s.element_multipliers = {Element.Kind.FIRE: 1.4, Element.Kind.FROST: 0.7}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Zehir yağmuru: uzaktaki oyuncunun bulunduğu yerde büyük daire.
static func fog_rain() -> EnemyStats:
	var s := fog_sweep()
	s.attack_range = Balance.FOG_BOSS_RAIN_ATTACK_RANGE
	s.windup_ticks = Balance.FOG_BOSS_RAIN_WINDUP_TICKS
	s.recover_ticks = Balance.FOG_BOSS_RAIN_RECOVER_TICKS
	s.damage = Balance.FOG_BOSS_RAIN_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.FOG_BOSS_RAIN_RADIUS
	return s


## Balçık çağırma: hasar yok, boss'un çevresinde balçıklar doğar.
static func fog_summon() -> EnemyStats:
	var s := fog_sweep()
	s.attack_range = Balance.FOG_BOSS_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.FOG_BOSS_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.FOG_BOSS_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.FOG_BOSS_SUMMON_RADIUS
	s.summon_count = Balance.FOG_BOSS_SUMMON_COUNT
	return s


static func skeleton() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.SKELETON_MAX_HEALTH
	s.radius = Balance.SKELETON_RADIUS
	s.speed = Balance.SKELETON_SPEED
	s.attack_range = Balance.SKELETON_ATTACK_RANGE
	s.windup_ticks = Balance.SKELETON_WINDUP_TICKS
	s.recover_ticks = Balance.SKELETON_RECOVER_TICKS
	s.damage = Balance.SKELETON_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.SKELETON_STRIKE_RANGE
	s.strike_half_angle_deg = Balance.SKELETON_STRIKE_HALF_ANGLE_DEG
	# Kemik muhafız: kılıç ve ok kemiği kırar; buzdan doğmuştur, buz biraz az işler.
	s.element_multipliers = {Element.Kind.PHYSICAL: 1.3, Element.Kind.FROST: 0.8}
	return s


static func ghost() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.GHOST_MAX_HEALTH
	s.radius = Balance.GHOST_RADIUS
	s.speed = Balance.GHOST_SPEED
	s.attack_range = Balance.GHOST_ATTACK_RANGE
	s.windup_ticks = Balance.GHOST_WINDUP_TICKS
	s.recover_ticks = Balance.GHOST_RECOVER_TICKS
	s.damage = Balance.GHOST_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.GHOST_BLAST_RADIUS
	# Buz hayaleti: ateşte erir, buz ve kılıç içinden geçer.
	s.element_multipliers = {Element.Kind.FIRE: 1.6, Element.Kind.FROST: 0.75, Element.Kind.PHYSICAL: 0.85}
	return s


## Buz Devi'nin yer sarsıntısı: kendi çevresinde büyük daire.
static func yeti_quake() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.YETI_MAX_HEALTH
	s.radius = Balance.YETI_RADIUS
	s.speed = Balance.YETI_SPEED
	s.attack_range = Balance.YETI_QUAKE_ATTACK_RANGE
	s.windup_ticks = Balance.YETI_QUAKE_WINDUP_TICKS
	s.recover_ticks = Balance.YETI_QUAKE_RECOVER_TICKS
	s.damage = Balance.YETI_QUAKE_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.YETI_QUAKE_RADIUS
	s.centered = true
	# Buz Devi: ateşe zayıf, buza dayanıklı.
	s.element_multipliers = {Element.Kind.FIRE: 1.4, Element.Kind.FROST: 0.75}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Buz kayası: uzaktaki oyuncunun bulunduğu noktada daire.
static func yeti_rock() -> EnemyStats:
	var s := yeti_quake()
	s.attack_range = Balance.YETI_ROCK_ATTACK_RANGE
	s.windup_ticks = Balance.YETI_ROCK_WINDUP_TICKS
	s.recover_ticks = Balance.YETI_ROCK_RECOVER_TICKS
	s.damage = Balance.YETI_ROCK_DAMAGE
	s.strike_range = Balance.YETI_ROCK_RADIUS
	s.centered = false
	return s


## Kemik çağrısı: hasar yok, bossun çevresinde kemik muhafızlar doğar.
static func yeti_summon() -> EnemyStats:
	var s := yeti_quake()
	s.attack_range = Balance.YETI_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.YETI_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.YETI_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.centered = false
	s.strike_range = Balance.YETI_SUMMON_RADIUS
	s.summon_count = Balance.YETI_SUMMON_COUNT
	s.summon_kind = "skeleton"
	return s


static func imp() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.IMP_MAX_HEALTH
	s.radius = Balance.IMP_RADIUS
	s.speed = Balance.IMP_SPEED
	s.attack_range = Balance.IMP_ATTACK_RANGE
	s.windup_ticks = Balance.IMP_WINDUP_TICKS
	s.recover_ticks = Balance.IMP_RECOVER_TICKS
	s.damage = Balance.IMP_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.IMP_CHARGE_LENGTH
	s.strike_half_width = Balance.IMP_CHARGE_HALF_WIDTH
	s.dash = true
	# Kor iblisi: ateşten doğmuştur; ateş az işler, buz söndürür.
	s.element_multipliers = {Element.Kind.FROST: 1.5, Element.Kind.FIRE: 0.6}
	return s


static func flame_skull() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.FLAME_SKULL_MAX_HEALTH
	s.radius = Balance.FLAME_SKULL_RADIUS
	s.speed = Balance.FLAME_SKULL_SPEED
	s.attack_range = Balance.FLAME_SKULL_ATTACK_RANGE
	s.windup_ticks = Balance.FLAME_SKULL_WINDUP_TICKS
	s.recover_ticks = Balance.FLAME_SKULL_RECOVER_TICKS
	s.damage = Balance.FLAME_SKULL_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.FLAME_SKULL_BLAST_RADIUS
	# Alev kafatası: kemik kılıçla kırılır, ateşe dayanıklı, buza zayıf.
	s.element_multipliers = {Element.Kind.PHYSICAL: 1.25, Element.Kind.FIRE: 0.5, Element.Kind.FROST: 1.4}
	return s


## Kül Ejderi'nin ateş nefesi: önünde uzun bir koni.
static func dragon_breath() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.DRAGON_MAX_HEALTH
	s.radius = Balance.DRAGON_RADIUS
	s.speed = Balance.DRAGON_SPEED
	s.attack_range = Balance.DRAGON_BREATH_ATTACK_RANGE
	s.windup_ticks = Balance.DRAGON_BREATH_WINDUP_TICKS
	s.recover_ticks = Balance.DRAGON_BREATH_RECOVER_TICKS
	s.damage = Balance.DRAGON_BREATH_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.DRAGON_BREATH_RANGE
	s.strike_half_angle_deg = Balance.DRAGON_BREATH_HALF_ANGLE_DEG
	# Kül Ejderi: ateşe çok dayanıklı, buza zayıf.
	s.element_multipliers = {Element.Kind.FIRE: 0.5, Element.Kind.FROST: 1.4}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Lav topu: uzaktaki oyuncunun bulunduğu noktada daire.
static func dragon_lava() -> EnemyStats:
	var s := dragon_breath()
	s.attack_range = Balance.DRAGON_LAVA_ATTACK_RANGE
	s.windup_ticks = Balance.DRAGON_LAVA_WINDUP_TICKS
	s.recover_ticks = Balance.DRAGON_LAVA_RECOVER_TICKS
	s.damage = Balance.DRAGON_LAVA_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.DRAGON_LAVA_RADIUS
	return s


## İblis çağrısı: hasar yok, bossun çevresinde kor iblisleri doğar.
static func dragon_summon() -> EnemyStats:
	var s := dragon_breath()
	s.attack_range = Balance.DRAGON_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.DRAGON_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.DRAGON_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.DRAGON_SUMMON_RADIUS
	s.summon_count = Balance.DRAGON_SUMMON_COUNT
	s.summon_kind = "imp"
	return s


static func cactus() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.CACTUS_MAX_HEALTH
	s.radius = Balance.CACTUS_RADIUS
	s.speed = Balance.CACTUS_SPEED
	s.attack_range = Balance.CACTUS_ATTACK_RANGE
	s.windup_ticks = Balance.CACTUS_WINDUP_TICKS
	s.recover_ticks = Balance.CACTUS_RECOVER_TICKS
	s.damage = Balance.CACTUS_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.CACTUS_BURST_RADIUS
	s.centered = true
	# Kaktüs: kuru ve odunsu; ateşte iyi yanar, kılıç dikenlere takılır.
	s.element_multipliers = {Element.Kind.FIRE: 1.5, Element.Kind.PHYSICAL: 0.85}
	return s


static func crab() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.CRAB_MAX_HEALTH
	s.radius = Balance.CRAB_RADIUS
	s.speed = Balance.CRAB_SPEED
	s.attack_range = Balance.CRAB_ATTACK_RANGE
	s.windup_ticks = Balance.CRAB_WINDUP_TICKS
	s.recover_ticks = Balance.CRAB_RECOVER_TICKS
	s.damage = Balance.CRAB_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.CRAB_CHARGE_LENGTH
	s.strike_half_width = Balance.CRAB_CHARGE_HALF_WIDTH
	s.dash = true
	# Yengeç: sert kabuk kılıcı yumuşatır; buz kabuğu çatlatır.
	s.element_multipliers = {Element.Kind.PHYSICAL: 0.75, Element.Kind.FROST: 1.3}
	return s


## Tek Göz'ün göz ışını: önünde uzun bir şerit (dalış yok, yerinde durur).
static func cyclops_beam() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.CYCLOPS_MAX_HEALTH
	s.radius = Balance.CYCLOPS_RADIUS
	s.speed = Balance.CYCLOPS_SPEED
	s.attack_range = Balance.CYCLOPS_BEAM_ATTACK_RANGE
	s.windup_ticks = Balance.CYCLOPS_BEAM_WINDUP_TICKS
	s.recover_ticks = Balance.CYCLOPS_BEAM_RECOVER_TICKS
	s.damage = Balance.CYCLOPS_BEAM_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.CYCLOPS_BEAM_LENGTH
	s.strike_half_width = Balance.CYCLOPS_BEAM_HALF_WIDTH
	# Tek Göz: taş gibi deri; buza dayanıklı, ateşe biraz zayıf.
	s.element_multipliers = {Element.Kind.FIRE: 1.25, Element.Kind.FROST: 0.8}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Yer tepmesi: kendi çevresinde büyük daire.
static func cyclops_stomp() -> EnemyStats:
	var s := cyclops_beam()
	s.attack_range = Balance.CYCLOPS_STOMP_ATTACK_RANGE
	s.windup_ticks = Balance.CYCLOPS_STOMP_WINDUP_TICKS
	s.recover_ticks = Balance.CYCLOPS_STOMP_RECOVER_TICKS
	s.damage = Balance.CYCLOPS_STOMP_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.CYCLOPS_STOMP_RADIUS
	s.centered = true
	return s


## Yengeç çağrısı: hasar yok, bossun çevresinde kum yengeçleri doğar.
static func cyclops_summon() -> EnemyStats:
	var s := cyclops_beam()
	s.attack_range = Balance.CYCLOPS_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.CYCLOPS_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.CYCLOPS_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.CYCLOPS_SUMMON_RADIUS
	s.summon_count = Balance.CYCLOPS_SUMMON_COUNT
	s.summon_kind = "crab"
	return s


static func mushroom() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.MUSHROOM_MAX_HEALTH
	s.radius = Balance.MUSHROOM_RADIUS
	s.speed = Balance.MUSHROOM_SPEED
	s.attack_range = Balance.MUSHROOM_ATTACK_RANGE
	s.windup_ticks = Balance.MUSHROOM_WINDUP_TICKS
	s.recover_ticks = Balance.MUSHROOM_RECOVER_TICKS
	s.damage = Balance.MUSHROOM_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.MUSHROOM_BURST_RADIUS
	s.centered = true
	s.leaves_cloud = true
	# Çürük mantar: süngerimsi ve nemli; ateşte kurur, buz az işler.
	s.element_multipliers = {Element.Kind.FIRE: 1.5, Element.Kind.FROST: 0.8}
	return s


static func bee() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.BEE_MAX_HEALTH
	s.radius = Balance.BEE_RADIUS
	s.speed = Balance.BEE_SPEED
	s.attack_range = Balance.BEE_ATTACK_RANGE
	s.windup_ticks = Balance.BEE_WINDUP_TICKS
	s.recover_ticks = Balance.BEE_RECOVER_TICKS
	s.damage = Balance.BEE_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.BEE_CHARGE_LENGTH
	s.strike_half_width = Balance.BEE_CHARGE_HALF_WIDTH
	s.dash = true
	# Arı: ince kanatlı; ok ve buz kolay düşürür.
	s.element_multipliers = {Element.Kind.FROST: 1.5}
	return s


## Yaşlı Kök'ün dal süpürmesi: önündeki geniş yay.
static func old_root_sweep() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.OLD_ROOT_MAX_HEALTH
	s.radius = Balance.OLD_ROOT_RADIUS
	s.speed = Balance.OLD_ROOT_SPEED
	s.attack_range = Balance.OLD_ROOT_SWEEP_ATTACK_RANGE
	s.windup_ticks = Balance.OLD_ROOT_SWEEP_WINDUP_TICKS
	s.recover_ticks = Balance.OLD_ROOT_SWEEP_RECOVER_TICKS
	s.damage = Balance.OLD_ROOT_SWEEP_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.OLD_ROOT_SWEEP_RANGE
	s.strike_half_angle_deg = Balance.OLD_ROOT_SWEEP_HALF_ANGLE_DEG
	# Yaşlı Kök: çürük odun; ateşte çok iyi yanar, kılıç az işler.
	s.element_multipliers = {Element.Kind.FIRE: 1.5, Element.Kind.PHYSICAL: 0.85}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Kök dikenleri: uzaktaki oyuncunun altında daire.
static func old_root_spikes() -> EnemyStats:
	var s := old_root_sweep()
	s.attack_range = Balance.OLD_ROOT_SPIKES_ATTACK_RANGE
	s.windup_ticks = Balance.OLD_ROOT_SPIKES_WINDUP_TICKS
	s.recover_ticks = Balance.OLD_ROOT_SPIKES_RECOVER_TICKS
	s.damage = Balance.OLD_ROOT_SPIKES_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.OLD_ROOT_SPIKES_RADIUS
	return s


## Mantar çağrısı: hasar yok, bossun çevresinde çürük mantarlar doğar.
static func old_root_summon() -> EnemyStats:
	var s := old_root_sweep()
	s.attack_range = Balance.OLD_ROOT_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.OLD_ROOT_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.OLD_ROOT_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.OLD_ROOT_SUMMON_RADIUS
	s.summon_count = Balance.OLD_ROOT_SUMMON_COUNT
	s.summon_kind = "mushroom"
	return s


static func chaser() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.CHASER_MAX_HEALTH
	s.radius = Balance.CHASER_RADIUS
	s.speed = Balance.CHASER_SPEED
	s.attack_range = Balance.CHASER_ATTACK_RANGE
	s.windup_ticks = Balance.CHASER_WINDUP_TICKS
	s.recover_ticks = Balance.CHASER_RECOVER_TICKS
	s.damage = Balance.CHASER_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.CHASER_STRIKE_RANGE
	s.strike_half_angle_deg = Balance.CHASER_STRIKE_HALF_ANGLE_DEG
	# Dikencik: kuru dikenli bitki; ateşte iyi yanar.
	s.element_multipliers = {Element.Kind.FIRE: 1.5}
	return s


static func spitter() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.SPITTER_MAX_HEALTH
	s.radius = Balance.SPITTER_RADIUS
	s.speed = Balance.SPITTER_SPEED
	s.attack_range = Balance.SPITTER_ATTACK_RANGE
	s.windup_ticks = Balance.SPITTER_WINDUP_TICKS
	s.recover_ticks = Balance.SPITTER_RECOVER_TICKS
	s.damage = Balance.SPITTER_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.SPITTER_BLAST_RADIUS
	# Yosunsırt: ıslak yosun; buz tutar, yumuşak gövdesi darbeleri emer.
	s.element_multipliers = {Element.Kind.FROST: 1.5, Element.Kind.PHYSICAL: 0.75}
	return s


## Boss'un yakın darbesi: önündeki geniş yay.
static func boss_slam() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.BOSS_MAX_HEALTH
	s.radius = Balance.BOSS_RADIUS
	s.speed = Balance.BOSS_SPEED
	s.attack_range = Balance.BOSS_SLAM_ATTACK_RANGE
	s.windup_ticks = Balance.BOSS_SLAM_WINDUP_TICKS
	s.recover_ticks = Balance.BOSS_SLAM_RECOVER_TICKS
	s.damage = Balance.BOSS_SLAM_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.BOSS_SLAM_RANGE
	s.strike_half_angle_deg = Balance.BOSS_SLAM_HALF_ANGLE_DEG
	# Diken Kral: ateşe zayıf, kalın kabuğu buzu az geçirir; az yavaşlar.
	s.element_multipliers = {Element.Kind.FIRE: 1.5, Element.Kind.FROST: 0.75}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	return s


## Boss'un uzak saldırısı: hedefin bulunduğu noktada patlayan diken alanı.
static func boss_burst() -> EnemyStats:
	var s := boss_slam()
	s.attack_range = Balance.BOSS_BURST_ATTACK_RANGE
	s.windup_ticks = Balance.BOSS_BURST_WINDUP_TICKS
	s.recover_ticks = Balance.BOSS_BURST_RECOVER_TICKS
	s.damage = Balance.BOSS_BURST_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.BOSS_BURST_RADIUS
	return s


## Öfkeli (ikinci aşama) boss saldırısı: daha hızlı yürür, daha kısa hazırlanır
## ve toparlanır, biraz daha sert vurur. Kaynak değişmez, kopya döner.
static func enraged(source: EnemyStats) -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = source.max_health
	s.radius = source.radius
	s.speed = source.speed * Balance.BOSS_ENRAGE_SPEED
	s.attack_range = source.attack_range
	s.windup_ticks = maxi(1, roundi(source.windup_ticks * Balance.BOSS_ENRAGE_WINDUP))
	s.recover_ticks = maxi(1, roundi(source.recover_ticks * Balance.BOSS_ENRAGE_RECOVER))
	s.damage = roundi(source.damage * Balance.BOSS_ENRAGE_DAMAGE)
	s.shape = source.shape
	s.strike_range = source.strike_range
	s.strike_half_angle_deg = source.strike_half_angle_deg
	s.strike_half_width = source.strike_half_width
	s.dash = source.dash
	s.centered = source.centered
	s.self_destruct = source.self_destruct
	s.leaves_cloud = source.leaves_cloud
	s.summon_count = source.summon_count
	s.summon_kind = source.summon_kind
	s.element_multipliers = source.element_multipliers.duplicate()
	s.chill_factor = source.chill_factor
	return s


## Boss canı bu orana inince öfkelenir.
static func is_enraged(health: int, max_health: int) -> bool:
	return health > 0 and max_health > 0 and float(health) <= float(max_health) * Balance.BOSS_ENRAGE_BELOW


## Elit sürüm: daha büyük, biraz hızlı, daha sert. Can çarpanı doğuşta
## uygulanır (Balance.ELITE_HEALTH). Kaynak değişmez, kopya döner.
static func elite(source: EnemyStats) -> EnemyStats:
	var s := enraged(source)
	s.speed = source.speed * Balance.ELITE_SPEED
	s.windup_ticks = source.windup_ticks
	s.recover_ticks = source.recover_ticks
	s.radius = source.radius * Balance.ELITE_RADIUS
	s.damage = roundi(source.damage * Balance.ELITE_DAMAGE)
	return s


# --- Bölüm 7-10 ---


static func alien() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.ALIEN_MAX_HEALTH
	s.radius = Balance.ALIEN_RADIUS
	s.speed = Balance.ALIEN_SPEED
	s.attack_range = Balance.ALIEN_ATTACK_RANGE
	s.windup_ticks = Balance.ALIEN_WINDUP_TICKS
	s.recover_ticks = Balance.ALIEN_RECOVER_TICKS
	s.damage = Balance.ALIEN_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.ALIEN_BLAST_RADIUS
	s.element_multipliers = {Element.Kind.FROST: 1.3}
	return s


static func squidle() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.SQUIDLE_MAX_HEALTH
	s.radius = Balance.SQUIDLE_RADIUS
	s.speed = Balance.SQUIDLE_SPEED
	s.attack_range = Balance.SQUIDLE_ATTACK_RANGE
	s.windup_ticks = Balance.SQUIDLE_WINDUP_TICKS
	s.recover_ticks = Balance.SQUIDLE_RECOVER_TICKS
	s.damage = Balance.SQUIDLE_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.SQUIDLE_DIVE_LENGTH
	s.strike_half_width = Balance.SQUIDLE_DIVE_HALF_WIDTH
	s.dash = true
	s.element_multipliers = {Element.Kind.FIRE: 1.4}
	return s


static func blue_demon() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.BLUE_DEMON_MAX_HEALTH
	s.radius = Balance.BLUE_DEMON_RADIUS
	s.speed = Balance.BLUE_DEMON_SPEED
	s.attack_range = Balance.BLUE_DEMON_ATTACK_RANGE
	s.windup_ticks = Balance.BLUE_DEMON_WINDUP_TICKS
	s.recover_ticks = Balance.BLUE_DEMON_RECOVER_TICKS
	s.damage = Balance.BLUE_DEMON_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.BLUE_DEMON_STRIKE_RANGE
	s.strike_half_angle_deg = Balance.BLUE_DEMON_STRIKE_HALF_ANGLE_DEG
	s.element_multipliers = {Element.Kind.FIRE: 1.4, Element.Kind.FROST: 0.6}
	return s


static func pigeon() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.PIGEON_MAX_HEALTH
	s.radius = Balance.PIGEON_RADIUS
	s.speed = Balance.PIGEON_SPEED
	s.attack_range = Balance.PIGEON_ATTACK_RANGE
	s.windup_ticks = Balance.PIGEON_WINDUP_TICKS
	s.recover_ticks = Balance.PIGEON_RECOVER_TICKS
	s.damage = Balance.PIGEON_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.PIGEON_CHARGE_LENGTH
	s.strike_half_width = Balance.PIGEON_CHARGE_HALF_WIDTH
	s.dash = true
	s.element_multipliers = {Element.Kind.FROST: 1.3}
	return s


static func bunny() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.BUNNY_MAX_HEALTH
	s.radius = Balance.BUNNY_RADIUS
	s.speed = Balance.BUNNY_SPEED
	s.attack_range = Balance.BUNNY_ATTACK_RANGE
	s.windup_ticks = Balance.BUNNY_WINDUP_TICKS
	s.recover_ticks = Balance.BUNNY_RECOVER_TICKS
	s.damage = Balance.BUNNY_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.BUNNY_BURST_RADIUS
	s.centered = true
	s.element_multipliers = {Element.Kind.FIRE: 1.3}
	return s


static func monkroose() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.MONKROOSE_MAX_HEALTH
	s.radius = Balance.MONKROOSE_RADIUS
	s.speed = Balance.MONKROOSE_SPEED
	s.attack_range = Balance.MONKROOSE_ATTACK_RANGE
	s.windup_ticks = Balance.MONKROOSE_WINDUP_TICKS
	s.recover_ticks = Balance.MONKROOSE_RECOVER_TICKS
	s.damage = Balance.MONKROOSE_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.MONKROOSE_CHARGE_LENGTH
	s.strike_half_width = Balance.MONKROOSE_CHARGE_HALF_WIDTH
	s.dash = true
	s.element_multipliers = {Element.Kind.FROST: 1.3, Element.Kind.PHYSICAL: 0.85}
	return s


static func ninja() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.NINJA_MAX_HEALTH
	s.radius = Balance.NINJA_RADIUS
	s.speed = Balance.NINJA_SPEED
	s.attack_range = Balance.NINJA_ATTACK_RANGE
	s.windup_ticks = Balance.NINJA_WINDUP_TICKS
	s.recover_ticks = Balance.NINJA_RECOVER_TICKS
	s.damage = Balance.NINJA_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.NINJA_CHARGE_LENGTH
	s.strike_half_width = Balance.NINJA_CHARGE_HALF_WIDTH
	s.dash = true
	s.element_multipliers = {Element.Kind.PHYSICAL: 0.85}
	return s


static func hywirl() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.HYWIRL_MAX_HEALTH
	s.radius = Balance.HYWIRL_RADIUS
	s.speed = Balance.HYWIRL_SPEED
	s.attack_range = Balance.HYWIRL_ATTACK_RANGE
	s.windup_ticks = Balance.HYWIRL_WINDUP_TICKS
	s.recover_ticks = Balance.HYWIRL_RECOVER_TICKS
	s.damage = Balance.HYWIRL_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.HYWIRL_BLAST_RADIUS
	s.element_multipliers = {Element.Kind.FROST: 1.4, Element.Kind.FIRE: 0.7}
	return s


static func star_king_rain() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.STAR_KING_MAX_HEALTH
	s.radius = Balance.STAR_KING_RADIUS
	s.speed = Balance.STAR_KING_SPEED
	s.element_multipliers = {Element.Kind.FROST: 1.25, Element.Kind.FIRE: 0.8}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	s.attack_range = Balance.STAR_KING_RAIN_ATTACK_RANGE
	s.windup_ticks = Balance.STAR_KING_RAIN_WINDUP_TICKS
	s.recover_ticks = Balance.STAR_KING_RAIN_RECOVER_TICKS
	s.damage = Balance.STAR_KING_RAIN_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.STAR_KING_RAIN_RADIUS
	s.centered = false
	return s


static func star_king_burst() -> EnemyStats:
	var s := star_king_rain()
	s.attack_range = Balance.STAR_KING_BURST_ATTACK_RANGE
	s.windup_ticks = Balance.STAR_KING_BURST_WINDUP_TICKS
	s.recover_ticks = Balance.STAR_KING_BURST_RECOVER_TICKS
	s.damage = Balance.STAR_KING_BURST_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.STAR_KING_BURST_RADIUS
	s.centered = true
	return s


static func star_king_summon() -> EnemyStats:
	var s := star_king_rain()
	s.attack_range = Balance.STAR_KING_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.STAR_KING_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.STAR_KING_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.STAR_KING_SUMMON_RADIUS
	s.summon_count = Balance.STAR_KING_SUMMON_COUNT
	s.summon_kind = Balance.STAR_KING_SUMMON_KIND
	return s


static func glacier_wing_beam() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.GLACIER_WING_MAX_HEALTH
	s.radius = Balance.GLACIER_WING_RADIUS
	s.speed = Balance.GLACIER_WING_SPEED
	s.element_multipliers = {Element.Kind.FIRE: 1.3, Element.Kind.FROST: 0.6}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	s.attack_range = Balance.GLACIER_WING_BEAM_ATTACK_RANGE
	s.windup_ticks = Balance.GLACIER_WING_BEAM_WINDUP_TICKS
	s.recover_ticks = Balance.GLACIER_WING_BEAM_RECOVER_TICKS
	s.damage = Balance.GLACIER_WING_BEAM_DAMAGE
	s.shape = Shape.LINE
	s.strike_range = Balance.GLACIER_WING_BEAM_LENGTH
	s.strike_half_width = Balance.GLACIER_WING_BEAM_HALF_WIDTH
	return s


static func glacier_wing_sweep() -> EnemyStats:
	var s := glacier_wing_beam()
	s.attack_range = Balance.GLACIER_WING_SWEEP_ATTACK_RANGE
	s.windup_ticks = Balance.GLACIER_WING_SWEEP_WINDUP_TICKS
	s.recover_ticks = Balance.GLACIER_WING_SWEEP_RECOVER_TICKS
	s.damage = Balance.GLACIER_WING_SWEEP_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.GLACIER_WING_SWEEP_RANGE
	s.strike_half_angle_deg = Balance.GLACIER_WING_SWEEP_HALF_ANGLE_DEG
	return s


static func glacier_wing_summon() -> EnemyStats:
	var s := glacier_wing_beam()
	s.attack_range = Balance.GLACIER_WING_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.GLACIER_WING_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.GLACIER_WING_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.GLACIER_WING_SUMMON_RADIUS
	s.summon_count = Balance.GLACIER_WING_SUMMON_COUNT
	s.summon_kind = Balance.GLACIER_WING_SUMMON_KIND
	return s


static func farm_lord_sweep() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.FARM_LORD_MAX_HEALTH
	s.radius = Balance.FARM_LORD_RADIUS
	s.speed = Balance.FARM_LORD_SPEED
	s.element_multipliers = {Element.Kind.FIRE: 1.2}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	s.attack_range = Balance.FARM_LORD_SWEEP_ATTACK_RANGE
	s.windup_ticks = Balance.FARM_LORD_SWEEP_WINDUP_TICKS
	s.recover_ticks = Balance.FARM_LORD_SWEEP_RECOVER_TICKS
	s.damage = Balance.FARM_LORD_SWEEP_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.FARM_LORD_SWEEP_RANGE
	s.strike_half_angle_deg = Balance.FARM_LORD_SWEEP_HALF_ANGLE_DEG
	return s


static func farm_lord_stomp() -> EnemyStats:
	var s := farm_lord_sweep()
	s.attack_range = Balance.FARM_LORD_STOMP_ATTACK_RANGE
	s.windup_ticks = Balance.FARM_LORD_STOMP_WINDUP_TICKS
	s.recover_ticks = Balance.FARM_LORD_STOMP_RECOVER_TICKS
	s.damage = Balance.FARM_LORD_STOMP_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.FARM_LORD_STOMP_RADIUS
	s.centered = true
	return s


static func farm_lord_summon() -> EnemyStats:
	var s := farm_lord_sweep()
	s.attack_range = Balance.FARM_LORD_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.FARM_LORD_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.FARM_LORD_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.FARM_LORD_SUMMON_RADIUS
	s.summon_count = Balance.FARM_LORD_SUMMON_COUNT
	s.summon_kind = Balance.FARM_LORD_SUMMON_KIND
	return s


static func gold_dragon_breath() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = Balance.GOLD_DRAGON_MAX_HEALTH
	s.radius = Balance.GOLD_DRAGON_RADIUS
	s.speed = Balance.GOLD_DRAGON_SPEED
	s.element_multipliers = {Element.Kind.FROST: 1.2, Element.Kind.FIRE: 0.6}
	s.chill_factor = Balance.BOSS_CHILL_SPEED_FACTOR
	s.attack_range = Balance.GOLD_DRAGON_BREATH_ATTACK_RANGE
	s.windup_ticks = Balance.GOLD_DRAGON_BREATH_WINDUP_TICKS
	s.recover_ticks = Balance.GOLD_DRAGON_BREATH_RECOVER_TICKS
	s.damage = Balance.GOLD_DRAGON_BREATH_DAMAGE
	s.shape = Shape.ARC
	s.strike_range = Balance.GOLD_DRAGON_BREATH_RANGE
	s.strike_half_angle_deg = Balance.GOLD_DRAGON_BREATH_HALF_ANGLE_DEG
	return s


static func gold_dragon_rain() -> EnemyStats:
	var s := gold_dragon_breath()
	s.attack_range = Balance.GOLD_DRAGON_RAIN_ATTACK_RANGE
	s.windup_ticks = Balance.GOLD_DRAGON_RAIN_WINDUP_TICKS
	s.recover_ticks = Balance.GOLD_DRAGON_RAIN_RECOVER_TICKS
	s.damage = Balance.GOLD_DRAGON_RAIN_DAMAGE
	s.shape = Shape.CIRCLE
	s.strike_range = Balance.GOLD_DRAGON_RAIN_RADIUS
	s.centered = false
	return s


static func gold_dragon_summon() -> EnemyStats:
	var s := gold_dragon_breath()
	s.attack_range = Balance.GOLD_DRAGON_SUMMON_ATTACK_RANGE
	s.windup_ticks = Balance.GOLD_DRAGON_SUMMON_WINDUP_TICKS
	s.recover_ticks = Balance.GOLD_DRAGON_SUMMON_RECOVER_TICKS
	s.damage = 0
	s.shape = Shape.SUMMON
	s.strike_range = Balance.GOLD_DRAGON_SUMMON_RADIUS
	s.summon_count = Balance.GOLD_DRAGON_SUMMON_COUNT
	s.summon_kind = Balance.GOLD_DRAGON_SUMMON_KIND
	return s
