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

## Kurdelenin pencere gövdesinin üstünde kalan yüksekliği.
const TOP_GAP: float = 34.0
## Başlık bandının içindeki kapatma düğmesinin boyu (alt kenar dahil).
const CLOSE_SIDE: float = 62.0

var content: VBoxContainer
## false ise karanlık alana dokunmak pencereyi kapatmaz ve çarpı gizlenir
## (ilk açılıştaki takma ad gibi atlanamayan adımlar). Bkz. set_dismissable.
var dismissable: bool = true
## Başlık bandının sağ tarafı, kapatma düğmesinin solu: pencereler buraya
## küçük göstergeler koyabilir (ör. Ekipman'da güç). Yalnızca Oyuncak stilinde.
var header: HBoxContainer

var _ribbon: RibbonTitle
## Oyuncak stilinde başlık bandının solundaki simge ve başlık yazısı.
var _header_icon: TextureRect
var _header_title: Label
var _center: CenterContainer
## Klavye yüzünden pencerenin yukarı kaydırıldığı miktar.
var _shift: float = 0.0
var _tween: Tween
## Kapanma solması sürüyor mu? O sırada pencere hâlâ görünür ama açık sayılmaz.
var _closing: bool = false
## Kapanma solması sırasında dokunuşları yutan katman: solan pencerenin
## düğmelerine ikinci kez basılamasın.
var _shield: Control
## Ekran klavyesi açıkken gizlenen süs parçaları (kuzgun resmi, açıklama
## yazısı): pencere kısalır, yazı kutusu ve altındaki düğme klavyenin üstüne
## sığar. Bkz. hide_while_typing.
var _typing_hidden: Array[Control] = []
var _typing: bool = false
## Ekran görüntüsü ve deneme için sahte klavye: `--fake-keyboard=0.55`
## (ekran yüksekliğinin oranı). Klavyesi olan cihazda kullanılmaz.
static var _fake_keyboard: float = -1.0


## `icon_name`: başlığın solundaki dolu simge (Ui.icon adı; boşsa simge yok).
## Pencerelerin çizim katmanı (sandık açılışı bunun üstündedir). Lobi rozetleri
## (5) ve Sezon Yolu eli (4) altında kalır; tam ekran ekranlar (Sezon Yolu,
## Krallık) da bunu kullanır.
const Z_INDEX: int = 10


