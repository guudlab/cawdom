class_name TouchInputSource
extends InputSource
## Dokunmatik kontrollerden okuyan girdi kaynağı.

var _controls: TouchControls


func _init(controls: TouchControls) -> void:
	_controls = controls


func get_movement() -> Vector2:
	return _controls.movement if is_instance_valid(_controls) else Vector2.ZERO


## Saldırı parmak bırakılınca bir kez atılır; basılı tutmak art arda vurmaz.
func get_attack() -> bool:
	return is_instance_valid(_controls) and _controls.take_attack()


func get_dodge() -> bool:
	return is_instance_valid(_controls) and _controls.dodge_pressed


func get_skill() -> bool:
	return is_instance_valid(_controls) and _controls.take_skill()


func get_aim() -> Vector2:
	return _controls.current_aim() if is_instance_valid(_controls) else Vector2.ZERO


func preview_kind() -> int:
	return _controls.preview_kind() if is_instance_valid(_controls) else Preview.NONE


func preview_aim() -> Vector2:
	return _controls.preview_aim() if is_instance_valid(_controls) else Vector2.ZERO
