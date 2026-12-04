class_name CombatRules
extends RefCounted
## Savaş kuralları. Saf fonksiyonlardır; hasarın sahibi sunucudur ve bu
## fonksiyonları yalnızca sunucu sonuç üretmek için çağırır.

## Son saldırıdan bu yana bekleme süresi doldu mu?
## Saat geri gittiyse (son kullanım "gelecekte" görünüyorsa; ör. yeni bir oda
## açılınca tick sıfırdan başlar) hazır sayılır, yoksa tuş uzun süre çalışmaz.
static func cooldown_ready(last_attack_tick: int, tick: int, cooldown_ticks: int) -> bool:
	return tick < last_attack_tick or tick - last_attack_tick >= cooldown_ticks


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


## Hedef, `origin`den `facing` yönüne uzanan şeridin içinde mi? Hedefin
## yarıçapı eklenir.
static func in_strip(origin: Vector3, facing: Vector3, length: float, half_width: float,
		target: Vector3, target_radius: float) -> bool:
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() < 0.0001:
		return false
	flat = flat.normalized()
	var offset := Vector3(target.x - origin.x, 0.0, target.z - origin.z)
	var along := offset.dot(flat)
	if along < -target_radius or along > length + target_radius:
		return false
	var across := absf(offset.dot(Vector3(-flat.z, 0.0, flat.x)))
	return across <= half_width + target_radius


## Hedef, merkezi `center` olan dairenin içinde mi? Hedefin yarıçapı eklenir.
static func in_circle(center: Vector3, circle_radius: float, target: Vector3, target_radius: float) -> bool:
	var dx := target.x - center.x
	var dz := target.z - center.z
	var reach := circle_radius + target_radius
	return dx * dx + dz * dz <= reach * reach


## Hasar formülü. `element_multiplier` hedefin o elemente karşı çarpanıdır
## (zayıflık > 1, direnç < 1). Sonuç yuvarlanır ve en az 1'dir.
## PLACEHOLDER: kritik vuruş ve ekipman (saldırı gücü, savunma) Faz 4'te gelecek.
static func damage(base_damage: int, attack_power: int, defense: int, element_multiplier: float = 1.0) -> int:
	var raw := float(base_damage + attack_power - defense) * maxf(element_multiplier, 0.0)
	return maxi(1, roundi(raw))


## Bakış yönünden bağımsız hedef seçimi: `max_range` (+ hedefin yarıçapı)
## içindeki en yakın hedefin dizini; yoksa -1. Oyuncu arkası dönükken de
## saldırınca bu hedefe döner (bkz. Player._face_nearest).
static func nearest_in_range(
	origin: Vector3, max_range: float, targets: Array[Vector3], radii: Array[float]
) -> int:
	var best := -1
	var best_distance := INF
	for i in targets.size():
		var distance := Vector2(targets[i].x - origin.x, targets[i].z - origin.z).length()
		if distance <= max_range + radii[i] and distance < best_distance:
			best = i
			best_distance = distance
	return best


## Otomatik nişan: baktığın yönden en çok `half_angle_deg` sapan ve `max_range`
## içinde kalan en yakın hedefin dizini; yoksa -1. Hedeflerin yarıçapı menzile eklenir.
static func auto_aim(
	origin: Vector3,
	facing: Vector3,
	max_range: float,
	half_angle_deg: float,
	targets: Array[Vector3],
	radii: Array[float]
) -> int:
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	if flat_facing.length_squared() < 0.0001:
		return -1
	flat_facing = flat_facing.normalized()
	var min_cos := cos(deg_to_rad(half_angle_deg))
	var best := -1
	var best_distance := INF
	for i in targets.size():
		var to_target := Vector3(targets[i].x - origin.x, 0.0, targets[i].z - origin.z)
		var distance := to_target.length()
		if distance > max_range + radii[i] or distance >= best_distance:
			continue
		if distance > radii[i] and flat_facing.dot(to_target / distance) < min_cos:
			continue
		best = i
		best_distance = distance
	return best


## Düz atış: `origin`dan `direction` yönünde `length` uzunluğunda, `half_width`
## yarı genişliğinde bir şerit. Şeride değen ilk (en yakın) hedefin dizini; yoksa -1.
static func line_first_hit(
	origin: Vector3,
	direction: Vector3,
	length: float,
	half_width: float,
	targets: Array[Vector3],
	radii: Array[float]
) -> int:
	var dir := Vector3(direction.x, 0.0, direction.z)
	if dir.length_squared() < 0.0001:
		return -1
	dir = dir.normalized()
	var best := -1
	var best_along := INF
	for i in targets.size():
		var to_target := Vector3(targets[i].x - origin.x, 0.0, targets[i].z - origin.z)
		var along := to_target.dot(dir)
		if along < -radii[i] or along > length + radii[i]:
			continue
		var side := absf(dir.x * to_target.z - dir.z * to_target.x)
		if side > half_width + radii[i]:
			continue
		if along < best_along:
			best_along = along
			best = i
	return best


## Büyünün düştüğü nokta: hedef varsa onun merkezi, yoksa önündeki sabit uzaklık.
static func blast_point(origin: Vector3, facing: Vector3, target_index: int, targets: Array[Vector3], fallback_distance: float) -> Vector3:
	if target_index >= 0:
		return Vector3(targets[target_index].x, 0.0, targets[target_index].z)
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3(0.0, 0.0, -1.0)
	var point := origin + flat.normalized() * fallback_distance
	return Vector3(point.x, 0.0, point.z)


## Elle nişan alındı mı? (Oyuncunun girdisindeki nişan; sıfır: otomatik.)
static func is_manual_aim(aim: Vector2) -> bool:
	return aim.length_squared() > 0.0025


## Elle nişanın yere düşen yönü (birim vektör).
static func aim_direction(aim: Vector2) -> Vector3:
	return Vector3(aim.x, 0.0, aim.y).normalized()


## Elle nişanın noktası: kahramandan nişan yönünde, menzilin nişan uzunluğu
## kadarı (uzunluk 1 ile sınırlı; oyuncu menzilin ötesine atamaz).
static func aimed_point(origin: Vector3, aim: Vector2, max_range: float) -> Vector3:
	var limited := aim.limit_length(1.0)
	return Vector3(origin.x + limited.x * max_range, 0.0, origin.z + limited.y * max_range)
