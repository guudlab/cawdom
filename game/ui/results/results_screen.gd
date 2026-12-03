class_name ResultsScreen
extends Control
## Av sonucu ekranı: başlık ve yıldızlar, takımın kahramanları, oyuncu başına
## istatistik tablosu, ödüller ve iki düğme.
##
## Tüm sayılar sunucudan gelir (bkz. HuntSummary ve RewardService); bu ekran
## yalnızca gösterir.
##
## PLACEHOLDER: Deneyim, krallık taşı ve sandık ödülleri henüz yok; kutuları
## "Yakında" yazar. Yeni av sunucuda kendiliğinden başladığı için "Tekrar oyna"
## yalnızca bu ekranı kapatır.

signal lobby_pressed()
signal again_pressed()

## Sayı sütunlarının genişliği (hasar, kaldırma, alınan): geniş ve dar ekranda.
const COLUMNS_WIDE: Array[float] = [104.0, 150.0, 150.0]
const COLUMNS_NARROW: Array[float] = [92.0, 128.0, 104.0]
const ROLE_MIN_SCREEN_WIDTH: float = 1400.0
const HUNT_NAME: String = "Dikenli Koru"

var _title: Label
var _stars: Array[TextureRect] = []
var _lineup: HBoxContainer
var _info: Label
var _rows: VBoxContainer
var _gold_value: Label
var _gold_label: Label
var _again: ShinyButton
var _role_labels: Array[Label] = []
## Başlıktaki ve satırlardaki sayı hücreleri; her biri [etiket, sütun sırası].
var _number_cells: Array[Array] = []
var _header_cells: Array[Label] = []
var _restart_left: float = 0.0
var _lineup_rows: Array[Dictionary] = []
var _lineup_local: int = -1


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_background()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(Ui.EDGE))
	margin.add_theme_constant_override("margin_right", int(Ui.EDGE))
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var columns := Ui.hbox(40)
	margin.add_child(columns)
	_build_left(columns)
	_build_right(columns)
	resized.connect(_fit_width)


# --- Kurulum ---

