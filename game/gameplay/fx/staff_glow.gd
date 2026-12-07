class_name StaffGlow
extends Node3D
## Büyücü asasının ucundaki küre: saldırıda kısa, özel güçte (Meteor) uzun ve
## güçlü parlar. Yalnızca görseldir.
##
## Asa, modelde el kemiğine bağlı ayrı bir ağdır (adı "_Silah" ile biter, bkz.
## WeaponLook). Silahlar tutuş noktası kökende, ucu Godot'ta -Z yönünde (Blender'da
## +Y) hazırlandı; küre ağın sınır kutusunun o ucuna konur. Ekipmanla silah
## değişse de uca oturur.

const ATTACK_COLOR: Color = Color(1.0, 0.72, 0.25)
const SKILL_COLOR: Color = Color(1.0, 0.42, 0.12)

var _orb: MeshInstance3D
var _material: StandardMaterial3D
var _light: OmniLight3D
var _left: float = 0.0
var _total: float = 0.0
var _strength: float = 0.0
var _weapon: MeshInstance3D


## Modelin elindeki silaha parlamayı ekler; silah yoksa null.
static func attach(model: Node) -> StaffGlow:
	var weapon := WeaponLook.weapon_node(model)
	if weapon == null:
		return null
	var glow := StaffGlow.new()
	glow._weapon = weapon
	weapon.add_child(glow)
	glow.fit_to_weapon()
	return glow


## Küreyi silahın ucuna taşır (silah değiştiğinde de çağrılır).
func fit_to_weapon() -> void:
	if _weapon != null and _weapon.mesh != null:
		position = Vector3(0.0, 0.0, _weapon.mesh.get_aabb().position.z + 0.04)


func _ready() -> void:
	var tip := self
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
