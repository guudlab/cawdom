class_name StatusFx
extends Node3D
## Düşmanın ayağının altında durum etkisini gösteren halka: yanarken turuncu ve
## titrek, üşürken buz mavisi. Yalnızca görseldir; eşitlenen `status_flags`
## değerini okur. Ekransız süreçte kurulmaz.

const BURN: Color = Color(1.0, 0.5, 0.12)
const CHILL: Color = Color(0.6, 0.9, 1.0)

var enemy: Enemy

var _ring: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	var r := enemy.radius()
	_ring = GroundFx.node(GroundFx.ring(r + 0.05, r + 0.28, Color.WHITE, 0.0, 360.0, 3), 0.05)
	_mat = _ring.mesh.surface_get_material(0) as StandardMaterial3D
	_ring.visible = false
	add_child(_ring)


func _process(_delta: float) -> void:
	var flags := enemy.status_flags if enemy.is_targetable() else 0
	_ring.visible = flags != 0
	if not _ring.visible:
		return
	var now := float(Time.get_ticks_msec()) * 0.001
	var burning := flags & Element.FLAG_BURNING != 0
	var chilled := flags & Element.FLAG_CHILLED != 0
	var color := BURN if burning else CHILL
	if burning and chilled:
		# İkisi birden: renkler sırayla yanıp söner.
		color = BURN if int(now * 3.0) % 2 == 0 else CHILL
	var flicker := 0.75 + 0.25 * sin(now * (18.0 if burning else 5.0))
	_mat.albedo_color = Color(color, 0.85 * flicker)
