class_name StarSparkle
extends Node2D
## Bir arayüz öğesinin (ör. sonuç ekranındaki yıldız) üstünde parıltı:
## `burst()` yerine oturduğu an dışa saçılan pırıltılar, `glinting` açıkken
## yüzeyinde ara sıra yanıp sönen ışıltılar. Dokular Kenney Particle Pack'ten
## (CC0, bkz. assets/LICENSES-CC0.md). "Efektleri azalt" açıksa hiçbiri oynamaz.
##
## Sahibinin (Control) çocuğu olarak eklenir ve onun ortasına yerleşir.

const TWINKLE: Texture2D = preload("res://assets/ui/rewards/sparkle_twinkle.png")
const GLINT: Texture2D = preload("res://assets/ui/rewards/sparkle_glint.png")

## Saçılma ve ışıltıların yayıldığı yarıçap (piksel).
var radius: float = 40.0:
	set(value):
		radius = value
		_shape()

var _burst: CPUParticles2D
var _glint: CPUParticles2D
var _additive: bool = true


## `additive`: koyu zeminde ışık gibi parlar; açık (krem) zeminde kapatılır ki
## pırıltılar renkli görünsün.
func _init(spread: float = 40.0, tint: Color = Color(1.0, 0.95, 0.7), additive: bool = true) -> void:
	z_index = 2
	_additive = additive
	_burst = _emitter(TWINKLE, tint)
	_burst.one_shot = true
	_burst.explosiveness = 0.95
	_burst.amount = 16
	_burst.lifetime = 0.9
	_burst.direction = Vector2.UP
	_burst.spread = 180.0
	_burst.gravity = Vector2(0.0, 160.0)
	_burst.damping_min = 60.0
	_burst.damping_max = 90.0
	_burst.angular_velocity_min = -180.0
	_burst.angular_velocity_max = 180.0
	_burst.scale_amount_min = 0.4
	_burst.scale_amount_max = 0.75

	_glint = _emitter(GLINT, Color(1.0, 1.0, 0.95) if additive else tint)
	_glint.amount = 3
	_glint.lifetime = 1.3
	_glint.randomness = 0.6
	_glint.gravity = Vector2.ZERO
	_glint.scale_amount_min = 0.35
	_glint.scale_amount_max = 0.6
	_glint.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	radius = spread


## Dışa saçılan pırıltılar (yıldız yerine oturduğunda).
func burst() -> void:
	if LocalProfile.reduce_effects:
		return
	_burst.restart()
	_burst.emitting = true


## Yüzeyde ara sıra yanıp sönen ışıltılar.
var glinting: bool = false:
	set(value):
		glinting = value
		_glint.emitting = value and not LocalProfile.reduce_effects


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED:
		var owner_control := get_parent() as Control
		if owner_control != null:
			owner_control.resized.connect(_center)
			_center.call_deferred()


func _center() -> void:
	var owner_control := get_parent() as Control
	if owner_control != null:
		position = owner_control.size * 0.5


func _shape() -> void:
	if _burst == null:
		return
	_burst.initial_velocity_min = radius * 2.6
	_burst.initial_velocity_max = radius * 4.2
	_glint.emission_sphere_radius = radius * 0.55


func _emitter(texture: Texture2D, tint: Color) -> CPUParticles2D:
	var emitter := CPUParticles2D.new()
	emitter.texture = texture
	emitter.emitting = false
	emitter.local_coords = true
	if _additive:
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		emitter.material = additive
	# Önce büyür, sonra söner (yanıp sönme hissi).
	var size := Curve.new()
	size.add_point(Vector2(0.0, 0.0))
	size.add_point(Vector2(0.3, 1.0))
	size.add_point(Vector2(1.0, 0.0))
	emitter.scale_amount_curve = size
	var fade := Gradient.new()
	fade.set_color(0, tint)
	fade.set_color(1, Color(tint, 0.0))
	emitter.color_ramp = fade
	add_child(emitter)
	return emitter
