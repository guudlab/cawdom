class_name KingdomScreen
extends Control
## Krallık ekranı (tam ekran): ada üzerinde binalar (Kale ortada, çevresinde
## Altın Madeni, Demirci, Avcı Kampı, Kütüphane ve Kale 4'te açılan Karga
## Yuvası). Binaya dokununca sağdaki panel seviyesini, etkisini (şimdi → sonra),
## süresini ve maliyetini gösterir; "Yükselt" tek inşaatçıyla yükseltir. Üreten
## binaların üstündeki balona dokununca depo toplanır.
##
## Kural ve kayıt KingdomRules / TestSave'dedir (Backend.season); ekran yalnızca
## gösterir. PLACEHOLDER (TEST MODU): kayıt cihazda; Nakama tarafı hosting ile.

signal closed()

const TOP_BAR: float = 96.0
const PANEL_WIDTH: float = 390.0
const PLOT: Vector2 = Vector2(150, 150)
## Binaların adadaki yeri (harita alanına göre oran).
const PLACES: Dictionary = {
	"kale": Vector2(0.5, 0.24), "altin_madeni": Vector2(0.2, 0.3), "demirci": Vector2(0.8, 0.3),
	"avci_kampi": Vector2(0.27, 0.78), "kutuphane": Vector2(0.58, 0.78), "karga_yuvasi": Vector2(0.86, 0.78),
}
const SKY: Color = Color("8fd3ff")
const SEA: Color = Color("4fb3e8")
const GRASS: Color = Color("9fdc62")
const GRASS_EDGE: Color = Color("6fbf45")
const SAND: Color = Color("ead39b")
const GREEN_TEXT: Color = Color("2f9e44")
const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")

var _state: Dictionary = {}
var _selected: String = "kale"
var _busy: bool = false
var _signature: String = ""
var _clock: float = 0.0
var _map: Control
var _plots: Dictionary = {}
var _panel: PanelContainer
var _panel_box: VBoxContainer
var _top: HBoxContainer
var _kale_pill: Label
var _resources: HBoxContainer
var _status: Label
## Kütüphane'deki Masal Defteri (Kuzgun Tacı'nın hikâyesi).
var _tale_book: TaleBook


func _init() -> void:
	name = "KingdomScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_map = Control.new()
	_map.name = "Island"
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_island)
	add_child(_map)
	for id in KingdomRules.ids():
		var plot := _make_plot(id)
		_map.add_child(plot["root"])
		_plots[id] = plot

	_build_top()
	_panel = Ui.panel(Ui.padded(Ui.cream_card(26.0), 22, 16, 22, 16))
	_panel.name = "BuildingPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_panel_box = Ui.vbox(10)
	_panel.add_child(_panel_box)

	_status = Ui.text("", 20, Color.WHITE, true)
	Ui.outline(_status, 5)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status)

	_tale_book = TaleBook.new()
	add_child(_tale_book)

	Backend.progress_changed.connect(func(_progress: Dictionary) -> void:
		if is_open():
			_refresh(true))
	Backend.gold_changed.connect(func(_gold: int) -> void:
		if is_open():
			_refresh(true))
	resized.connect(_layout)


func _draw() -> void:
	# Gökyüzünden denize yumuşak geçiş.
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, SEA)
	var top := Rect2(Vector2.ZERO, Vector2(size.x, size.y * 0.42))
	draw_rect(top, SKY)
	draw_rect(Rect2(0, size.y * 0.42 - 6.0, size.x, 12.0), Color(SKY.lerp(SEA, 0.5)))


func _draw_island() -> void:
	var area := _map.size
	var center := Vector2(area.x * 0.5, area.y * 0.53)
	var radii := Vector2(area.x * 0.52, area.y * 0.5)
	_ellipse(center + Vector2(0, 14), radii, Color(Ui.INK, 0.25))
	_ellipse(center, radii + Vector2(8, 8), GRASS_EDGE)
	_ellipse(center, radii, GRASS)
	# Yollar: Kale'den aşağı ve yanlara.
	var road := 34.0
	var kale := _place("kale")
	var cross_y := area.y * 0.55
	_road(Vector2(kale.x, kale.y + 40.0), Vector2(kale.x, area.y * 0.9), road)
	_road(Vector2(area.x * 0.12, cross_y), Vector2(area.x * 0.88, cross_y), road)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 64:
		var angle := TAU * float(i) / 64.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	_map.draw_colored_polygon(points, color)


