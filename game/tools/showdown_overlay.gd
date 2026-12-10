extends Control
## TASLAK (oyuna girmez): Kuzgun Kapışı tekli modunun arayüzü, showdown_preview
## için. Üstte kalan oyuncu ve zehir sayacı, sağda kim kimi düşürdü akışı,
## sol altta toplanan Güç Tüyü, sandıkların üstünde can çubuğu ve sayısı.
## Başlangıçta "Hayatta kalan tek kişi ol!" ve 3-2-1. "Bot" yazan hiçbir yer yok.

const FEATHER: String = "res://assets/ui/rewards/reward_feather.png"

var _feed: VBoxContainer
var _overview_note: Label
var _power: Control
var _crate_bars: Array[Control] = []
var _start_parts: Array[Node] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var screen := get_viewport_rect().size

	# Üst orta: kalan oyuncu ve zehir sayacı (dalga kartının yerine).
	var top := Ui.panel(Ui.padded(Ui.cream_card(26.0), 18, 8, 26, 8))
	top.position = Vector2(screen.x * 0.5 - 120, 22)
	top.custom_minimum_size = Vector2(240, 84)
	add_child(top)
	var row := Ui.hbox(16)
	top.add_child(row)
	var people := Ui.icon_rect("heroes", 46.0, Ui.INK)
	row.add_child(people)
	var count := Ui.vbox(0)
	row.add_child(count)
	count.add_child(Ui.text("KALAN", 16, Color("6e6590"), true))
	count.add_child(Ui.text("8 / 10", 34, Ui.INK, true))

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


## Sandık can çubukları: ekrandaki yerleri (3B konumdan izdüşüm) ve canları.
func set_crates(list: Array) -> void:
	for item: Dictionary in list:
		var bar := CrateBar.new()
		bar.hp = int(item["hp"])
		bar.max_hp = int(item["max"])
		bar.trail = int(item.get("trail", item["hp"]))
		bar.position = (item["at"] as Vector2) - Vector2(CrateBar.WIDTH * 0.5, CrateBar.HEIGHT)
		# Ekran kenarındaki kutunun barı dışarı taşmasın.
		var limit := get_viewport_rect().size.x - CrateBar.WIDTH - 12.0
		bar.position.x = clampf(bar.position.x, 12.0, limit)
		add_child(bar)
		_crate_bars.append(bar)


## Oyuncuların baş üstü: ad + seviye solda, can sayısı sağda, altında çubuk.
## Sen yeşil ve altın çerçeveli, rakipler kırmızı; renk tek işaret değil
## (çerçeve, yazı rengi ve tüy rozeti de farklı).
func set_players(list: Array) -> void:
	for item: Dictionary in list:
		var bar := PlayerBar.new()
		bar.hp = int(item["hp"])
		bar.max_hp = int(item["max"])
		bar.trail = int(item.get("trail", item["hp"]))
		bar.who = "%s · Sv %d" % [item["name"], int(item["level"])]
		bar.mine = bool(item["me"])
		bar.feathers = int(item.get("feathers", 0))
		bar.position = (item["at"] as Vector2) - Vector2(PlayerBar.WIDTH * 0.5, PlayerBar.HEIGHT)
		var limit := get_viewport_rect().size.x - PlayerBar.WIDTH - 12.0
		bar.position.x = clampf(bar.position.x, 12.0, limit)
		add_child(bar)
		if bar.mine:
			move_child(bar, get_child_count() - 1)
		_crate_bars.append(bar)


