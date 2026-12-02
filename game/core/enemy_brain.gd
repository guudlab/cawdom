class_name EnemyBrain
extends RefCounted
## Düşmanların karar mantığı (arketipin sayıları EnemyStats ile verilir). Saf fonksiyondur; yalnızca sunucu
## çalıştırır, sonuç istemcilere eşitlenir.
##
## Durumlar: IDLE (hedef yok) -> CHASE (hedefe yürü) -> WINDUP (saldırıya
## hazırlan, yön kilitli; oyuncunun kaçınma fırsatı) -> vuruş -> RECOVER
## (toparlanma; oyuncunun karşı saldırı fırsatı) -> CHASE.

enum State { IDLE, CHASE, WINDUP, RECOVER }


## Bir tick ilerletir. Dönen sözlük: state, state_ticks, position, facing, aim, strike.
## `aim` hazırlık başında kilitlenen nişan noktasıdır. `strike` true ise bu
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
	aim: Vector3 = Vector3.ZERO
) -> Dictionary:
	var result := {
		"state": state,
		"state_ticks": state_ticks + 1,
		"position": position,
		"facing": facing,
		"aim": aim,
		"strike": false,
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
				_enter(result, State.WINDUP)
			else:
				var direction := to_target / distance
				var step_length := minf(stats.speed * delta, distance)
				var next := position + direction * step_length
				next.x = clampf(next.x, -Balance.ARENA_HALF_EXTENT, Balance.ARENA_HALF_EXTENT)
				next.z = clampf(next.z, -Balance.ARENA_HALF_EXTENT, Balance.ARENA_HALF_EXTENT)
				result["position"] = next
				result["facing"] = direction
		State.WINDUP:
			if state_ticks + 1 >= stats.windup_ticks:
				result["strike"] = true
				_enter(result, State.RECOVER)
		State.RECOVER:
			if state_ticks + 1 >= stats.recover_ticks:
				_enter(result, State.CHASE if has_target else State.IDLE)
	return result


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


static func _enter(result: Dictionary, state: int) -> void:
	result["state"] = state
	result["state_ticks"] = 0
