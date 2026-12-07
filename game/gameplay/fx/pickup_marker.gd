class_name PickupMarker
extends Node3D
## Haritadaki güçlendirmeleri çizer (HuntDirector.pickups). Her biri:
##   - havada süzülüp dönen 3D obje (Öfke iksiri, Kalkan rozeti, Dev miğferi,
##     Rüzgâr tılsımı; HUD çipleri hâlâ `badge` resmini kullanır),
##   - yerden yükselen, yukarı doğru silinen yumuşak ışık sütunu,
##   - zeminde türün renginde parıltı ve nabız atan halka,
##   - rozetin çevresinden yukarı uçuşan küçük kıvılcımlar.
## Yalnızca görseldir; etkiyi sunucu verir (bkz. PowerupRules).

## Tür sırasıyla rozet resimleri (PowerupRules.NAMES ile aynı sıra).
const BADGES: Array[String] = ["rage", "shield", "giant", "wind"]
## Tür sırasıyla yerdeki 3D modeller (boyu 1 m, tabanı 0'da).
const MODELS: Array[PackedScene] = [
	preload("res://assets/props/pickups/pickup_rage.glb"),
	preload("res://assets/props/pickups/pickup_shield.glb"),
	preload("res://assets/props/pickups/pickup_giant.glb"),
	preload("res://assets/props/pickups/pickup_wind.glb"),
]
## 3D modelin görünen boyu (metre) ve saniyedeki dönüşü (radyan).
const MODEL_SIZE: float = 1.0
const SPIN: float = 1.8
## Kaybolmadan önceki bu kadar tick'te yanıp söner.
const BLINK_TICKS: int = 150
## Rozetin yerden yüksekliği ve süzülme genliği.
const HOVER: float = 1.25
const BOB: float = 0.12
const BEAM_HEIGHT: float = 2.6

var _orbs: Array[Dictionary] = []
## Önceki karedeki liste: süresi dolmadan kaybolan güçlendirme alınmıştır.
var _last: PackedVector4Array = PackedVector4Array()
var _next_burst: int = 0
## Geliştirme: ekran görüntüsü için oyuncunun çevresine her türden bir tane
## koyar (bkz. `show_preview`, tools/capture.gd --do=..:call:PickupMarker:show_preview).
var _preview: PackedVector4Array = PackedVector4Array()
var _time: float = 0.0
static var _glow_texture: Texture2D
static var _beam_texture: Texture2D


## Türün rozet resmi (yerdeki güçlendirme ve HUD çipi).
static func badge(kind: int) -> Texture2D:
	return load("res://assets/ui/pickups/%s.svg" % BADGES[clampi(kind, 0, BADGES.size() - 1)]) as Texture2D


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for i in PowerupRules.MAX_PICKUPS:
		_orbs.append(_build_orb())


func _build_orb() -> Dictionary:
	var orb := Node3D.new()
	orb.visible = false
	add_child(orb)

	var glow_mat := _additive(_glow())
	var glow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	plane.material = glow_mat
	glow.mesh = plane
	glow.position.y = 0.04
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(glow)

	var ring := GroundFx.node(GroundFx.ring(PowerupRules.PICKUP_RADIUS - 0.16, PowerupRules.PICKUP_RADIUS, Color.WHITE, 0.0, 360.0, 1), 0.06)
	orb.add_child(ring)

	var beam_mat := _additive(_beam())
	var beam := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.2
	cylinder.bottom_radius = 0.5
	cylinder.height = BEAM_HEIGHT
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	cylinder.radial_segments = 20
	cylinder.rings = 1
	cylinder.material = beam_mat
	beam.mesh = cylinder
	beam.position.y = BEAM_HEIGHT * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(beam)

	var sparks := CPUParticles3D.new()
	sparks.amount = 12
	sparks.lifetime = 1.3
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = 0.55
	sparks.emission_ring_inner_radius = 0.3
	sparks.emission_ring_height = 0.0
	sparks.direction = Vector3.UP
	sparks.spread = 12.0
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.3
	sparks.gravity = Vector3.ZERO
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.1
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	sparks.scale_amount_curve = curve
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.11, 0.11)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.albedo_texture = _glow()
	spark_mat.vertex_color_use_as_albedo = true
	spark_mesh.material = spark_mat
	sparks.mesh = spark_mesh
	sparks.position.y = 0.2
	orb.add_child(sparks)

	var token := Node3D.new()
	orb.add_child(token)

	# Alınınca: rozetin yerinde bir anlık renkli patlama (düğüm yerinde kalır).
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = false
	burst.amount = 22
	burst.lifetime = 0.55
	burst.explosiveness = 1.0
	burst.direction = Vector3.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 2.5
	burst.initial_velocity_max = 4.5
	burst.gravity = Vector3(0.0, -4.0, 0.0)
	burst.scale_amount_min = 1.2
	burst.scale_amount_max = 2.0
	burst.scale_amount_curve = curve
	burst.mesh = spark_mesh
	add_child(burst)

	return {"node": orb, "glow": glow_mat, "ring": ring, "beam": beam_mat, "sparks": sparks,
		"token": token, "burst": burst, "kind": -1}


