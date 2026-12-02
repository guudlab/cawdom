class_name BotInputSource
extends InputSource
## Otomatik test için deterministik bot: bir hedefe yürür, saldırır, sonra
## daire çizer ve durur. Yalnızca ağ doğrulama testlerinde kullanılır.

const APPROACH_SECONDS: float = 5.0
const CIRCLE_SECONDS: float = 3.0
const STOP_DISTANCE: float = 1.6

var _avatar: Node3D
var _target: Vector3
var _started_msec: int = -1


func _init(avatar: Node3D, target: Vector3) -> void:
	_avatar = avatar
	_target = target


func _elapsed() -> float:
	if _started_msec < 0:
		_started_msec = Time.get_ticks_msec()
	return (Time.get_ticks_msec() - _started_msec) / 1000.0


func get_movement() -> Vector2:
	var t := _elapsed()
	if t < APPROACH_SECONDS:
		var to_target := _target - _avatar.position
		var flat := Vector2(to_target.x, to_target.z)
		if flat.length() <= STOP_DISTANCE:
			# Hedefe dönük kalmak için çok küçük bir girdi yerine dur; yön korunur.
			return Vector2.ZERO
		return flat.normalized()
	if t < APPROACH_SECONDS + CIRCLE_SECONDS:
		var angle := (t - APPROACH_SECONDS) * 2.0
		return Vector2(cos(angle), sin(angle))
	return Vector2.ZERO


func get_attack() -> bool:
	if _elapsed() >= APPROACH_SECONDS:
		return false
	var to_target := _target - _avatar.position
	return Vector2(to_target.x, to_target.z).length() <= STOP_DISTANCE + 0.2
