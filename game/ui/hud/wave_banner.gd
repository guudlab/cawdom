class_name WaveBanner
extends VBoxContainer
## Dalga göstergesi (Oyuncak Kutusu stili): tek koyu çipte sarı "Dalga 2 / 4"
## başlığı, dalga yolu (WaveTrail) ve kalan düşman sayısı.

var title: Label
var trail: WaveTrail
var skull: HudBadge
var left_label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", -4)
	alignment = BoxContainer.ALIGNMENT_CENTER

	var style := Ui.padded(Ui.dark_box(34.0, 0.88), 22, 6, 22, 8)
	var plate := Ui.panel(style)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(plate)
	var row := Ui.hbox(14)
	plate.add_child(row)
	title = Ui.text("", 28, Color("ffd43b"), true)
	Ui.outline(title, 8, ButtonSkin.EDGE)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	trail = WaveTrail.new()
	row.add_child(trail)
	skull = HudBadge.new("skull_fill", 28.0, ButtonSkin.Role.QUIET)
	row.add_child(skull)
	left_label = Ui.text("", Ui.TEXT_MIN + 2, Color.WHITE, true)
	left_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.outline(left_label, 6, ButtonSkin.EDGE)
	row.add_child(left_label)
