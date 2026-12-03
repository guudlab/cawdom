class_name StaffGlow
extends BoneAttachment3D
## Büyücü asasının ucundaki küre: saldırıda kısa, özel güçte (Meteor) uzun ve
## güçlü parlar. Yalnızca görseldir.
##
## Asa modelin bir parçasıdır (ayrı kemiği yok); küre sağ elin kemiğine bağlanır
## ve elin dinlenme duruşuna göre asanın ucuna konur. Konum hero_mage.glb'nin
## ağından ölçüldü; model değişirse TIP_OFFSET güncellenmeli.

const HAND_BONE: String = "mixamorig_RightHand"
## Asanın ucu, sağ el kemiğinin uzayında (model ölçeğinde).
const TIP_OFFSET: Vector3 = Vector3(0.027, 0.261, 0.311)
const ATTACK_COLOR: Color = Color(1.0, 0.72, 0.25)
const SKILL_COLOR: Color = Color(1.0, 0.42, 0.12)

var _orb: MeshInstance3D
var _material: StandardMaterial3D
var _light: OmniLight3D
var _left: float = 0.0
var _total: float = 0.0
var _strength: float = 0.0


## Modelin iskeletine asa parlamasını ekler; iskelet ya da el kemiği yoksa null.
static func attach(skeleton: Skeleton3D) -> StaffGlow:
	if skeleton == null or skeleton.find_bone(HAND_BONE) < 0:
		return null
	var glow := StaffGlow.new()
	glow.bone_name = HAND_BONE
	skeleton.add_child(glow)
	return glow


func _ready() -> void:
	var tip := Node3D.new()
	tip.position = TIP_OFFSET
	add_child(tip)
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_material.no_depth_test = false
	sphere.material = _material
	_orb = MeshInstance3D.new()
	_orb.mesh = sphere
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.visible = false
	tip.add_child(_orb)
	_light = OmniLight3D.new()
	_light.omni_range = 2.5
	_light.light_energy = 0.0
	_light.visible = false
	tip.add_child(_light)


## Normal saldırı: kısa parlama.
func flash_attack() -> void:
	_start(0.28, 0.8, ATTACK_COLOR)


## Özel güç: büyüyüp uzun süren güçlü parlama.
func flash_skill() -> void:
	_start(0.75, 1.6, SKILL_COLOR)


func _start(seconds: float, strength: float, color: Color) -> void:
	_total = seconds
	_left = seconds
	_strength = strength
	_light.light_color = color
	_material.albedo_color = color


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	var t := 1.0 - _left / _total
	# Hızlı yükselir, yavaş söner.
	var k := (t / 0.2) if t < 0.2 else (1.0 - (t - 0.2) / 0.8)
	k = clampf(k, 0.0, 1.0) * _strength
	_orb.visible = k > 0.01
	_light.visible = _orb.visible
	_orb.scale = Vector3.ONE * (0.8 + k * 1.1)
	_material.albedo_color.a = clampf(0.35 + k * 0.5, 0.0, 1.0)
	_light.light_energy = k * 2.5