func _road(from: Vector2, to: Vector2, width: float) -> void:
	_map.draw_line(from, to, Color("c9ad6e"), width + 8.0, true)
	_map.draw_line(from, to, SAND, width, true)
	_map.draw_circle(from, width * 0.5 + 4.0, Color("c9ad6e"))
	_map.draw_circle(to, width * 0.5 + 4.0, Color("c9ad6e"))
	_map.draw_circle(from, width * 0.5, SAND)
	_map.draw_circle(to, width * 0.5, SAND)


func _place(id: String) -> Vector2:
	var at: Vector2 = PLACES.get(id, Vector2(0.5, 0.5))
	return Vector2(_map.size.x * at.x, _map.size.y * at.y)


func _build_top() -> void:
	_top = Ui.hbox(16)
	_top.name = "Top"
	add_child(_top)
	var back := Ui.button("‹", ButtonSkin.Role.NEUTRAL, 44)
	back.name = "KingdomBack"
	back.custom_minimum_size = Vector2(68, 62)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	_top.add_child(back)
	var title := Ui.text("Krallığın", 40, Color.WHITE, true)
	Ui.outline(title, 8)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(title)
	var pill := Ui.panel(Ui.padded(Ui.dark_box(20.0, 0.9), 16, 4, 16, 6))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kale_pill = Ui.text("", 20, Color.WHITE, true)
	pill.add_child(_kale_pill)
	_top.add_child(pill)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(spacer)
	_resources = Ui.hbox(10)
	_resources.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_resources)


func _layout() -> void:
	var left := SafeArea.left
	var right := SafeArea.right
	_top.position = Vector2(left + 12.0, SafeArea.top_margin(12.0))
	_top.size = Vector2(size.x - left - right - 24.0, 70)
	var top := SafeArea.top_margin(TOP_BAR)
	var bottom := SafeArea.bottom_margin(14.0)
	var panel_x := size.x - right - PANEL_WIDTH - 16.0
	_panel.position = Vector2(panel_x, top)
	_panel.size = Vector2(PANEL_WIDTH, size.y - top - bottom)
	_map.position = Vector2(left + 10.0, top + 6.0)
	_map.size = Vector2(panel_x - left - 30.0, size.y - top - bottom - 12.0)
	_status.position = Vector2(_map.position.x, size.y - bottom - 36.0)
	_status.size = Vector2(_map.size.x, 30)
	for id: String in _plots:
		var root: Control = _plots[id]["root"]
		root.position = _place(id) - PLOT * 0.5
	_map.queue_redraw()
	queue_redraw()


# --- Binalar ---

func _make_plot(id: String) -> Dictionary:
	var entry := KingdomRules.building(id)
	var root := Control.new()
	root.name = "Plot_" + id
	root.custom_minimum_size = PLOT
	root.size = PLOT
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var house := Button.new()
	house.name = "Building_" + id
	house.flat = true
	house.focus_mode = Control.FOCUS_NONE
	house.size = PLOT
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		house.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	house.pressed.connect(func() -> void:
		Sfx.play(&"ui_tap")
		_selected = id
		_refresh(true))
	root.add_child(house)
	var roof := Color(str(entry.get("roof", "7b5ce6")))
	var body := Color(str(entry.get("body", "a98bff")))
	var icon := _icon(str(entry.get("icon", "star")))
	house.draw.connect(func() -> void: _draw_house(house, id, roof, body, icon))

	var label := Ui.text(str(entry.get("name", id)), 22, Color.WHITE, true)
	Ui.outline(label, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-40, PLOT.y + 2.0)
	label.size = Vector2(PLOT.x + 80, 30)
	root.add_child(label)

	var badge := Ui.panel(Ui.box(Ui.GOLD, Ui.INK, 20.0, 4.0))
	badge.custom_minimum_size = Vector2(40, 40)
	badge.position = Vector2(PLOT.x - 32.0, -6.0)
	var level := Ui.text("", 22, Ui.INK, true)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(level)
	root.add_child(badge)

	var bubble := Ui.button("", ButtonSkin.Role.NEUTRAL, 20)
	bubble.name = "Collect_" + id
	bubble.custom_minimum_size = Vector2(118, 50)
	bubble.position = Vector2((PLOT.x - 118.0) * 0.5, -58.0)
	bubble.visible = false
	bubble.pressed.connect(_collect.bind(id))
	root.add_child(bubble)

	var timer := Ui.panel(Ui.padded(Ui.dark_box(16.0, 0.92), 12, 2, 12, 4))
	timer.position = Vector2(PLOT.x * 0.5 - 60.0, PLOT.y * 0.5 - 4.0)
	timer.custom_minimum_size = Vector2(120, 0)
	timer.visible = false
	var timer_text := Ui.text("", 18, Color.WHITE, true)
	timer_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.add_child(timer_text)
	root.add_child(timer)
	return {"root": root, "house": house, "label": label, "badge": badge, "level": level,
		"bubble": bubble, "timer": timer, "timer_text": timer_text}


