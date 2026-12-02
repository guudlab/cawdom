extends Node3D
## Faz 0 gri kutu arenası: kamera yerel oyuncuyu sabit açıyla üstten izler.

const CAMERA_OFFSET: Vector3 = Vector3(0.0, 22.0, 15.0)
const CAMERA_FOLLOW_SPEED: float = 8.0

@onready var camera: Camera3D = $Camera
@onready var spawner: PlayerSpawner = $PlayerSpawner

var _focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	camera.look_at_from_position(CAMERA_OFFSET, Vector3.ZERO, Vector3.UP)


func _process(delta: float) -> void:
	var avatar := spawner.local_avatar()
	var target := avatar.position if avatar != null else Vector3.ZERO
	_focus = _focus.lerp(target, clampf(CAMERA_FOLLOW_SPEED * delta, 0.0, 1.0))
	camera.look_at_from_position(_focus + CAMERA_OFFSET, _focus, Vector3.UP)
