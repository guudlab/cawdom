class_name UiModal
extends Control
## Ekranı karartıp ortasında bir pencere gösteren katman (ayarlar, kahraman
## seçimi, odaya katılma). Karanlık alana ya da çarpıya dokununca kapanır.

signal closed()

var content: VBoxContainer

var _title: Label


func _init(title: String, width: float = 620.0) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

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
	close_button.custom_minimum_size = Vector2(56, 56)
	# Simge küçük düğmeye sığsın diye standart iç boşluk daraltılır.
	for state: String in ["normal", "hover", "pressed"]:
		close_button.add_theme_stylebox_override(state, Ui.padded(Ui.dark_box(26.0), 15, 15, 15, 15))
	close_button.add_theme_color_override("icon_normal_color", Ui.CREAM)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	content = Ui.vbox(14)
	column.add_child(content)


func set_title(title: String) -> void:
	_title.text = title


func open() -> void:
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