func _build_background() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("2e3b6e"))
	gradient.set_color(1, Ui.NIGHT)
	gradient.add_point(0.55, Color("202a50"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(1.05, 1.0)
	texture.width = 128
	texture.height = 128
	var back := TextureRect.new()
	back.texture = texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Arkadaki oyuna dokunuş geçmesin.
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)


func _build_left(columns: HBoxContainer) -> void:
	var column := Ui.vbox(8)
	column.custom_minimum_size = Vector2(400, 0)
	columns.add_child(column)

	_title = Ui.text("", 60, Ui.GOLD, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.drop_shadow(_title, 6)
	column.add_child(_title)

	var stars := Ui.hbox(16)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.custom_minimum_size = Vector2(0, 84)
	column.add_child(stars)
	for i in HuntScore.MAX_STARS:
		# Ortadaki yıldız daha büyük ve biraz yukarıda durur.
		var middle := i == 1
		var star := Ui.icon_rect("star_empty", 70.0 if middle else 54.0)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if middle else Control.SIZE_SHRINK_END
		stars.add_child(star)
		_stars.append(star)

	_lineup = Ui.hbox(-64)
	_lineup.alignment = BoxContainer.ALIGNMENT_CENTER
	_lineup.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	column.add_child(_lineup)

	var pill := Ui.panel(Ui.padded(Ui.dark_box(26.0, 0.7), 26, 8, 26, 8))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(pill)
	_info = Ui.text("", 20)
	pill.add_child(_info)


func _build_right(columns: HBoxContainer) -> void:
	var column := Ui.vbox(12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(column)

	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	var header := Ui.hbox(0)
	column.add_child(header)
	var indent := Control.new()
	indent.custom_minimum_size = Vector2(102, 0)
	header.add_child(indent)
	for title: String in ["OYUNCU", "HASAR", "KALDIRMA", "ALINAN"]:
		var label := Ui.text(title, 18, Ui.MUTED)
		label.add_theme_font_override("font", spaced)
		if title == "OYUNCU":
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_header_cells.append(label)
		header.add_child(label)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(24, 0)
	header.add_child(tail)

	_rows = Ui.vbox(10)
	column.add_child(_rows)

	var tiles := Ui.hbox(14)
	column.add_child(tiles)
	var gold := _tile(tiles, "coin", Color.WHITE, Color(Ui.CREAM, 0.22))
	_gold_value = gold["value"]
	_gold_label = gold["label"]
	for entry: Array in [["arrow_up", Ui.CYAN, "Deneyim"], ["castle", Ui.MINT, "Krallık taşı"],
			["lock", Ui.MUTED, "Boss sandığı"]]:
		var tile := _tile(tiles, entry[0], entry[1], Color(Ui.CREAM, 0.12))
		(tile["value"] as Label).text = "Yakında"
		(tile["value"] as Label).add_theme_font_size_override("font_size", 24)
		(tile["value"] as Label).add_theme_color_override("font_color", Ui.MUTED)
		(tile["label"] as Label).text = entry[2]
		(tile["panel"] as Control).modulate = Color(1, 1, 1, 0.7)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)

	var buttons := Ui.hbox(20)
	column.add_child(buttons)
	var lobby := Ui.dark_button("Lobiye dön", 32, 30.0)
	lobby.name = "LobbyButton"
	lobby.custom_minimum_size = Vector2(250, 92)
	lobby.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lobby.pressed.connect(func() -> void: lobby_pressed.emit())
	buttons.add_child(lobby)
	_again = ShinyButton.new("Tekrar oyna", "", 36, 30.0)
	_again.name = "AgainButton"
	_again.custom_minimum_size = Vector2(0, 101)
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(_again)


## Ödül kutusu: simge, değer ve ad.
func _tile(parent: Control, icon_name: String, icon_color: Color, border: Color) -> Dictionary:
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NAVY, 0.6), border, 24.0), 8, 14, 8, 12))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 150)
	parent.add_child(panel)
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	var picture := Ui.icon_rect(icon_name, 52.0, icon_color)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var value := Ui.text("", 32, Ui.CREAM, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value)
	var label := Ui.text("", 19, Ui.MUTED, false, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(label)
	return {"panel": panel, "value": value, "label": label}


# --- Gösterim ---

## Sunucudan gelen özeti gösterir (bkz. HuntSummary.summary_received).
func show_summary(summary: Dictionary, local_slot: int) -> void:
	var victory: bool = summary["victory"]
	var rows: Array[Dictionary] = summary["rows"]
	_title.text = "AV TAMAMLANDI" if victory else "AV BAŞARISIZ"
	_title.add_theme_color_override("font_color", Ui.GOLD if victory else Color("ff8d7d"))
	for i in _stars.size():
		_stars[i].texture = Ui.icon("star" if i < (summary["stars"] as int) else "star_empty")
	_info.text = "%s  ·  Bölüm 1    •    Süre %s" % [HUNT_NAME, Ui.clock(summary["ticks"])]

	_gold_value.text = "..." if victory else "—"
	_gold_label.text = "Altın" if victory else "Ödül yok"

	var damages: Array[int] = []
	for row in rows:
		damages.append(int(row.get("damage", 0)))
	var mvp := HuntScore.mvp_index(damages)

	for child in _rows.get_children():
		child.queue_free()
	_role_labels.clear()
	_number_cells.clear()
	for i in rows.size():
		_rows.add_child(_row(rows[i], i == mvp))
	_lineup_rows = rows
	_lineup_local = local_slot
	_fit_width()

	_restart_left = float(Balance.HUNT_RESTART_DELAY_TICKS) / float(Balance.TICKRATE)
	_update_countdown()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## Sunucunun bildirdiği ödül. `persisted` false ise altın hesaba yazılmamıştır
## (tek başına deneme ya da yerel ağ odası).
func set_reward(gold: int, persisted: bool) -> void:
	_gold_value.text = "+%s" % Ui.number(gold)
	_gold_label.text = "Altın" if persisted else "Altın (hesaba yazılmadı)"


func _process(delta: float) -> void:
	if not visible:
		return
	if _restart_left > 0.0:
		_restart_left -= delta
		_update_countdown()


func _update_countdown() -> void:
	var seconds := ceili(_restart_left)
	_again.subtitle = "Yeni av %d sn sonra başlar" % seconds if seconds > 0 else "Yeni av başlıyor"


func _row(row: Dictionary, is_mvp: bool) -> Control:
	var slot := int(row.get("slot", 0))
	var hero := ProfileRules.clean_hero(int(row.get("hero", 0)))
	var color := Ui.player_color(slot)
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.82), Color(color, 0.9), 24.0), 18, 7, 24, 7))
	var line := Ui.hbox(14)
	panel.add_child(line)
	var portrait := UiPortrait.new(58.0, Color.TRANSPARENT)
	portrait.set_texture(Ui.portrait(HeroCatalog.id_of(hero)))
	line.add_child(portrait)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(4, 0)
	line.add_child(spacer)
	line.add_child(Ui.text(str(row.get("name", "")), 27))
	var role := Ui.text(HeroCatalog.name_of(hero), 20, Ui.MUTED, false, true)
	line.add_child(role)
	_role_labels.append(role)
	if is_mvp:
		var badge := Ui.panel(Ui.padded(Ui.box(Ui.GOLD, Ui.GOLD, 16.0, 0.0), 14, 0, 14, 0))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(Ui.text("MVP", 19, Ui.NIGHT, true))
		line.add_child(badge)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	var keys: Array[String] = ["damage", "revives", "taken"]
	for column in keys.size():
		var value := Ui.text(Ui.number(int(row.get(keys[column], 0))), 27)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		_number_cells.append([value, column])
	return panel


