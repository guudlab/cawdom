class_name ButtonFace
extends ColorRect
## Bir düğmenin arkasında duran, gövdesini çizen katman (bkz. ButtonSkin).
## Düğmeye çocuk olarak eklenir; düğmenin boyutunu, basılı ve devre dışı
## durumunu kendisi izler.
##
## Kullanım: `ButtonFace.attach(button, ButtonSkin.Role.PRIMARY)`.

var role: ButtonSkin.Role = ButtonSkin.Role.NEUTRAL:
	set(value):
		role = value
		ButtonSkin.paint(_material, role)

var _material: ShaderMaterial = ButtonSkin.material()
var _button: BaseButton


## Düğmeye gövde ekler; zaten varsa rolünü değiştirir.
static func attach(button: BaseButton, button_role: ButtonSkin.Role) -> ButtonFace:
	var face := button.get_node_or_null(^"Face") as ButtonFace
	if face == null:
		face = ButtonFace.new()
		face.name = "Face"
		button.add_child(face)
		button.move_child(face, 0)
	face.role = button_role
	return face


## Rolün renkleri yerine özel renk verir (ör. lobideki renkli menü karoları).
## Rol yine geçerli kalır; yazı rengi ondan gelir.
func set_colors(top: Color, bottom: Color, lip: Color) -> void:
	_material.set_shader_parameter(&"face_top", top)
	_material.set_shader_parameter(&"face_bottom", bottom)
	_material.set_shader_parameter(&"face_deep", bottom.darkened(0.3))
	_material.set_shader_parameter(&"lip_color", lip)


func _init() -> void:
	material = _material
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ButtonSkin.paint(_material, role)


func _enter_tree() -> void:
	_button = get_parent() as BaseButton
	if _button == null:
		return
	if not _button.resized.is_connected(_fit):
		_button.resized.connect(_fit)
		# Düğme basılınca, bırakılınca ve devre dışı kalınca kendini yeniden çizer.
		_button.draw.connect(_sync)
		_button.button_down.connect(_sync)
		_button.button_up.connect(_sync)
	_fit()


func _fit() -> void:
	position = -Vector2.ONE * ButtonSkin.PAD
	size = _button.size + Vector2.ONE * ButtonSkin.PAD * 2.0
	_sync()


func _sync() -> void:
	var mode := _button.get_draw_mode()
	var down := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
	ButtonSkin.pose(_material, _button.size, down, _button.disabled)
