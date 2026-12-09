class_name ShowdownMarker
extends Node3D
## Kuzgun Kapışı'nın haritadaki görselleri: daralan zehirli alan (dışı yeşil
## sis, sınırı parlayan bir duvar) ve yerdeki Güç Tüyleri (süzülen tüy, birden
## çoksa adet). Yalnızca görseldir; değerler ShowdownDirector'dan eşitlenir.

const FEATHER: Texture2D = preload("res://assets/ui/rewards/reward_feather.png")
const OUTER: float = 90.0
const STEPS: int = 96
const FEATHER_POOL: int = 40

var _fog: MeshInstance3D
var _wall: MeshInstance3D
var _wall_mesh: CylinderMesh
var _shown_radius: float = -1.0
var _feathers: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_fog = MeshInstance3D.new()
	_fog.name = "ZoneFog"
	var fog_mat := StandardMaterial3D.new()
	fog_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fog_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fog_mat.albedo_color = Color(0.36, 0.85, 0.3, 0.42)
	_fog.material_override = fog_mat
	_fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog.position.y = 0.12
	add_child(_fog)
	_wall = MeshInstance3D.new()
	_wall.name = "ZoneWall"
	_wall_mesh = CylinderMesh.new()
	_wall_mesh.height = 2.4
	_wall_mesh.cap_top = false
	_wall_mesh.cap_bottom = false
	_wall_mesh.radial_segments = STEPS
	_wall.mesh = _wall_mesh
	var wall_mat := StandardMaterial3D.new()
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall_mat.albedo_color = Color(0.55, 1.0, 0.4, 0.35)
	_wall.material_override = wall_mat
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.position.y = 1.2
	add_child(_wall)
	for i in FEATHER_POOL:
		_feathers.append(_make_feather())
	_set_visible(false)


func _make_feather() -> Node3D:
	var root := Node3D.new()
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55
	disc.bottom_radius = 0.55
	disc.height = 0.02
	glow.mesh = disc
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.albedo_color = Color(0.45, 0.75, 1.0, 0.4)
	glow.material_override = glow_mat
	glow.position.y = 0.05
	root.add_child(glow)
	var icon := Sprite3D.new()
	icon.name = "Icon"
	icon.texture = FEATHER
	icon.pixel_size = 0.0042
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.position.y = 0.9
	root.add_child(icon)
	var count := Label3D.new()
	count.name = "Count"
	count.font = Ui.FONT_DISPLAY
	count.font_size = 54
	count.outline_size = 16
	count.modulate = Color("bfe4ff")
	count.outline_modulate = Ui.NIGHT
	count.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	count.no_depth_test = true
	count.pixel_size = 0.006
	count.position = Vector3(0.38, 1.25, 0.0)
	root.add_child(count)
	root.visible = false
	add_child(root)
	return root


func _set_visible(on: bool) -> void:
	_fog.visible = on
	_wall.visible = on
	if not on:
		for f in _feathers:
			f.visible = false


func _process(delta: float) -> void:
	var show := ShowdownDirector.current
	var on := show != null and ShowdownDirector.is_on() and Session.is_active()
	_set_visible(on)
	if not on:
		_shown_radius = -1.0
		return
	_time += delta
	var radius := show.zone_radius
	if absf(radius - _shown_radius) > 0.02:
		_shown_radius = radius
		_fog.mesh = _annulus(radius, OUTER)
		_wall_mesh.top_radius = radius
		_wall_mesh.bottom_radius = radius
	# Sınır daralırken nabız gibi parlar.
	var pulse := 0.3 + 0.12 * sin(_time * 4.0)
	(_wall.material_override as StandardMaterial3D).albedo_color.a = pulse
	var list := show.feathers
	for i in _feathers.size():
		var node := _feathers[i]
		if i >= list.size():
			node.visible = false
			continue
		var f := list[i]
		node.visible = true
		node.position = Vector3(f.x, 0.0, f.z)
		var icon := node.get_node("Icon") as Sprite3D
		icon.position.y = 0.9 + sin(_time * 3.0 + f.w) * 0.12
		var count := node.get_node("Count") as Label3D
		count.text = "x%d" % int(f.y) if int(f.y) > 1 else ""


## İçi boş halka: `inner` yarıçaptan `outer`a kadar.
static func _annulus(inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	inner = maxf(inner, 0.01)
	for i in STEPS:
		var a0 := TAU * float(i) / float(STEPS)
		var a1 := TAU * float(i + 1) / float(STEPS)
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		st.add_vertex(p0 * inner)
		st.add_vertex(p0 * outer)
		st.add_vertex(p1 * inner)
		st.add_vertex(p1 * inner)
		st.add_vertex(p0 * outer)
		st.add_vertex(p1 * outer)
	return st.commit()