func _init(title: String, width: float = 620.0, icon_name: String = "") -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)
	# Lobi karolarının rozetleri (z_index 5) ve Sezon Yolu eli (4) pencerenin
	# üstüne taşmasın.
	z_index = Z_INDEX

	var dim := ColorRect.new()
	dim.color = Color(Ui.NIGHT, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if dismissable and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_center = center

	var layout := _WindowLayout.new()
	layout.name = "Window"
	center.add_child(layout)

	# Gövde: kurdele başlık üst kenara biner, içerik onun altından başlar.
	var frame := WindowFrame.new(Vector4(36, WindowSkin.content_top(), 36, 28))
	frame.custom_minimum_size = Vector2(width, 0.0)
	layout.add_child(frame)
	content = Ui.vbox(14)
	frame.add_child(content)

	# Üst şerit: ortada kurdele, sağ köşede kapatma düğmesi. Gövdeden sonra
	# eklenir ki önde çizilsin ve dokunuşu önce o alsın.
	var top := Control.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(top)
	if WindowSkin.is_toy():
		_build_header(top, title, icon_name)
	else:
		_build_ribbon(top, title)

	_shield = Control.new()
	_shield.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_shield.visible = false
	add_child(_shield)


## Şeker 2.0 başlığı: mavi bandın solunda simge ve başlık, sağında pencerenin
## göstergeleri ve bandın içinde kırmızı kapatma düğmesi.
func _build_header(top: Control, title: String, icon_name: String) -> void:
	var row := Ui.hbox(12)
	row.name = "Header"
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 26.0
	row.offset_right = -14.0
	row.offset_top = TOP_GAP
	row.offset_bottom = TOP_GAP + WindowSkin.TOY_HEADER - 6.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(row)
	_header_icon = Ui.icon_rect(icon_name if icon_name != "" else "star_fill", 34.0)
	_header_icon.visible = icon_name != ""
	row.add_child(_header_icon)
	_header_title = Ui.text(title, 34, Color.WHITE, true)
	_header_title.name = "Title"
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_title.clip_text = true
	Ui.outline(_header_title, 6, WindowSkin.color("edge"))
	row.add_child(_header_title)
	header = Ui.hbox(10)
	header.name = "HeaderExtras"
	header.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(header)
	var close_button := Ui.icon_button("close", ButtonSkin.Role.DANGER, CLOSE_SIDE, 24.0)
	close_button.name = "Close"
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	row.add_child(close_button)


## Eski stiller: ortada kurdele, sağ köşede pencereden taşan kapatma düğmesi.
func _build_ribbon(top: Control, title: String) -> void:
	_ribbon = RibbonTitle.new(title)
	_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.add_child(_ribbon)
	var close_button := Ui.icon_button("close", ButtonSkin.Role.DANGER, Ui.TOUCH_MIN, 30.0)
	close_button.name = "Close"
	close_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_button.offset_left = -Ui.TOUCH_MIN + 18.0
	close_button.offset_right = 18.0
	close_button.offset_top = TOP_GAP - Ui.TOUCH_MIN * 0.5 + 4.0
	close_button.offset_bottom = close_button.offset_top + Ui.TOUCH_MIN
	close_button.pressed.connect(close)
	top.add_child(close_button)
	header = Ui.hbox(10)


## Pencere oyuncu tarafından kapatılabilir mi (çarpı ve karanlık alan)?
func set_dismissable(value: bool) -> void:
	dismissable = value
	var close_button := find_child("Close", true, false) as Control
	if close_button != null:
		close_button.visible = value


## Başlığın solundaki simgeyi değiştirir (Oyuncak stilinde).
func set_icon(icon_name: String) -> void:
	if _header_icon == null:
		return
	_header_icon.texture = Ui.icon(icon_name)
	_header_icon.visible = icon_name != ""


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


## Pencereye sonradan eklenen yazılar da stilin renklerine uyar.
func _on_node_added(node: Node) -> void:
	if content != null and content.is_ancestor_of(node):
		WindowSkin.adapt(node)


func _adapt_all(node: Node) -> void:
	WindowSkin.adapt(node)
	for child in node.get_children():
		_adapt_all(child)


func set_title(title: String) -> void:
	if _header_title != null:
		_header_title.text = title
	else:
		_ribbon.set_text(title)


## Pencere açık mı? Kapanma solması sırasında false döner.
func is_open() -> bool:
	return visible and not _closing


func open() -> void:
	if is_open():
		return
	_stop_tween()
	_closing = false
	_shield.visible = false
	_adapt_all(content)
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
	if _typing:
		_typing = false
		for part in _typing_hidden:
			part.visible = true


func _stop_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Pencereyi ekranın ortasına göre ölçekler. Pencerenin kendisi bir kabın
## içinde olduğu için (kap yerleşirken ölçeği sıfırlar) kabın tamamı ölçeklenir.
func _set_pop(amount: float) -> void:
	_center.pivot_offset = _center.size * 0.5
	_center.scale = Vector2.ONE * amount


## Klavye açıkken bu parçayı gizler (yalnızca süs; düğme ya da hata yazısı
## gibi görünürlüğü başka yerde yönetilen parçalar verilmemeli).
func hide_while_typing(part: Control) -> void:
	_typing_hidden.append(part)


func _process(delta: float) -> void:
	var typing := _keyboard_height() > 0.0 and _focused_field() != null
	if typing != _typing:
		_typing = typing
		for part in _typing_hidden:
			part.visible = not typing
	var target := _keyboard_shift()
	if not is_equal_approx(target, _shift):
		_set_shift(move_toward(_shift, target, KEYBOARD_SLIDE_SPEED * delta))


func _set_shift(shift: float) -> void:
	_shift = shift
	_center.offset_top = -shift
	_center.offset_bottom = -shift


## Ekran klavyesinin tuvaldeki yüksekliği (yoksa 0).
func _keyboard_height() -> float:
	var canvas := get_viewport_rect().size.y
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var keyboard := float(DisplayServer.virtual_keyboard_get_height())
		var window := float(DisplayServer.window_get_size().y)
		if keyboard > 0.0 and window > 0.0:
			return keyboard * canvas / window
		return 0.0
	if _fake_keyboard < 0.0:
		_fake_keyboard = 0.0
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--fake-keyboard="):
				_fake_keyboard = clampf(float(arg.substr(16)), 0.0, 0.8)
	return _fake_keyboard * canvas if _focused_field() != null else 0.0


## Bu pencerede yazı yazılan kutu (odakta bir LineEdit yoksa null).
func _focused_field() -> Control:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit and is_ancestor_of(focused) and focused.is_visible_in_tree():
		return focused
	return null


## Klavye açıkken pencerenin ne kadar yukarı kayması gerektiği (tuval birimi).
## Önce pencerenin alt kenarı (yazı kutusunun altındaki "Kaydet", "Giriş yap"
## gibi düğmeler) klavyenin üstüne çıkarılır; pencere çok uzunsa kayma, yazı
## kutusu ekranın üstünden taşmayacak kadarla sınırlanır.
func _keyboard_shift() -> float:
	var keyboard := _keyboard_height()
	var field := _focused_field()
	if keyboard <= 0.0 or field == null:
		return 0.0
	var keyboard_top := get_viewport_rect().size.y - keyboard
	# Kutunun ve pencerenin, pencere hiç kaydırılmamışken durduğu yer.
	var field_rect := field.get_global_rect()
	var field_top := field_rect.position.y + _shift
	var field_bottom := field_rect.end.y + _shift
	var window_bottom := (_center.get_child(0) as Control).get_global_rect().end.y + _shift
	var need := window_bottom + KEYBOARD_GAP - keyboard_top
	var limit := field_top - SafeArea.top_margin(KEYBOARD_GAP)
	var shift := minf(need, limit)
	# Kutunun kendisi her durumda klavyenin üstünde kalır.
	shift = maxf(shift, field_bottom + KEYBOARD_GAP - keyboard_top)
	return maxf(0.0, shift)


## Klavye açıkken kutunun ve düğmelerin dışına dokunmak klavyeyi kapatır
## (iPhone'da "Bitti" tuşu yok; sayı klavyesinde Enter da yok).
func _input(event: InputEvent) -> void:
	if not _typing or not visible:
		return
	var point := Vector2.ZERO
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		point = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		point = (event as InputEventMouseButton).position
	else:
		return
	var field := _focused_field()
	if field == null or field.get_global_rect().has_point(point):
		return
	for node in find_children("*", "BaseButton", true, false):
		var button := node as Control
		if button.is_visible_in_tree() and button.get_global_rect().has_point(point):
			return
	field.release_focus()
	# Karanlık alana dokunmak bu sefer yalnızca klavyeyi kapatır, pencereyi değil.
	get_viewport().set_input_as_handled()


## Pencere gövdesini ve üst şeridi üst üste yerleştiren kap: gövde TOP_GAP kadar
## aşağıda durur, üst şerit gövdenin enini kaplar.
class _WindowLayout extends Container:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		var frame := get_child(0) as Control if get_child_count() > 0 else null
		if frame == null:
			return Vector2.ZERO
		var top := get_child(1) as Control if get_child_count() > 1 else null
		var ribbon_width := 0.0
		if top != null and top.get_child_count() > 0:
			ribbon_width = (top.get_child(0) as Control).get_combined_minimum_size().x
		var frame_size := frame.get_combined_minimum_size()
		return Vector2(maxf(frame_size.x, ribbon_width), frame_size.y + TOP_GAP)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or get_child_count() < 2:
			return
		var frame := get_child(0) as Control
		var top := get_child(1) as Control
		fit_child_in_rect(frame, Rect2(0.0, TOP_GAP, size.x, size.y - TOP_GAP))
		fit_child_in_rect(top, Rect2(0.0, 0.0, size.x, TOP_GAP * 2.0))
