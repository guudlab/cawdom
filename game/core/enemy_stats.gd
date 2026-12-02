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
	return s