func _icon(icon_name: String) -> Texture2D:
	if icon_name == "crow":
		return CROW
	var texture := ItemIcons.named(icon_name)
	return texture if texture != null else Ui.icon(icon_name)


## Bina: renkli çatı, gövde ve içinde simge. Kilitli arsa kesik çizgili çerçeve,
## kurulmamış bina soluk; seçili binanın çevresinde altın çerçeve.
func _draw_house(house: Button, id: String, roof: Color, body: Color, icon: Texture2D) -> void:
	var locked := not KingdomRules.unlocked(_state, id)
	var built := KingdomRules.level_of(_state, id) > 0
	if locked:
		var frame := Rect2(14, 30, PLOT.x - 28, PLOT.y - 44)
		_dashed_rect(house, frame, Color(Color.WHITE, 0.85))
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(GRASS_EDGE, 0.5)
		fill.set_corner_radius_all(22)
		fill.draw(house.get_canvas_item(), frame.grow(-4))
		var lock := Ui.icon("lock")
		house.draw_texture_rect(lock, Rect2(PLOT.x * 0.5 - 18, PLOT.y * 0.5 - 14, 36, 36), false, Color.WHITE)
		return
	var alpha := 1.0 if built else 0.55
	var selected := _selected == id
	var body_rect := Rect2(20, 52, PLOT.x - 40, PLOT.y - 58)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(Ui.INK, 0.35 * alpha)
	shadow.set_corner_radius_all(18)
	shadow.draw(house.get_canvas_item(), body_rect.grow(4).grow_individual(0, 0, 0, 8))
	var wall := StyleBoxFlat.new()
	wall.bg_color = Color(body, alpha)
	wall.border_color = Color(Ui.GOLD if selected else Ui.INK, alpha)
	wall.set_border_width_all(7 if selected else 5)
	wall.set_corner_radius_all(18)
	wall.draw(house.get_canvas_item(), body_rect)
	var roof_rect := Rect2(8, 20, PLOT.x - 16, 50)
	var top := StyleBoxFlat.new()
	top.bg_color = Color(roof, alpha)
	top.border_color = Color(Ui.INK, alpha)
	top.set_border_width_all(5)
	top.corner_radius_top_left = 40
	top.corner_radius_top_right = 40
	top.corner_radius_bottom_left = 10
	top.corner_radius_bottom_right = 10
	top.draw(house.get_canvas_item(), roof_rect)
	if icon != null:
		var icon_size := 62.0
		house.draw_texture_rect(icon, Rect2(PLOT.x * 0.5 - icon_size * 0.5, 72, icon_size, icon_size),
				false, Color(1, 1, 1, alpha))
	if not built:
		var plus := Ui.icon("arrow_up")
		house.draw_texture_rect(plus, Rect2(PLOT.x * 0.5 - 14, 28, 28, 28), false, Color.WHITE)