## Saydam, ışığı ekleyen (karanlıkta parlayan) malzeme.
static func _additive(texture: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = texture
	return mat


## Ortası parlak, kenara doğru sönen yuvarlak leke.
static func _glow() -> Texture2D:
	if _glow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 0.9))
		gradient.set_color(1, Color(1, 1, 1, 0.0))
		gradient.add_point(0.35, Color(1, 1, 1, 0.45))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_glow_texture = texture
	return _glow_texture


## Işık sütunu: altta yoğun, yukarı doğru silinir.
static func _beam() -> Texture2D:
	if _beam_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 0.0))
		gradient.set_color(1, Color(1, 1, 1, 0.5))
		gradient.add_point(0.7, Color(1, 1, 1, 0.22))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0.5, 0.0)
		texture.fill_to = Vector2(0.5, 1.0)
		texture.width = 4
		texture.height = 64
		_beam_texture = texture
	return _beam_texture


func _process(delta: float) -> void:
	_time += delta
	var hunt := HuntDirector.current
	var list: PackedVector4Array = hunt.pickups if hunt != null and not DuelDirector.is_on() \
			else PackedVector4Array()
	var tick := NetworkTime.tick
	if not _preview.is_empty():
		list = _preview
	_burst_taken(list, tick)
	for i in _orbs.size():
		var entry := _orbs[i]
		var orb := entry["node"] as Node3D
		var live := i < list.size() and list[i].w > tick
		orb.visible = live
		(entry["sparks"] as CPUParticles3D).emitting = live
		if not live:
			continue
		var p := list[i]
		var kind := clampi(int(p.y), 0, PowerupRules.count() - 1)
		if int(entry["kind"]) != kind:
			_paint(entry, kind)
		var phase := _time + float(i) * 1.3
		orb.position = Vector3(p.x, 0.0, p.z)
		var token := entry["token"] as Node3D
		token.position.y = HOVER - MODEL_SIZE * 0.5 + BOB * sin(phase * 3.0)
		token.rotation.y = phase * SPIN
		var pulse := 1.0 + 0.08 * sin(phase * 4.0)
		(entry["ring"] as Node3D).scale = Vector3(pulse, 1.0, pulse)
		var glow := entry["glow"] as StandardMaterial3D
		glow.albedo_color.a = 0.38 + 0.12 * sin(phase * 4.0)
		# Kaybolmak üzereyken yanıp söner.
		var left := int(p.w) - tick
		orb.visible = left > BLINK_TICKS or int(_time * 6.0) % 2 == 0


## Süresi dolmadan listeden çıkan güçlendirme alınmıştır: yerinde patlama.
func _burst_taken(list: PackedVector4Array, tick: int) -> void:
	for old in _last:
		if old.w <= tick + 2:
			continue
		var still := false
		for p in list:
			if is_equal_approx(p.x, old.x) and is_equal_approx(p.z, old.z):
				still = true
				break
		if still or _orbs.is_empty():
			continue
		var entry := _orbs[_next_burst % _orbs.size()]
		_next_burst += 1
		var burst := entry["burst"] as CPUParticles3D
		burst.color = PowerupRules.COLORS[clampi(int(old.y), 0, PowerupRules.count() - 1)].lightened(0.3)
		burst.position = Vector3(old.x, HOVER, old.z)
		burst.restart()
	_last = list


func _paint(entry: Dictionary, kind: int) -> void:
	entry["kind"] = kind
	var color := PowerupRules.COLORS[kind]
	var token := entry["token"] as Node3D
	for child in token.get_children():
		child.queue_free()
	var model := MODELS[kind].instantiate() as Node3D
	model.scale = Vector3.ONE * MODEL_SIZE
	token.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(entry["glow"] as StandardMaterial3D).albedo_color = Color(color.lightened(0.25), 0.45)
	(entry["beam"] as StandardMaterial3D).albedo_color = color.lightened(0.35)
	var ring := entry["ring"] as MeshInstance3D
	(ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(color, 0.75)
	(entry["sparks"] as CPUParticles3D).color = color.lightened(0.5)


## Geliştirme aracı: yerel oyuncunun çevresine dört tür güçlendirmeyi koyar
## (yalnızca görüntü; sunucu bilmez). Oyunda çağrılmaz.
func show_preview() -> void:
	var center := Vector3.ZERO
	var roster := get_tree().root.find_child("PlayerRoster", true, false) as PlayerRoster
	if roster != null and roster.local_avatar() != null:
		center = roster.local_avatar().position
	_preview = PackedVector4Array()
	for kind in mini(PowerupRules.count(), _orbs.size()):
		var angle := TAU * float(kind) / float(PowerupRules.count()) + 0.4
		_preview.append(Vector4(center.x + cos(angle) * 3.2, kind, center.z + sin(angle) * 2.4,
			NetworkTime.tick + 100000))
