class_name CombatRules
extends RefCounted
## Savaş kuralları. Saf fonksiyonlardır; hasarın sahibi sunucudur ve bu
## fonksiyonları yalnızca sunucu sonuç üretmek için çağırır.

## Son saldırıdan bu yana bekleme süresi doldu mu?
static func cooldown_ready(last_attack_tick: int, tick: int, cooldown_ticks: int) -> bool:
	return tick - last_attack_tick >= cooldown_ticks


## Yakın saldırı hedefe isabet ediyor mu?
## Hedef, saldıranın önündeki yay içinde ve menzilde olmalıdır. Hedefin
## yarıçapı menzile eklenir; açı kontrolü hedefin merkezine göre yapılır.
static func melee_hits(
	origin: Vector3,
	facing: Vector3,
	target: Vector3,
	attack_range: float,
	half_angle_deg: float,
	target_radius: float
) -> bool:
	var to_target := Vector3(target.x - origin.x, 0.0, target.z - origin.z)
	var distance := to_target.length()
	if distance > attack_range + target_radius:
		return false
	# Hedef saldıranın tam üstündeyse yön tanımsızdır; isabet sayılır.
	if distance <= target_radius:
		return true
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	if flat_facing.length_squared() < 0.0001:
		return false
	var cos_angle := flat_facing.normalized().dot(to_target / distance)
	return cos_angle >= cos(deg_to_rad(half_angle_deg))


## Hedef, merkezi `center` olan dairenin içinde mi? Hedefin yarıçapı eklenir.
static func in_circle(center: Vector3, circle_radius: float, target: Vector3, target_radius: float) -> bool:
	var dx := target.x - center.x
	var dz := target.z - center.z
	var reach := circle_radius + target_radius
	return dx * dx + dz * dz <= reach * reach


## Hasar formülü. En az 1 hasar verir.
## PLACEHOLDER: Faz 2'de element, kritik ve ekipman çarpanları eklenecek.
static func damage(base_damage: int, attack_power: int, defense: int) -> int:
	return maxi(1, base_damage + attack_power - defense)
