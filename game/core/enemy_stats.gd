class_name EnemyStats
extends RefCounted
## Bir düşman arketipinin sayıları. EnemyBrain ve CombatServer bu değerleri
## kullanır; böylece yeni arketip eklemek yeni karar kodu gerektirmez.
##
## PLACEHOLDER: Değerler Balance sabitlerinden gelir; veri dosyalarına taşınacak.

enum Shape {
	ARC,     ## Düşmanın önünde yay (yakın dövüş). Yön hazırlık başında kilitlenir.
	CIRCLE,  ## Nişan alınan noktada daire (menzilli). Nokta hazırlık başında kilitlenir.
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
## Elementlere karşı hasar çarpanı (Element.Kind -> çarpan). Listede olmayan 1'dir.
## 1'den büyük zayıflık, küçük dirençtir.
var element_multipliers: Dictionary = {}
## Üşüdüğündeki hız çarpanı.
var chill_factor: float = Balance.CHILL_SPEED_FACTOR


func element_multiplier(element: int) -> float:
	return float(element_multipliers.get(element, 1.0))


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
	# Thornling: kuru dikenli bitki; ateşte iyi yanar.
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
	# Mossback: ıslak yosun; buz tutar, yumuşak gövdesi darbeleri emer.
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
	# Bramble King: ateşe zayıf, kalın kabuğu buzu az geçirir; az yavaşlar.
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
