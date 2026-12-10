extends Node3D
## Arena sahnesi: kamera yerel oyuncuyu sabit açıyla üstten izler.

## Kameranın oyuncuya göre konumu. Açı aynı kalır; uzaklık, karakterlerin ekranda
## ne kadar büyük göründüğünü belirler.
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 13.4, 10.5)
const CAMERA_FOLLOW_SPEED: float = 8.0

@onready var camera: Camera3D = $Camera
@onready var roster: PlayerRoster = $PlayerRoster
@onready var touch_controls: TouchControls = $HUD/TouchControls

var _focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	roster.input_source_factory = _make_input_source
	camera.look_at_from_position(CAMERA_OFFSET, Vector3.ZERO, Vector3.UP)


func _process(delta: float) -> void:
	var avatar := roster.local_avatar()
	var target := avatar.position if avatar != null else Vector3.ZERO
	_focus = _focus.lerp(target, clampf(CAMERA_FOLLOW_SPEED * delta, 0.0, 1.0))
	camera.look_at_from_position(_focus + CAMERA_OFFSET, _focus, Vector3.UP)
	# Efektlerin istediği hafif sarsıntı (yalnızca görüntü; takip noktası kaymaz).
	camera.position += CameraShake.offset(delta)
	touch_controls.skill_cooldown = avatar.skill_cooldown_ratio() if avatar != null else 0.0
	touch_controls.dodge_cooldown = avatar.dodge_cooldown_ratio() if avatar != null else 0.0
	if avatar != null:
		touch_controls.hero = avatar.hero


## Yerel oyuncunun girdi kaynağı: test botu, ya da klavye ile (varsa)
## dokunmatik kontrollerin birleşimi.
func _make_input_source(avatar: Player) -> InputSource:
	if LaunchOptions.hunt_bot:
		if Session.showdown:
			# Test: kapışmada iyi oynayan bir oyuncuyu taklit eder (denge ölçümü).
			return ShowdownBotInputSource.new(avatar, get_tree(), randi(), true)
		return HuntBotInputSource.new(avatar, get_tree())
	if LaunchOptions.bot:
		var dummies: Array[Node3D] = []
		for node in get_tree().get_nodes_in_group(&"enemies"):
			if node is TrainingDummy:
				dummies.append(node as Node3D)
		var target := Vector3.ZERO
		if not dummies.is_empty():
			target = dummies[avatar.peer_id % dummies.size()].position
		return BotInputSource.new(avatar, target)
	var sources: Array[InputSource] = [KeyboardInputSource.new()]
	# Dokunmatik kontrollerin görünürlüğünü arayüz (GameUi) yönetir; gizliyken
	# kendi girdisini sıfırlar.
	if LaunchOptions.wants_touch_controls():
		sources.append(TouchInputSource.new(touch_controls))
	return CompositeInputSource.new(sources)
