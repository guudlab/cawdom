class_name PickupMarker
extends Node3D
## Haritadaki güçlendirme kürelerini çizer (HuntDirector.pickups): havada
## süzülüp dönen renkli küre, içinde türün simgesi ve yerde parlayan halka.
## Yalnızca görseldir; etkiyi sunucu verir (bkz. PowerupRules).

const GLYPHS: Array[String] = ["⚔", "◆", "▲", "»"]
## Kaybolmadan önceki bu kadar tick'te yanıp söner.
const BLINK_TICKS: int = 150

var _orbs: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for i in PowerupRules.MAX_PICKUPS:
		var orb := Node3D.new()
		orb.visible = false
		var sphere := MeshInstance3D.new()
		sphere.name = "Sphere"
		var mesh := SphereMesh.new()
		mesh.radius = 0.38
		mesh.height = 0.76
		mesh.radial_segments = 16
		mesh.rings = 8
		var mat := StandardMaterial3D.new()
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.4
		mat.roughness = 0.25
		mesh.material = mat
		sphere.mesh = mesh
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.add_child(sphere)
		var label := Label3D.new()
		label.name = "Glyph"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 64
		label.outline_size = 12
		label.pixel_size = 0.006
		orb.add_child(label)
		var ring := GroundFx.node(GroundFx.ring(0.62, PowerupRules.PICKUP_RADIUS, Color.WHITE, 0.0, 360.0, 1), 0.06)
		ring.name = "Ring"
		orb.add_child(ring)
		add_child(orb)
		_orbs.append(orb)


func _process(delta: float) -> void:
	_time += delta
	var hunt := HuntDirector.current
	var list: PackedVector4Array = hunt.pickups if hunt != null and not DuelDirector.is_on() \
			else PackedVector4Array()
	var tick := NetworkTime.tick
	for i in _orbs.size():
		var orb := _orbs[i]
		var live := i < list.size() and list[i].w > tick
		orb.visible = live
		if not live:
			continue
		var p := list[i]
		var kind := clampi(int(p.y), 0, PowerupRules.count() - 1)
		var color := PowerupRules.COLORS[kind]
		var sphere := orb.get_node("Sphere") as MeshInstance3D
		var mat := (sphere.mesh as SphereMesh).material as StandardMaterial3D
		if mat.albedo_color != color:
			mat.albedo_color = color
			mat.emission = color
			var label := orb.get_node("Glyph") as Label3D
			label.text = GLYPHS[kind]
			label.outline_modulate = color.darkened(0.5)
			var ring := orb.get_node("Ring") as MeshInstance3D
			(ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(color, 0.7)
		var bob := 0.12 * sin(_time * 3.0 + float(i))
		orb.position = Vector3(p.x, 0.0, p.z)
		sphere.position.y = 0.9 + bob
		sphere.rotation.y = _time * 1.6
		(orb.get_node("Glyph") as Node3D).position.y = 0.9 + bob
		var pulse := 1.0 + 0.08 * sin(_time * 4.0)
		(orb.get_node("Ring") as Node3D).scale = Vector3(pulse, 1.0, pulse)
		# Kaybolmak üzereyken yanıp söner.
		var left := int(p.w) - tick
		orb.visible = left > BLINK_TICKS or int(_time * 6.0) % 2 == 0
