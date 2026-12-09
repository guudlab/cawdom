extends Control
## TASLAK (oyuna girmez): Kuzgun Kapışı tekli modunun arayüzü, showdown_preview
## için. Üstte kalan oyuncu ve zehir sayacı, sağda kim kimi düşürdü akışı,
## sol altta toplanan Güç Tüyü. "Bot" yazan hiçbir yer yok.

const FEATHER: String = "res://assets/ui/rewards/reward_feather.png"

var _feed: VBoxContainer
var _overview_note: Label
var _power: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen := get_viewport_rect().size

	# Üst orta: kalan oyuncu ve zehir sayacı (dalga kartının yerine).
	var top := Ui.panel(Ui.padded(Ui.cream_card(26.0), 18, 8, 22, 8))
	top.position = Vector2(screen.x * 0.5 - 230, 22)
	top.custom_minimum_size = Vector2(460, 84)
	add_child(top)
	var row := Ui.hbox(16)
	top.add_child(row)
	var people := Ui.icon_rect("heroes", 46.0, Ui.INK)
	row.add_child(people)
	var count := Ui.vbox(0)
	row.add_child(count)
	count.add_child(Ui.text("KALAN", 16, Color("6e6590"), true))
	count.add_child(Ui.text("8 / 10", 34, Ui.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var zone := Ui.panel(Ui.padded(Ui.box(Color("3f8f3a"), Color("2b6a28"), 18.0, 3.0), 14, 4, 14, 4))
	zone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(zone)
	var zone_row := Ui.hbox(8)
	zone.add_child(zone_row)
	zone_row.add_child(Ui.icon_rect("clock", 26.0, Color.WHITE))
	zone_row.add_child(Ui.text("Zehir 0:45", 24, Color.WHITE, true))

	# Sağ: kim kimi düşürdü.
	_feed = Ui.vbox(6)
	_feed.position = Vector2(screen.x - 470, 120)
	_feed.custom_minimum_size = Vector2(440, 0)
	add_child(_feed)
	_feed_row("AyazKurt", "Mert_TR")
	_feed_row("zeynep07", "deniz.k")
	_feed_row("Zehir", "Alpay")

	# Sol alt, çubuğun üstü: toplanan Güç Tüyü ve verdiği güç.
	var power := Ui.panel(Ui.padded(Ui.dark_box(22.0, 0.8), 12, 6, 16, 6))
	power.position = Vector2(60, screen.y - 330)
	add_child(power)
	_power = power
	var power_row := Ui.hbox(10)
	power.add_child(power_row)
	var feather := TextureRect.new()
	feather.texture = load(FEATHER)
	feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feather.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feather.custom_minimum_size = Vector2(46, 46)
	power_row.add_child(feather)
	var power_text := Ui.vbox(0)
	power_row.add_child(power_text)
	power_text.add_child(Ui.text("Güç Tüyü  3", 24, Color("7cc8ff"), true))
	power_text.add_child(Ui.text("+24% hasar ve can", 17, Ui.MUTED, false, true))

	_overview_note = Ui.text("Kum Harabeleri · 10 oyuncu, son ayakta kalan kazanır", 26, Color.WHITE, true)
	Ui.outline(_overview_note, 8)
	_overview_note.position = Vector2(screen.x * 0.5 - 330, 120)
	_overview_note.visible = false
	add_child(_overview_note)


func set_overview(on: bool) -> void:
	_overview_note.visible = on
	_feed.visible = not on
	_power.visible = not on


func _feed_row(killer: String, victim: String) -> void:
	var panel := Ui.panel(Ui.padded(Ui.dark_box(16.0, 0.72), 14, 4, 14, 4))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := Ui.hbox(10)
	panel.add_child(row)
	row.add_child(Ui.text(killer, 20, Color("ff9b8a") if killer != "Zehir" else Color("b6ff8a"), true))
	row.add_child(Ui.icon_rect("skull_fill", 22.0, Ui.CREAM))
	row.add_child(Ui.text(victim, 20, Ui.CREAM, true))
	_feed.add_child(panel)
