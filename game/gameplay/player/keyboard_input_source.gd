class_name KeyboardInputSource
extends InputSource
## Klavye girdisi (masaüstünde geliştirme için). WASD veya ok tuşları ile
## hareket, boşluk veya J ile saldırı, Shift veya K ile kaçınma, E veya L ile yetenek.
##
## PLACEHOLDER: Mobil dokunmatik joystick Faz 1'de ayrı bir InputSource olarak
## eklenecek.

const ACTIONS: Dictionary = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"attack": [KEY_SPACE, KEY_J],
	&"dodge": [KEY_SHIFT, KEY_K],
	&"skill": [KEY_E, KEY_L],
}


func _init() -> void:
	ensure_actions()


## Girdi eylemlerini kodla tanımlar; project.godot içinde elle düzenlenmesi zor
## olan girdi haritasına ihtiyaç bırakmaz.
static func ensure_actions() -> void:
	for action: StringName in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: Key in ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)


func get_movement() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func get_attack() -> bool:
	return Input.is_action_pressed(&"attack")


func get_dodge() -> bool:
	return Input.is_action_pressed(&"dodge")


func get_skill() -> bool:
	return Input.is_action_pressed(&"skill")