## Oyun başı: ortada büyük hedef yazısı ve oyunun kendi 3-2-1 sayacı.
func show_start() -> void:
	var screen := get_viewport_rect().size
	var ribbon := Ui.panel(Ui.padded(Ui.dark_box(34.0, 0.78), 46, 10, 46, 14))
	var style := ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = Ui.GOLD_LIGHT
	style.set_border_width_all(4)
	add_child(ribbon)
	var column := Ui.vbox(0)
	ribbon.add_child(column)
	var small := Ui.text("KUZGUN KAPIŞI", 22, Ui.MUTED, true)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(small)
	var title := Ui.text("Hayatta kalan tek kişi ol!", 54, Ui.GOLD_LIGHT, true)
	Ui.drop_shadow(title, 5)
	column.add_child(title)
	ribbon.reset_size()
	ribbon.position = Vector2((screen.x - ribbon.size.x) * 0.5, screen.y * 0.33 + 118.0)
	_start_parts.append(ribbon)
	var countdown := StartCountdown.new()
	add_child(countdown)
	countdown.size = screen
	countdown.call("_layout")
	countdown.show_number(3)
	_start_parts.append(countdown)
	_feed.visible = false
	for bar in _crate_bars:
		bar.visible = false


func hide_start() -> void:
	for part in _start_parts:
		part.queue_free()
	_start_parts.clear()
	_feed.visible = true
	for bar in _crate_bars:
		bar.visible = true


func set_overview(on: bool) -> void:
	_overview_note.visible = on
	_feed.visible = not on
	for bar in _crate_bars:
		bar.visible = not on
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


## Sandığın can çubuğu: üstte kalan can sayısı, altında kalın kenarlı hap
## biçimli çubuk. Renk cana göre yeşilden sarıya, sonra turuncu-kırmızıya
## döner; son vuruşla giden kısım açık renkli iz olarak bir süre kalır; çubuk
## dörde bölünmüştür ki oyuncu kaç vuruş kaldığını gözle tahmin etsin.
class CrateBar extends Control:
	const WIDTH: float = 140.0
	const HEIGHT: float = 64.0
	const BAR_H: float = 22.0
	var hp: int = 100
	var max_hp: int = 100
	var trail: int = 100

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(WIDTH, HEIGHT)

	func _ratio(value: int) -> float:
		return clampf(float(value) / float(maxi(max_hp, 1)), 0.0, 1.0)

	## Sandık tarafsızdır: yeşil (sen) ve kırmızı (rakip) ona verilmez.
	func _fill_color(ratio: float) -> Color:
		if ratio > 0.3:
			return Color("ffc23a")
		return Color("ff9a3d")

	func _draw() -> void:
		var font := Ui.FONT_DISPLAY
		# Sayı: kalın, koyu gölgeli; çubuğun ortasının üstünde.
		var text := str(hp)
		var size_px := 30
		var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var base := Vector2((WIDTH - text_w) * 0.5, HEIGHT - BAR_H - 8.0)
		draw_string_outline(font, base + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 7, Ui.NIGHT)
		draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Ui.NIGHT)
		draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color.WHITE)
		# Çubuk: dış kenar, iç zemin, iz, dolgu, parlama, bölmeler.
		var outer := Rect2(0, HEIGHT - BAR_H, WIDTH, BAR_H)
		_round(outer.grow(2.0), Color(Ui.NIGHT, 0.95))
		var inner := outer.grow(-2.0)
		_round(inner, Color("3a2f55"))
		var trail_w := inner.size.x * _ratio(trail)
		if trail > hp:
			_round(Rect2(inner.position, Vector2(trail_w, inner.size.y)), Color("fff1c9"))
		var ratio := _ratio(hp)
		var fill_w := inner.size.x * ratio
		if fill_w > 1.0:
			var fill := _fill_color(ratio)
			_round(Rect2(inner.position, Vector2(fill_w, inner.size.y)), fill.darkened(0.18))
			_round(Rect2(inner.position, Vector2(fill_w, inner.size.y * 0.62)), fill)
			_round(Rect2(inner.position + Vector2(3, 2), Vector2(maxf(fill_w - 6.0, 0.0), 3.0)),
				Color(1, 1, 1, 0.45))
		for i in range(1, 4):
			var x := inner.position.x + inner.size.x * float(i) / 4.0
			draw_line(Vector2(x, inner.position.y + 2), Vector2(x, inner.end.y - 2), Color(Ui.NIGHT, 0.55), 2.0)

	func _round(rect: Rect2, color: Color) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(int(minf(rect.size.y * 0.5, 10.0)))
		box.anti_aliasing = true
		draw_style_box(box, rect)


