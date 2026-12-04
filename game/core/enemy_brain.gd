class_name EnemyBrain
extends RefCounted
## Düşmanların karar mantığı (arketipin sayıları EnemyStats ile verilir). Saf fonksiyondur; yalnızca sunucu
## çalıştırır, sonuç istemcilere eşitlenir.
##
## Durumlar: IDLE (hedef yok) -> CHASE (hedefe yürü) -> WINDUP (saldırıya
## hazırlan, yön kilitli; oyuncunun kaçınma fırsatı) -> vuruş -> RECOVER
## (toparlanma; oyuncunun karşı saldırı fırsatı) -> CHASE.

enum State { IDLE, CHASE, WINDUP, RECOVER }


## Bir tick ilerletir. Dönen sözlük: state, state_ticks, position, facing, aim,
## strike ve dash_to (dalış saldırısında vuruşla birlikte varılacak nokta; yoksa
## şimdiki konum).
## `aim` hazırlık başında kilitlenen nişan noktasıdır. `speed_scale` yürüme
## hızının çarpanıdır (ör. üşüme). `strike` true ise bu
## tick'te vuruş yapılmıştır.
static func step(
	state: int,
	state_ticks: int,
	position: Vector3,
	facing: Vector3,
	has_target: bool,
	target: Vector3,
	delta: float,
	stats: EnemyStats,
	aim: Vector3 = Vector3.ZERO,
	speed_scale: float = 1.0
) -> Dictionary:
	var result := {
		"state": state,
		"state_ticks": state_ticks + 1,
		"position": position,
		"facing": facing,
		"aim": aim,
		"strike": false,
		"dash_to": position,
	}
	var to_target := Vector3(target.x - position.x, 0.0, target.z - position.z)
	var distance := to_target.length()

	match state:
		State.IDLE:
			if has_target:
				_enter(result, State.CHASE)
		State.CHASE:
			if not has_target:
				_enter(result, State.IDLE)
			elif distance <= stats.attack_range:
				if distance > 0.001:
					result["facing"] = to_target / distance
				result["aim"] = Vector3(target.x, 0.0, target.z)
				if stats.centered or stats.shape == EnemyStats.Shape.SUMMON:
					# Patlama ve çağırma düşmanın kendi çevresindedir.
					result["aim"] = Vector3(position.x, 0.0, position.z)
				_enter(result, State.WINDUP)
			else:
				# Önünde engel varsa çevresinden dolanır.
				var direction := ArenaMap.steer(position, to_target / distance, stats.radius)
				var step_length := minf(stats.speed * speed_scale * delta, distance)
				result["position"] = ArenaMap.resolve(position + direction * step_length, stats.radius)
				result["facing"] = direction
		State.WINDUP:
			if state_ticks + 1 >= stats.windup_ticks:
				result["strike"] = true
				if stats.dash:
					result["dash_to"] = dash_end(position, facing, stats)
				_enter(result, State.RECOVER)
		State.RECOVER:
			if state_ticks + 1 >= stats.recover_ticks:
				_enter(result, State.CHASE if has_target else State.IDLE)
	return result


## Dalışın varış noktası: şeridin ucu, haritanın içinde ve engellerin dışında.
static func dash_end(position: Vector3, facing: Vector3, stats: EnemyStats) -> Vector3:
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() < 0.0001:
		return position
	return ArenaMap.resolve(position + flat.normalized() * stats.strike_range, stats.radius)


## En yakın hedefin dizini; hedef yoksa -1.
static func pick_target(position: Vector3, candidates: Array[Vector3]) -> int:
	var best := -1
	var best_distance := INF
	for i in candidates.size():
		var d := position.distance_squared_to(candidates[i])
		if d < best_distance:
			best_distance = d
			best = i
	return best


## Ayrışma (separation): düşmanı, üst üste bindiği diğer düşmanlardan uzağa
## iter. Her çift örtüşmenin yarısı kadar itilir; sonuç harita içinde kalır.
static func separate(
	position: Vector3,
	radius: float,
	other_positions: Array[Vector3],
	other_radii: Array[float]
) -> Vector3:
	var push := Vector3.ZERO
	for i in other_positions.size():
		var away := Vector3(position.x - other_positions[i].x, 0.0, position.z - other_positions[i].z)
		var reach := radius + other_radii[i]
		var distance := away.length()
		if distance >= reach:
			continue
		# Tam üst üsteyse sıraya göre belirli (deterministik) bir yöne itilir.
		var direction := away / distance if distance >= 0.0001 \
				else Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, 2.399963 * float(i + 1))
		push += direction * (reach - distance) * 0.5
	if push == Vector3.ZERO:
		return position
	return ArenaMap.resolve(position + push, radius)


static func _enter(result: Dictionary, state: int) -> void:
	result["state"] = state
	result["state_ticks"] = 0
