class_name UiModal
extends Control
## Ekranı karartıp ortasında bir pencere gösteren katman (ayarlar, kahraman
## seçimi, odaya katılma). Karanlık alana ya da çarpıya dokununca kapanır.
##
## Açılırken kararma belirir ve pencere hafifçe büyüyerek yerine oturur;
## kapanırken kısa bir solma olur. "Efektleri azalt" açıksa ikisi de anlıktır.

signal closed()

## Ekran klavyesi açıkken yazılan kutu ile klavye arasında kalan boşluk.
const KEYBOARD_GAP: float = 14.0
## Pencerenin klavyeden kaçarken kayma hızı (piksel/sn).
const KEYBOARD_SLIDE_SPEED: float = 1800.0
const OPEN_SECONDS: float = 0.2
const OPEN_FADE_SECONDS: float = 0.12
const CLOSE_SECONDS: float = 0.1
## Pencere açılırken bu ölçekten başlar.
const OPEN_SCALE: float = 0.9

var content: VBoxContainer

var _title: Label
var _center: CenterContainer
## Klavye yüzünden pencerenin yukarı kaydırıldığı miktar.
var _shift: float = 0.0
var _tween: Tween
## Kapanma solması sürüyor mu? O sırada pencere hâlâ görünür ama açık sayılmaz.
var _closing: bool = false
## Kapanma solması sırasında dokunuşları yutan katman: solan pencerenin
## düğmelerine ikinci kez basılamasın.
var _shield: Control


func _init(title: String, width: float = 620.0) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)

	var dim := ColorRect.new()
	dim.color = Color(Ui.NIGHT, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_center = center

	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(width, 0.0)
	window.add_theme_stylebox_override("panel", Ui.padded(
		Ui.box(Color(Ui.NIGHT, 0.97), Color(Ui.CREAM, 0.3), 30.0), 30, 22, 30, 28))
	center.add_child(window)

	var column := Ui.vbox(16)
	window.add_child(column)

	var header := Ui.hbox(12)
	column.add_child(header)
	_title = Ui.text(title, 36, Ui.GOLD, true)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button := Ui.dark_button("", 20, 26.0)
	close_button.icon = Ui.icon("close")
	close_button.expand_icon = true
	close_button.name = "Close"
	close_button.custom_minimum_size = Vector2(Ui.TOUCH_MIN, Ui.TOUCH_MIN)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# Simge düğmenin ortasında, okunaklı bir boyda dursun diye iç boşluk ayarlanır.
	for state: String in ["normal", "hover", "pressed"]:
		close_button.add_theme_stylebox_override(state, Ui.padded(Ui.dark_box(30.0), 26, 26, 26, 26))
	close_button.add_theme_color_override("icon_normal_color", Ui.CREAM)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	content = Ui.vbox(14)
	column.add_child(content)

	_shield = Control.new()
	_shield.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_shield.visible = false
	add_child(_shield)


func set_title(title: String) -> void:
	_title.text = title


## Pencere açık mı? Kapanma solması sırasında false döner.
func is_open() -> bool:
	return visible and not _closing


func open() -> void:
	if is_open():
		return
	_stop_tween()
	_closing = false
	_shield.visible = false
	visible = true
	set_process(true)
	Sfx.play(&"ui_open")
	if LocalProfile.reduce_effects:
		modulate.a = 1.0
		_set_pop(1.0)
		return
	modulate.a = 0.0
	_set_pop(OPEN_SCALE)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, OPEN_FADE_SECONDS)
	_tween.tween_method(_set_pop, OPEN_SCALE, 1.0, OPEN_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not is_open():
		return
	_stop_tween()
	_closing = true
	set_process(false)
	closed.emit()
	Sfx.play(&"ui_close")
	if LocalProfile.reduce_effects or not is_visible_in_tree():
		_finish_close()
		return
	_shield.visible = true
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, CLOSE_SECONDS)
	_tween.tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	_closing = false
	_shield.visible = false
	modulate.a = 1.0
	_set_pop(1.0)
	_set_shift(0.0)


func _stop_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Pencereyi ekranın ortasına göre ölçekler. Pencerenin kendisi bir kabın
## içinde olduğu için (kap yerleşirken ölçeği sıfırlar) kabın tamamı ölçeklenir.
func _set_pop(amount: float) -> void:
	_center.pivot_offset = _center.size * 0.5
	_center.scale = Vector2.ONE * amount


func _process(delta: float) -> void:
	var target := _keyboard_shift()
	if not is_equal_approx(target, _shift):
		_set_shift(move_toward(_shift, target, KEYBOARD_SLIDE_SPEED * delta))


func _set_shift(shift: float) -> void:
	_shift = shift
	_center.offset_top = -shift
	_center.offset_bottom = -shift


## Ekran klavyesi yazılan kutunun üstüne geliyorsa pencerenin ne kadar yukarı
## kayması gerektiği (tuval birimi). Klavyesi olmayan cihazlarda hep 0'dır.
func _keyboard_shift() -> float:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var keyboard := float(DisplayServer.virtual_keyboard_get_height())
	var window := float(DisplayServer.window_get_size().y)
	if keyboard <= 0.0 or window <= 0.0:
		return 0.0
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not is_ancestor_of(focused):
		return 0.0
	var canvas := get_viewport_rect().size.y
	var keyboard_top := canvas - keyboard * canvas / window
	# Kutunun, pencere hiç kaydırılmamışken durduğu yer.
	var field_bottom := focused.get_global_rect().end.y + _shift
	return maxf(0.0, field_bottom + KEYBOARD_GAP - keyboard_top)
