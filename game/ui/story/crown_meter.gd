class_name CrownMeter
extends PanelContainer
## Taç göstergesi: "Taç N/10" ve on tüy yuvası. Toplanan tüyler kendi
## renginde, eksikler sönük çizilir (bkz. StoryRules.feather_color). Lobide,
## Taç Tüyü ödülünde ve Masal Defteri'nde kullanılır.

## Göstergeye dokunuldu (yalnızca `pressed`a bağlanan varsa dokunuş alır).
signal pressed()

## Tüyün yuva içindeki boyu.
var feather_size: Vector2 = Vector2(12, 30)
var gap: float = 8.0
## Boş yuvanın rengi (açık zeminde koyulaştırılır, bkz. TaleBook).
var empty_color: Color = Color(Ui.CREAM, 0.16)

var _count: int = 0
## Parlayan (yeni gelen) tüyün sırası; -1 yok.
var _highlight: int = -1
## Yeni tüyün yerine oturma oranı (0 yukarıda ve büyük, 1 yerinde).
var _settle: float = 1.0
var _label: Label
var _slots: Control


func _init(compact: bool = false) -> void:
	name = "CrownMeter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if compact:
		feather_size = Vector2(9, 22)
		gap = 5.0
	add_theme_stylebox_override("panel", Ui.padded(Ui.dark_box(20.0, 0.86), 16, 6, 16, 8))
	var row := Ui.hbox(12)
	add_child(row)
	_label = Ui.text("", 20 if compact else 24, Ui.CREAM, true)
	_label.name = "CrownLabel"
	row.add_child(_label)
	_slots = Control.new()
	_slots.name = "Slots"
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.draw.connect(_draw_slots)
	row.add_child(_slots)
	set_count(0)


## Ekranın üst ortasına yerleştirir (lobi).
func place_top_center(top: float) -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = -size.x * 0.5
	offset_right = size.x * 0.5
	offset_top = top
	offset_bottom = top + size.y


func _ready() -> void:
	if pressed.get_connections().size() > 0:
		mouse_filter = Control.MOUSE_FILTER_STOP
		gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
					and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				Sfx.play(&"ui_open")
				pressed.emit())


## Toplanan tüy sayısı (0-10).
func set_count(count: int, highlight: int = -1) -> void:
	_count = clampi(count, 0, StoryRules.count())
	_highlight = highlight
	_label.text = "Taç %d/%d" % [_count, StoryRules.count()]
	var total := StoryRules.count()
	_slots.custom_minimum_size = Vector2(total * feather_size.x + maxi(total - 1, 0) * gap,
		feather_size.y + 6.0)
	_slots.queue_redraw()


func count() -> int:
	return _count


## Yeni tüyün yerine oturma animasyonu (Taç Tüyü ödülü).
func play_settle(seconds: float = 0.6) -> void:
	_settle = 0.0
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void:
		_settle = value
		_slots.queue_redraw(), 0.0, 1.0, 0.0 if LocalProfile.reduce_effects else seconds) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_slots() -> void:
	for i in StoryRules.count():
		var x := i * (feather_size.x + gap) + feather_size.x * 0.5
		var center := Vector2(x, feather_size.y * 0.5 + 3.0)
		if i < _count:
			var color := StoryRules.feather_color(i)
			var grow := 1.0
			if i == _highlight:
				center.y -= (1.0 - _settle) * 26.0
				grow = 1.0 + (1.0 - _settle) * 0.8
				_feather(center, feather_size * (grow + 0.35), Color(Ui.GOLD_LIGHT, 0.55))
			_feather(center, feather_size * grow, color)
		else:
			_feather(center, feather_size, empty_color)


## Yaprak biçimli tüy: iki uçlu oval ve ortasında sap çizgisi.
func _feather(center: Vector2, size: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var steps := 14
	for s in steps * 2:
		var t := float(s) / float(steps * 2) * TAU
		# Üstte sivri, altta yuvarlak bir yaprak.
		var y := -cos(t) * size.y * 0.5
		var width := sin(t) * size.x * 0.5 * (0.75 + 0.25 * cos(t))
		points.append(center + Vector2(width, y))
	_slots.draw_colored_polygon(points, color)
	if color.a > 0.5:
		_slots.draw_line(center + Vector2(0, size.y * 0.5), center - Vector2(0, size.y * 0.35),
			Color(Ui.INK, 0.45), 1.5, true)