## Oyuncu can çubuğu: sandık çubuğunun aynı dili (koyu kenar, açık hasar izi,
## üst parlama, bölmeler, kalın sayı), üstüne ad ve Güç Tüyü rozeti.
class PlayerBar extends Control:
	const WIDTH: float = 156.0
	const HEIGHT: float = 84.0
	const BAR_H: float = 20.0
	const FEATHER_ICON: Texture2D = preload("res://assets/ui/rewards/reward_feather.png")
	var hp: int = 100
	var max_hp: int = 100
	var trail: int = 100
	var who: String = ""
	var mine: bool = false
	var feathers: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(WIDTH, HEIGHT)

	func _ratio(value: int) -> float:
		return clampf(float(value) / float(maxi(max_hp, 1)), 0.0, 1.0)

	func _draw() -> void:
		var body := Ui.FONT_BODY
		var display := Ui.FONT_DISPLAY
		# Üstte küçük ad + seviye, altında sandıktaki gibi ortada büyük can sayısı.
		var name_color := Color("b8ff8a") if mine else Color("ffb0a3")
		var name_w := body.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_outlined(body, Vector2((WIDTH - name_w) * 0.5, 18.0), who, 19, name_color, 6)
		var number := str(hp)
		var number_w := display.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		_outlined(display, Vector2((WIDTH - number_w) * 0.5, HEIGHT - BAR_H - 8.0), number, 30, Color.WHITE, 7)
		# Çubuk.
		var outer := Rect2(0, HEIGHT - BAR_H, WIDTH, BAR_H)
		_round(outer.grow(2.0), Ui.GOLD_LIGHT if mine else Color(Ui.NIGHT, 0.95))
		if mine:
			_round(outer, Color(Ui.NIGHT, 0.95))
		var inner := outer.grow(-2.0)
		_round(inner, Color("3a2f55"))
		if trail > hp:
			_round(Rect2(inner.position, Vector2(inner.size.x * _ratio(trail), inner.size.y)), Color("fff1c9"))
		var fill_w := inner.size.x * _ratio(hp)
		if fill_w > 1.0:
			var fill := Color("7ee04a") if mine else Color("ff5a4e")
			_round(Rect2(inner.position, Vector2(fill_w, inner.size.y)), fill.darkened(0.2))
			_round(Rect2(inner.position, Vector2(fill_w, inner.size.y * 0.62)), fill)
			_round(Rect2(inner.position + Vector2(3, 2), Vector2(maxf(fill_w - 6.0, 0.0), 3.0)),
				Color(1, 1, 1, 0.45))
		# Bölmeler: her biri 25 can; çok canlı oyuncunun çubuğu daha sık bölünür.
		var step := 25.0 / float(maxi(max_hp, 1))
		var t := step
		while t < 0.999:
			var x := inner.position.x + inner.size.x * t
			draw_line(Vector2(x, inner.position.y + 2), Vector2(x, inner.end.y - 2), Color(Ui.NIGHT, 0.55), 2.0)
			t += step
		# Güç Tüyü rozeti: çubuğun solunda.
		if feathers > 0:
			var badge := Vector2(-26.0, HEIGHT - BAR_H * 0.5 - 4.0)
			draw_circle(badge, 21.0, Color(Ui.NIGHT, 0.95))
			draw_circle(badge, 18.0, Color("2c4f86"))
			draw_texture_rect(FEATHER_ICON, Rect2(badge - Vector2(17, 19), Vector2(30, 30)), false)
			_outlined(display, badge + Vector2(4.0, 22.0), str(feathers), 22, Color("bfe4ff"), 6)

	func _outlined(font: Font, at: Vector2, text: String, px: int, color: Color, outline: int,
			room: float = -1.0) -> void:
		draw_string_outline(font, at + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, room, px, outline + 1, Ui.NIGHT)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, px, outline, Ui.NIGHT)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, px, color)

	func _round(rect: Rect2, color: Color) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(int(minf(rect.size.y * 0.5, 10.0)))
		box.anti_aliasing = true
		draw_style_box(box, rect)
