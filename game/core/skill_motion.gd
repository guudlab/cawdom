class_name SkillMotion
extends RefCounted
## Karakteri yerinden oynatan güçlerin kuralları: Barbarın Öfke Sıçrayışı
## (LEAP) ve Gölgenin Gölge Atılışı (DASH). Kaçınma gibi çalışır: gücün
## başladığı tick (`Player.last_skill_tick`) ve toplam yer değiştirme
## (`Player.skill_move`) geri sarılabilir durumdur; istemci aynı kodla tahmin
## eder, sunucu belirler. Hasarı yalnızca sunucu verir (CombatServer).
##
## Saf fonksiyonlardır.


## Güç kullanıldığı anda karakterin toplam yer değiştirmesi (düz, y = 0).
## Elle nişanda: sıçrayış nişan noktasına, atılış nişan yönüne. Nişansız:
## menzildeki en yakın düşmana (atılış onun içinden geçer), düşman yoksa
## baktığı yöne.
static func plan(skill: SkillStats, origin: Vector3, facing: Vector3, aim: Vector2,
		targets: Array[Vector3], radii: Array[float]) -> Vector3:
	if not skill.moves():
		return Vector3.ZERO
	var manual := CombatRules.is_manual_aim(aim)
	var target := -1
	if not manual:
		target = CombatRules.nearest_in_range(origin, skill.attack_range, targets, radii)
	var flat_facing := Vector3(facing.x, 0.0, facing.z)
	if flat_facing.length_squared() < 0.0001:
		flat_facing = Vector3(0.0, 0.0, -1.0)
	flat_facing = flat_facing.normalized()
	if skill.shape == SkillStats.Shape.LEAP:
		var point: Vector3
		if manual:
			point = CombatRules.aimed_point(origin, aim, skill.attack_range)
		elif target >= 0:
			point = Vector3(targets[target].x, 0.0, targets[target].z)
		else:
			point = Vector3(origin.x, 0.0, origin.z) + flat_facing * skill.fallback_distance
		var move := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
		return move.limit_length(skill.attack_range)
	# DASH: her zaman tam uzunluk.
	var direction := flat_facing
	if manual:
		direction = CombatRules.aim_direction(aim)
	elif target >= 0:
		var to_target := Vector3(targets[target].x - origin.x, 0.0, targets[target].z - origin.z)
		if to_target.length_squared() > 0.0001:
			direction = to_target.normalized()
	return direction * skill.attack_range


## Nişansız (dokunarak) kullanılan sıçrayış ve atılışın elle nişana çevrilmiş
## hali. Oyuncunun cihazı girdiyi gönderirken kendi ekranındaki düşmanlarla
## hesaplar; sunucu da aynı nişanı kullanır. Böylece gecikmede sunucu ile
## istemci farklı düşmana atılıp karakter metrelerce geri çekilmez.
static func auto_aim(skill: SkillStats, origin: Vector3, facing: Vector3,
		targets: Array[Vector3], radii: Array[float]) -> Vector2:
	var move := plan(skill, origin, facing, Vector2.ZERO, targets, radii)
	if skill.attack_range <= 0.0 or move.length_squared() < 0.000001:
		return Vector2.ZERO
	var aim := Vector2(move.x, move.z) / skill.attack_range
	# Çok yakın iniş noktası da elle nişan sayılsın (bkz. CombatRules.is_manual_aim).
	if not CombatRules.is_manual_aim(aim):
		aim = aim.normalized() * MIN_AIM
	return aim.limit_length(1.0)


## Elle nişan sayılan en kısa nişan uzunluğu.
const MIN_AIM: float = 0.06


## Bu tick'te karakter gücün hareketinin içinde mi? Hareket gücün başladığı
## tick'in ertesinde başlar ve `motion_ticks` sürer.
static func is_moving(skill: SkillStats, skill_tick: int, tick: int) -> bool:
	if not skill.moves():
		return false
	var elapsed := tick - skill_tick
	return elapsed >= 1 and elapsed <= skill.motion_ticks


## Atılış boyunca (başladığı tick dahil) Gölge hasar almaz.
static func is_invulnerable(skill: SkillStats, skill_tick: int, tick: int) -> bool:
	if skill.shape != SkillStats.Shape.DASH:
		return false
	var elapsed := tick - skill_tick
	return elapsed >= 0 and elapsed <= skill.motion_ticks


## Hareketin bir tick'lik adımı: toplam yer değiştirme `motion_ticks`'e eşit
## bölünür; engeller içinden geçilmez.
static func step(position: Vector3, move: Vector3, skill: SkillStats, delta: float) -> Vector3:
	var ticks := maxi(1, skill.motion_ticks)
	var length := move.length()
	if length < 0.0001 or delta <= 0.0:
		return position
	var speed := length / (float(ticks) * delta)
	return MovementRules.step(position, Vector2(move.x, move.z) / length, speed, delta,
		ArenaMap.NO_SQUARE_CLAMP)


## Sıçrayışın havadaki yüksekliğinin oranı (0..1): görünüm için.
static func leap_height(skill_tick: int, tick: float, motion_ticks: int) -> float:
	var t := (tick - float(skill_tick)) / float(maxi(1, motion_ticks + 1))
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return 4.0 * t * (1.0 - t)
