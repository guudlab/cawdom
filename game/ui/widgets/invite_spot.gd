class_name InviteSpot
extends Button
## Lobide kahramanın yanında, zemine çizilmiş boş arkadaş yeri: kesik çizgili
## elips, ortasında artı, altında "Davet et" çipi. Havada duran bir düğme
## değil, sahnenin parçası gibi durur; dokununca oda penceresi açılır.

## Elipsin boyu (genişlik, yükseklik).
const RING := Vector2(124.0, 46.0)
const DASHES := 22
const LINE := 4.0

var _chip: PanelContainer


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	custom_minimum_size = Vector2(150.0, RING.y + 44.0)
	_chip = Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.86), Color(Ui.INK, 0.9), 14.0, 2.0), 14, 1, 14, 3))
	var label := Ui.text("Davet et", 18, Color.WHITE, true, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chip.add_child(label)
	add_child(_chip)
	_chip.resized.connect(_place_chip)
	resized.connect(_place_chip)
	PressFeel.attach(self, &"ui_tap")


func _place_chip() -> void:
	_chip.position = Vector2((size.x - _chip.size.x) * 0.5, RING.y + 8.0)


func _draw() -> void:
	var center := Vector2(size.x * 0.5, RING.y * 0.5)
	var radii := RING * 0.5
	var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var fill := Color(1.0, 1.0, 1.0, 0.32 if down else 0.18)
	var points := PackedVector2Array()
	for i in 48:
		var angle := TAU * float(i) / 48.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, fill)
	# Kesik çizgili kenar: her parçanın yarısı çizilir.
	for i in DASHES:
		var from := TAU * float(i) / float(DASHES)
		var to := from + TAU / float(DASHES) * 0.55
		var dash := PackedVector2Array()
		for k in 5:
			var angle := lerpf(from, to, float(k) / 4.0)
			dash.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
		draw_polyline(dash, Color(1.0, 1.0, 1.0, 0.9), LINE, true)
	# Artı.
	var arm := 11.0
	draw_line(center - Vector2(arm, 0.0), center + Vector2(arm, 0.0), Color.WHITE, 4.0, true)
	draw_line(center - Vector2(0.0, arm), center + Vector2(0.0, arm), Color.WHITE, 4.0, true)
