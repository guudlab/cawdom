class_name HeroIdentity
extends VBoxContainer
## Kahraman kimliği (eski Kahramanlar penceresi; ölçü sabitleri HeroSelectScreen'de kullanılır): can ve hız çubukları, pasif
## özellik ve kısa geçmiş (bkz. HeroCatalog / data/heroes.json).

const BAR_HEALTH: Color = Color("ff5a6e")
const BAR_SPEED: Color = Color("4cc9f0")
## Çubukların dolu sayıldığı değerler (en dayanıklı ve en hızlı kahramanın biraz üstü).
const HEALTH_FULL: float = 140.0
const SPEED_FULL: float = 7.0


func _init(hero: int) -> void:
	name = "Identity%d" % hero
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stat("heart_fill", "Can", str(HeroCatalog.max_health(hero)), HeroCatalog.max_health(hero) / HEALTH_FULL, BAR_HEALTH))
	add_child(_stat("dash", "Hız", ("%.1f" % HeroCatalog.speed(hero)).replace(".", ","),
		HeroCatalog.speed(hero) / SPEED_FULL, BAR_SPEED))
	var passive := HeroCatalog.passive(hero)
	var chip := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.55), Color(Ui.MINT, 0.6), 14.0, 2.0), 10, 4, 10, 6))
	chip.name = "Passive"
	var column := Ui.vbox(0)
	chip.add_child(column)
	column.add_child(Ui.text("Pasif: %s" % str(passive.get("name", "")), 19, Ui.MINT, true))
	var text := Ui.text(str(passive.get("text", "")), 16, Ui.CREAM, false, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(200, 0)
	column.add_child(text)
	add_child(chip)
	var story := Ui.text(HeroCatalog.text(hero, "backstory"), 14, Ui.MUTED, false, true)
	story.name = "Backstory"
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size = Vector2(200, 0)
	add_child(story)


func _stat(icon_name: String, title: String, value: String, ratio: float, color: Color) -> Control:
	var row := Ui.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := Ui.icon_rect(icon_name, 22.0, color)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var label := Ui.text(title, 17, Ui.MUTED, false, true)
	label.custom_minimum_size = Vector2(40, 0)
	row.add_child(label)
	var bar := UiBar.new(14.0, color)
	bar.ratio = clampf(ratio, 0.0, 1.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := Ui.text(value, 17, Ui.CREAM, true)
	number.custom_minimum_size = Vector2(40, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	return row
