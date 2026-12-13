class_name CrowPet
extends Node3D
## Karga Yoldaş'ın görünüşü: basit şekillerden kurulmuş küçük, taçlı bir karga
## (model dosyası yok; renkler data/pets.json'dan). Sahibinin omzunun
## arkasında uçar, kanat çırpar; altın toplanınca oraya süzülüp geri döner.
## Yalnızca görseldir, oyun kuralı içermez.

const FOLLOW_OFFSET: Vector3 = Vector3(-0.95, 1.7, 0.6)
const FOLLOW_SPEED: float = 6.0
const FLY_SPEED: float = 16.0
const SCALE: float = 1.05

## Sahibi (Player); tür yazılmaz ki araçlar (tools/render_pets.gd) ağ
## sınıflarını yüklemeden kargayı çizebilsin.
var owner_player: Node3D
var skin_id: String = ""

var _body: MeshInstance3D
var _wings: Array[Node3D] = []
var _materials: Dictionary = {}
var _time: float = 0.0
## Toplanacak altına uçuş: hedef nokta ve kalan bekleme.
var _target: Vector3 = Vector3.ZERO
var _fetching: bool = false
var _linger: float = 0.0


func _init() -> void:
	scale = Vector3.ONE * SCALE
	_build()


func _material(part: String) -> StandardMaterial3D:
	if not _materials.has(part):
		var material := StandardMaterial3D.new()
		material.roughness = 0.75
		_materials[part] = material
	return _materials[part]


func _part(mesh: Mesh, part: String, at: Vector3, size: Vector3 = Vector3.ONE, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(part)
	node.position = at
	node.scale = size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _build() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_body = _part(sphere, "body", Vector3.ZERO, Vector3(0.5, 0.44, 0.62))
	_part(sphere, "body", Vector3(0, 0.22, -0.3), Vector3(0.36, 0.36, 0.36))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 8
	var beak := _part(cone, "beak", Vector3(0, 0.2, -0.56), Vector3(0.13, 0.26, 0.13))
	beak.rotation_degrees = Vector3(-90, 0, 0)
	_part(sphere, "eye", Vector3(0.11, 0.29, -0.43), Vector3(0.09, 0.09, 0.09))
	_part(sphere, "eye", Vector3(-0.11, 0.29, -0.43), Vector3(0.09, 0.09, 0.09))
	_part(sphere, "pupil", Vector3(0.125, 0.29, -0.465), Vector3(0.045, 0.05, 0.045))
	_part(sphere, "pupil", Vector3(-0.125, 0.29, -0.465), Vector3(0.045, 0.05, 0.045))
	var tail := _part(BoxMesh.new(), "wing", Vector3(0, 0.02, 0.38), Vector3(0.26, 0.05, 0.3))
	tail.rotation_degrees = Vector3(-18, 0, 0)
	# Taç: halka ve üç diş.
	var ring := CylinderMesh.new()
	ring.top_radius = 0.5
	ring.bottom_radius = 0.5
	ring.height = 1.0
	ring.radial_segments = 10
	_part(ring, "crown", Vector3(0, 0.42, -0.3), Vector3(0.24, 0.06, 0.24))
	for i in 3:
		var angle := -0.7 + 0.7 * i
		_part(cone, "crown", Vector3(sin(angle) * 0.1, 0.51, -0.3 - cos(angle) * 0.02), Vector3(0.07, 0.14, 0.07))
	# Kanatlar omuzdan döner.
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.2 * side, 0.08, -0.02)
		add_child(pivot)
		var wing := _part(sphere, "wing", Vector3(0.22 * side, 0, 0.06), Vector3(0.48, 0.07, 0.3), pivot)
		wing.rotation_degrees = Vector3(0, 0, -6 * side)
		_wings.append(pivot)


## Görünüşü uygular (bkz. PetRules).
func set_skin(id: String) -> void:
	if id == skin_id:
		return
	skin_id = id
	_material("body").albedo_color = PetRules.color(id, "body")
	_material("wing").albedo_color = PetRules.color(id, "wing")
	_material("beak").albedo_color = PetRules.color(id, "beak")
	_material("crown").albedo_color = PetRules.color(id, "crown")
	_material("crown").metallic = 0.4
	_material("eye").albedo_color = Color("fff8e8")
	_material("pupil").albedo_color = Color("1a1426")


## Kanatları verilen açıya (radyan) getirir. Sahibi olmayan, sahne süsü
## kargalar (ör. giriş ekranındaki kamp) kanatlarını bununla çırpar.
func set_flap(angle: float) -> void:
	for i in _wings.size():
		_wings[i].rotation.z = angle * (1.0 if i == 0 else -1.0)


## Altın toplanınca oraya süzülür.
func fetch(at: Vector3) -> void:
	_target = Vector3(at.x, 0.55, at.z)
	_fetching = true
	_linger = 0.25


func _process(delta: float) -> void:
	if owner_player == null:
		return
	# Sahibi çalıda gizliyse karga da görünmez (bkz. Player.bush_view).
	visible = int(owner_player.get("bush_view")) != Player.BushView.HIDDEN
	_time += delta
	var goal := owner_player.global_position + FOLLOW_OFFSET + Vector3(0, sin(_time * 2.6) * 0.12, 0)
	if _fetching:
		goal = _target
		if global_position.distance_to(_target) < 0.35:
			_linger -= delta
			if _linger <= 0.0:
				_fetching = false
	var step := goal - global_position
	if step.length() > 14.0:
		global_position = goal
	elif _fetching:
		global_position = global_position.move_toward(goal, FLY_SPEED * delta)
	else:
		global_position += step * minf(1.0, delta * FOLLOW_SPEED * 0.5)
	# Gittiği yöne (ya da sahibinin baktığı yöne) döner.
	var look := Vector3(step.x, 0, step.z)
	if look.length() < 0.2:
		look = owner_player.get("facing")
	if look.length() > 0.01:
		var yaw := atan2(-look.x, -look.z)
		rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 8.0))
	var flap := sin(_time * (22.0 if _fetching or step.length() > 1.0 else 11.0)) * 0.55
	for i in _wings.size():
		_wings[i].rotation.z = flap * (1.0 if i == 0 else -1.0)