## Takımın kahramanları yan yana; bu cihazın oyuncusu ortada ve öndedir.
## Dar ekranda ve kalabalık takımda resimler küçülür ki sol sütun genişlemesin.
func _fill_lineup(rows: Array[Dictionary], local_slot: int, roomy: bool) -> void:
	for child in _lineup.get_children():
		_lineup.remove_child(child)
		child.queue_free()
	var shrink := (1.0 if roomy else 0.76) * minf(1.0, 3.2 / float(maxi(rows.size(), 1)))
	_lineup.add_theme_constant_override("separation", roundi(-64.0 * shrink))
	var ordered: Array[Dictionary] = []
	var local: Dictionary = {}
	for row in rows:
		if int(row.get("slot", -1)) == local_slot:
			local = row
		else:
			ordered.append(row)
	if not local.is_empty():
		ordered.insert(ordered.size() / 2, local)
	for row in ordered:
		var hero := ProfileRules.clean_hero(int(row.get("hero", 0)))
		var front := row == local or ordered.size() == 1
		var picture := TextureRect.new()
		picture.texture = Ui.portrait(HeroCatalog.id_of(hero) + "_full")
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * (250.0 if front else 222.0) * shrink
		picture.size_flags_vertical = Control.SIZE_SHRINK_END
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.z_index = 1 if front else 0
		_lineup.add_child(picture)


## Dar ekranda sütunlar daralır ve sınıf adı gizlenir ki uzun adlar sayıların
## üstüne taşmasın.
func _fit_width() -> void:
	var roomy := size.x >= ROLE_MIN_SCREEN_WIDTH
	var widths := COLUMNS_WIDE if roomy else COLUMNS_NARROW
	for label in _role_labels:
		if is_instance_valid(label):
			label.visible = roomy
	_fill_lineup(_lineup_rows, _lineup_local, roomy)
	for i in _header_cells.size():
		_header_cells[i].custom_minimum_size.x = widths[i]
	for cell in _number_cells:
		var label := cell[0] as Label
		if is_instance_valid(label):
			label.custom_minimum_size.x = widths[cell[1]]