func _dashed_rect(canvas: Control, rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var length := a.distance_to(b)
		var step := 14.0
		var t := 0.0
		while t < length:
			canvas.draw_line(a.lerp(b, t / length), a.lerp(b, minf(t + step * 0.6, length) / length), color, 5.0)
			t += step


# --- Açma, kapama, yenileme ---

func open() -> void:
	_status.text = ""
	visible = true
	_layout()
	_refresh(true)
	Sfx.play(&"ui_open")
	if not LocalProfile.reduce_effects:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play(&"ui_close")
	closed.emit()


func is_open() -> bool:
	return visible


## Binayı seçer (testler ve ekran görüntüsü aracı için).
func select(id: String) -> void:
	_selected = id
	_refresh(true)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if _clock >= 1.0:
		_clock = 0.0
		_refresh(false)


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


## Kayıttan durumu yeniden okur. Panel yalnızca bir şey değişince yeniden
## kurulur; sayaçlar her saniye güncellenir.
func _refresh(force: bool) -> void:
	var now := _now()
	_state = KingdomRules.state_of(Backend.progress, now)
	_kale_pill.text = "Kale Seviye %d" % KingdomRules.level_of(_state, "kale")
	for id: String in _plots:
		_update_plot(id, now)
	var signature := "%s|%s|%s|%d|%s" % [_state["levels"], _state["upgrade"], _selected, Backend.gold,
			LootRules.materials_of(Backend.progress)]
	for id in KingdomRules.ids():
		signature += "|%d" % KingdomRules.pending(_state, id, now)
	if force or signature != _signature:
		_signature = signature
		_rebuild_resources()
		_rebuild_panel(now)
	elif not KingdomRules.upgrading(_state).is_empty():
		_rebuild_panel(now)


func _update_plot(id: String, now: int) -> void:
	var plot: Dictionary = _plots[id]
	var level := KingdomRules.level_of(_state, id)
	var unlocked := KingdomRules.unlocked(_state, id)
	(plot["badge"] as Control).visible = unlocked and level > 0
	(plot["level"] as Label).text = str(level)
	var label: Label = plot["label"]
	label.text = KingdomRules.display_name(id) if unlocked \
			else "Kale %d'te açılır" % int(KingdomRules.building(id).get("needs_kale", 0))
	var upgrade := KingdomRules.upgrading(_state)
	var busy := not upgrade.is_empty() and str(upgrade["id"]) == id
	(plot["timer"] as Control).visible = busy
	if busy:
		(plot["timer_text"] as Label).text = "⏱ " + _duration(KingdomRules.seconds_left(_state, now))
	var bubble: Button = plot["bubble"]
	var amount := KingdomRules.pending(_state, id, now)
	bubble.visible = amount > 0 and not busy
	if bubble.visible:
		var gold := str(KingdomRules.building(id).get("stat", "")) == "gold_per_hour"
		bubble.text = "+%d" % amount
		bubble.icon = ItemIcons.named("coin") if gold else ItemIcons.for_material("diken_lifi")
		bubble.expand_icon = false
		bubble.add_theme_constant_override("icon_max_width", 28)
	(plot["house"] as Button).queue_redraw()


func _rebuild_resources() -> void:
	for child in _resources.get_children():
		child.queue_free()
	_resources.add_child(_chip(ItemIcons.named("coin"), Ui.number(maxi(Backend.gold, 0))))
	var materials := LootRules.materials_of(Backend.progress)
	for id in ["diken_lifi", "yosun_kabugu", "bogurtlen_taci_parcasi"]:
		_resources.add_child(_chip(ItemIcons.for_material(id), str(int(materials.get(id, 0)))))


func _chip(texture: Texture2D, value: String) -> Control:
	var chip := Ui.panel(Ui.padded(Ui.dark_box(24.0, 0.9), 10, 4, 18, 4))
	var row := Ui.hbox(8)
	chip.add_child(row)
	row.add_child(ItemIcons.small(texture, 34.0))
	var text := Ui.text(value, 24, Color.WHITE, true)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	return chip


# --- Panel ---

func _rebuild_panel(now: int) -> void:
	for child in _panel_box.get_children():
		_panel_box.remove_child(child)
		child.queue_free()
	var id := _selected
	var entry := KingdomRules.building(id)
	var level := KingdomRules.level_of(_state, id)
	var top_level := KingdomRules.max_level(id)
	var head := Ui.text("%s  ·  Sv %d" % [entry.get("name", id), level], 30, Ui.INK, true)
	head.name = "PanelTitle"
	_panel_box.add_child(head)
	var text := Ui.text(str(entry.get("text", "")), 18, Color("4a3d6e"), true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_box.add_child(text)
	_panel_box.add_child(_divider())

	var next := level + 1
	var value_now := KingdomRules.describe_value(id, level) if level > 0 else "—"
	if level < top_level:
		_panel_box.add_child(_row(KingdomRules.stat_title(id), value_now, KingdomRules.describe_value(id, next)))
	else:
		_panel_box.add_child(_row(KingdomRules.stat_title(id), value_now, ""))
	if KingdomRules.is_producer(id) and level > 0:
		_panel_box.add_child(_row("Depo", "%d / %d" % [KingdomRules.pending(_state, id, now),
				KingdomRules.capacity(_state, id)], ""))

	var upgrade := KingdomRules.upgrading(_state)
	var busy_here := not upgrade.is_empty() and str(upgrade["id"]) == id
	if busy_here:
		var left := KingdomRules.seconds_left(_state, now)
		var total := maxi(int(KingdomRules.next_cost(id, level).get("seconds", 1)), 1)
		_panel_box.add_child(_row("Yükseliyor", "Sv %d" % int(upgrade["to"]), ""))
		var bar := UiBar.new(18.0, Color("5fcf6a"))
		bar.ratio = clampf(1.0 - float(left) / float(total), 0.0, 1.0)
		_panel_box.add_child(bar)
		_panel_box.add_child(_row("Kalan süre", _duration(left), ""))
	elif level < top_level:
		var cost := KingdomRules.next_cost(id, level)
		_panel_box.add_child(_row("Süre", _duration(int(cost["seconds"])) if int(cost["seconds"]) > 0 else "Hemen", ""))
		_panel_box.add_child(_cost_row(cost))
		var materials := LootRules.materials_of(Backend.progress)
		var error := KingdomRules.upgrade_error(_state, id, Backend.gold, materials, now)
		var label := "İnşa et" if level == 0 else "Yükselt"
		var button := Ui.button(label if error == "" else error,
				ButtonSkin.Role.POSITIVE if error == "" else ButtonSkin.Role.QUIET, 28)
		button.name = "UpgradeBuilding"
		button.custom_minimum_size = Vector2(0, 70)
		button.disabled = error != ""
		button.pressed.connect(_upgrade.bind(id))
		_panel_box.add_child(button)
	else:
		_panel_box.add_child(_row("En yüksek seviyede", "", ""))

	if KingdomRules.is_producer(id) and KingdomRules.pending(_state, id, now) > 0 and not busy_here:
		var take := Ui.button("Topla", ButtonSkin.Role.NEUTRAL, 24)
		take.name = "CollectPanel"
		take.custom_minimum_size = Vector2(0, 54)
		take.pressed.connect(_collect.bind(id))
		_panel_box.add_child(take)

	if id == "kutuphane":
		var book := Ui.button("Masal Defteri", ButtonSkin.Role.NEUTRAL, 24)
		book.name = "TaleBookButton"
		book.custom_minimum_size = Vector2(0, 54)
		book.pressed.connect(func() -> void: _tale_book.open_book(Backend.progress))
		_panel_box.add_child(book)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_box.add_child(spacer)
	var note := Ui.text("Krallık binaları yalnızca av ve ekonomiyi etkiler, düelloda geçerli değildir. Tek inşaatçın var.",
			16, Color("7a6a9a"), true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_box.add_child(note)


func _divider() -> Control:
	var line := ColorRect.new()
	line.color = Color("e2d2a8")
	line.custom_minimum_size = Vector2(0, 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _row(title: String, value: String, next: String) -> Control:
	var row := Ui.hbox(8)
	var name_label := Ui.text(title, 21, Ui.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	if value != "":
		row.add_child(Ui.text(value, 21, Ui.INK, true))
	if next != "":
		row.add_child(Ui.text("→ " + next, 21, GREEN_TEXT, true))
	return row


func _cost_row(cost: Dictionary) -> Control:
	var row := Ui.hbox(12)
	row.name = "BuildingCost"
	var materials := LootRules.materials_of(Backend.progress)
	row.add_child(_cost_item(ItemIcons.named("coin"), int(cost["gold"]), Backend.gold))
	var needed: Dictionary = cost["materials"]
	for id: String in needed.keys():
		row.add_child(_cost_item(ItemIcons.for_material(id), int(needed[id]), int(materials.get(id, 0))))
	return row


func _cost_item(texture: Texture2D, amount: int, have: int) -> Control:
	var item := Ui.hbox(4)
	item.add_child(ItemIcons.small(texture, 34.0))
	item.add_child(Ui.text(Ui.number(amount), 22, Ui.INK if have >= amount else Color("d1453b"), true))
	return item


## "2 sa 15 dk", "12 dk", "40 sn".
static func _duration(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	if seconds >= 3600:
		var minutes := (seconds % 3600) / 60
		return "%d sa" % (seconds / 3600) + (" %d dk" % minutes if minutes > 0 else "")
	if seconds >= 60:
		return "%d dk" % ceili(seconds / 60.0)
	return "%d sn" % seconds


# --- İşlemler ---

func _upgrade(id: String) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("kingdom_upgrade", {"building": id})
	_busy = false
	var error := str(result.get("error", ""))
	_status.text = error if error != "" else "%s yükseliyor" % KingdomRules.display_name(id)
	_refresh(true)


func _collect(id: String) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("kingdom_collect", {"building": id})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
	elif result.has("gold"):
		_status.text = "+%d altın toplandı" % int(result["gold"])
		Sfx.play(&"coin")
	else:
		var total := 0
		for amount: Variant in (result.get("materials", {}) as Dictionary).values():
			total += int(amount)
		_status.text = "+%d malzeme toplandı" % total
	_refresh(true)
