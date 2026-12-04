class_name AdvanceMarker
extends Node3D
## Büyük haritada sıradaki dalganın yerini gösterir: o noktada nabız gibi atan
## altın bir halka ve yerel oyuncunun önünde yolu (köprüleri) gösteren oklar.
## Yalnızca görseldir; dalga, bir oyuncu halkaya varınca başlar (bkz.
## HuntChapters.gate_reached).

const COLOR: Color = Color(1.0, 0.82, 0.3, 0.75)
## Okların oyuncudan uzaklığı ve aralığı (metre).
const ARROW_START: float = 1.3
const ARROW_GAP: float = 0.75
const ARROW_COUNT: int = 3

var _ring: MeshInstance3D
var _arrows: Array[MeshInstance3D] = []
var _ring_radius: float = -1.0
var _time: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_ring = GroundFx.node(null, 0.06)
	add_child(_ring)
	var arrow_mesh := _arrow_mesh()
	for i in ARROW_COUNT:
		var arrow := GroundFx.node(arrow_mesh, 0.2)
		add_child(arrow)
		_arrows.append(arrow)
	visible = false


func _process(delta: float) -> void:
	var hunt := HuntDirector.current
	var show := hunt != null and not DuelDirector.is_on() and hunt.needs_advance()
	visible = show

	if not show:
		return
	_time += delta
	var target := hunt.advance_point()
	var radius := hunt.advance_radius()
	if not is_equal_approx(radius, _ring_radius):
		_ring_radius = radius
		_ring.mesh = GroundFx.ring(radius - 0.35, radius, COLOR)
	_ring.position = Vector3(target.x, 0.06, target.z)
	var pulse := 1.0 + 0.05 * sin(_time * 4.0)
	_ring.scale = Vector3(pulse, 1.0, pulse)
	var avatar := hunt.roster.local_avatar()
	var near := avatar == null or not avatar.is_targetable() \
		or Vector2(avatar.position.x - target.x, avatar.position.z - target.z).length() <= radius
	for i in _arrows.size():
		var arrow := _arrows[i]
		arrow.visible = not near
		if near:
			continue
		# Yön lavın çevresinden (köprüye) dolanır; düşmanların yürüdüğü yol gibi.
		var direction := ArenaMap.steer(avatar.position, target - avatar.position, Balance.PLAYER_RADIUS)
		if direction.length_squared() < 0.0001:
			arrow.visible = false
			continue
		var wave_offset := fmod(_time * 1.6 + float(i) * 0.33, 1.0) * ARROW_GAP
		var at := avatar.position + direction * (ARROW_START + float(i) * ARROW_GAP + wave_offset)
		arrow.position = Vector3(at.x, 0.2, at.z)
		arrow.rotation.y = atan2(-direction.x, -direction.z)
		var fade := 1.0 - absf(float(i) - 1.0) * 0.25
		arrow.transparency = 1.0 - fade


## -Z yönünü gösteren düz ok başı (V biçimi).
static func _arrow_mesh() -> ArrayMesh:
	var v := PackedVector3Array([
		Vector3(0.0, 0.0, -0.42), Vector3(-0.42, 0.0, 0.1), Vector3(-0.24, 0.0, 0.18),
		Vector3(0.0, 0.0, -0.42), Vector3(-0.24, 0.0, 0.18), Vector3(0.0, 0.0, -0.14),
		Vector3(0.0, 0.0, -0.42), Vector3(0.0, 0.0, -0.14), Vector3(0.24, 0.0, 0.18),
		Vector3(0.0, 0.0, -0.42), Vector3(0.24, 0.0, 0.18), Vector3(0.42, 0.0, 0.1),
	])
	return GroundFx._mesh(v, COLOR, 2)
