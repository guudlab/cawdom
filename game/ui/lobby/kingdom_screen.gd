class_name KingdomScreen
extends Control
## Krallık ekranı (tam ekran): 3B adada binalar (Kale ortada, çevresinde
## Altın Madeni, Demirci, Avcı Kampı, Kütüphane ve Kale 4'te açılan Karga
## Yuvası; KingdomDiorama). Binaya dokununca sağdaki panel seviyesini, etkisini
## (şimdi → sonra), süresini ve maliyetini gösterir; "Yükselt" tek inşaatçıyla
## yükseltir. Üreten binaların üstündeki balona dokununca depo toplanır.
##
## Kural ve kayıt KingdomRules / TestSave'dedir (Backend.season); ekran yalnızca
## gösterir. PLACEHOLDER (TEST MODU): kayıt cihazda; Nakama tarafı hosting ile.

signal closed()

## Üst çubuktaki malzeme sayaçlarının sırası (altından sonra).
const RESOURCE_MATERIALS: Array[String] = ["diken_lifi", "yosun_kabugu", "bogurtlen_taci_parcasi"]

const TOP_BAR: float = 96.0
const PANEL_WIDTH: float = 390.0
## Binaya dokunma alanı (tabanın üstünde).
const TAP: Vector2 = Vector2(150, 150)
const GREEN_TEXT: Color = Color("2f9e44")

var _state: Dictionary = {}
var _selected: String = "kale"
var _busy: bool = false
var _signature: String = ""
var _clock: float = 0.0
var _diorama: KingdomDiorama
var _overlay: Control
var _plots: Dictionary = {}
var _panel: PanelContainer
var _panel_box: VBoxContainer
var _top: HBoxContainer
var _kale_pill: Label
var _resources: HBoxContainer
var _status: Label
## Kütüphane'deki Masal Defteri (Kuzgun Tacı'nın hikâyesi).
var _tale_book: TaleBook
## Parmaklar: dokunuş sırası -> konum (yakınlaştırma ve kaydırma).
var _touches: Dictionary = {}
## Bu dokunuşta parmak eşiği aştı mı (aştıysa bırakınca bina seçilmez).
var _dragged: bool = false
var _press_at: Vector2 = Vector2.ZERO
## Parmak bu kadar piksel kayınca dokunma değil kaydırma sayılır.
const DRAG_START: float = 14.0


func _init() -> void:
	name = "KingdomScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Lobi rozetleri (z_index 5) ve Sezon Yolu eli (4) bu ekranın üstüne taşmasın.
	z_index = UiModal.Z_INDEX
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_diorama = KingdomDiorama.new()
	_diorama.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_diorama)
	_overlay = Control.new()
	_overlay.name = "Island"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	# Dokunma alanları altta, adlar ve balonlar üstte: komşu binanın dokunma
	# alanı balonu örtmesin.
	var taps := Control.new()
	taps.name = "Taps"
	var labels := Control.new()
	labels.name = "Labels"
	for layer: Control in [taps, labels]:
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(layer)
	for id in KingdomRules.ids():
		var plot := _make_plot(id)
		taps.add_child(plot["house"])
		labels.add_child(plot["pill"])
		labels.add_child(plot["bubble"])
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
	var island := Rect2(left + 24.0, top + 24.0, panel_x - left - 48.0, size.y - top - bottom - 40.0)
	_status.position = Vector2(island.position.x, size.y - bottom - 36.0)
	_status.size = Vector2(island.size.x, 30)
	if is_open():
		_diorama.fit(island)
		_place_overlays()


## Ad, balon, sayaç ve dokunma alanını binaların ekrandaki yerine taşır.
func _place_overlays() -> void:
	for id: String in _plots:
		var plot: Dictionary = _plots[id]
		var at: Dictionary = _diorama.anchor(id)
		var base: Vector2 = at["base"]
		var peak: Vector2 = at["top"]
		var house: Button = plot["house"]
		var height := maxf(base.y - peak.y + 30.0, TAP.y)
		house.size = Vector2(TAP.x, height)
		house.position = Vector2(base.x - TAP.x * 0.5, base.y - height + 10.0)
		var pill: Control = plot["pill"]
		pill.reset_size()
		pill.position = Vector2(base.x - pill.size.x * 0.5, base.y + 2.0)
		var bubble: Control = plot["bubble"]
		bubble.reset_size()
		bubble.position = Vector2(peak.x - bubble.size.x * 0.5, peak.y - bubble.size.y - 14.0)


# --- Yakınlaştırma, kaydırma, dokunma ---

## Ada üstünde: tek parmak kaydırır, iki parmak (ya da fare tekerleği)
## yakınlaştırır; kaymadan bırakılan dokunuş binayı seçer. Panel, üst çubuk ve
## balonlar kendi dokunuşlarını alır.
func _input(event: InputEvent) -> void:
	if not is_open() or _tale_book.is_open():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _blocked(touch.position):
				return
			_touches[touch.index] = touch.position
			if _touches.size() == 1:
				_dragged = false
				_press_at = touch.position
			else:
				_dragged = true
		elif _touches.has(touch.index):
			_touches.erase(touch.index)
			if _touches.is_empty() and not _dragged:
				_tap(touch.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not _touches.has(drag.index):
			return
		var before: Vector2 = _touches[drag.index]
		if _touches.size() >= 2:
			var other := before
			for index: int in _touches:
				if index != drag.index:
					other = _touches[index]
					break
			var old_span := before.distance_to(other)
			var new_span := drag.position.distance_to(other)
			if old_span > 8.0:
				_diorama.zoom_by(new_span / old_span, (drag.position + other) * 0.5)
			_diorama.pan_by((before + other) * 0.5, (drag.position + other) * 0.5)
		else:
			if not _dragged and drag.position.distance_to(_press_at) < DRAG_START:
				return
			_dragged = true
			_diorama.pan_by(before, drag.position)
		_touches[drag.index] = drag.position
		_place_overlays()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var wheel := event as InputEventMouseButton
		if not wheel.pressed or _blocked(wheel.position):
			return
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			_diorama.zoom_by(1.12, wheel.position)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_diorama.zoom_by(1.0 / 1.12, wheel.position)
		else:
			return
		_place_overlays()
		get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		_diorama.zoom_by(magnify.factor, magnify.position)
		_place_overlays()


## Adanın ortasına doğru bir adım yakınlaştırır (ekran görüntüsü aracı ve testler).
func zoom_in() -> void:
	_diorama.zoom_by(1.6, _diorama.size * Vector2(0.36, 0.55))
	_place_overlays()


## Nokta panelin, üst çubuğun ya da görünen bir balonun üstünde mi?
func _blocked(point: Vector2) -> bool:
	if _panel.get_global_rect().has_point(point) or _top.get_global_rect().has_point(point):
		return true
	for id: String in _plots:
		var bubble: Control = _plots[id]["bubble"]
		if bubble.visible and bubble.get_global_rect().has_point(point):
			return true
	return false


## Kaymadan bırakılan dokunuş: altındaki binayı seçer (en öndeki kazanır).
func _tap(point: Vector2) -> void:
	var best := ""
	var best_y := -INF
	for id: String in _plots:
		var house: Control = _plots[id]["house"]
		var rect := house.get_global_rect()
		if rect.has_point(point) and rect.end.y > best_y:
			best = id
			best_y = rect.end.y
	if best != "":
		(_plots[best]["house"] as Button).pressed.emit()


# --- Binalar ---

func _make_plot(id: String) -> Dictionary:
	var house := Button.new()
	house.name = "Building_" + id
	house.flat = true
	house.focus_mode = Control.FOCUS_NONE
	# Dokunuşu ekran kendisi ayırır (dokunma mı, kaydırma mı; bkz. _input).
	house.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		house.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	house.pressed.connect(func() -> void:
		Sfx.play(&"ui_tap")
		_selected = id
		_diorama.bounce(id)
		_refresh(true))

	# Ad etiketi: koyu hap, solda seviye rozeti (kilitliyse kilit).
	var pill := PanelContainer.new()
	pill.name = "Label_" + id
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Ui.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var badge := Ui.panel(Ui.box(Ui.GOLD, Ui.INK, 15.0, 3.0))
	badge.custom_minimum_size = Vector2(30, 30)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var level := Ui.text("", 18, Ui.INK, true)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(level)
	row.add_child(badge)
	var lock := Ui.icon_rect("lock", 24.0)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lock)
	var label := Ui.text("", 20, Color.WHITE, true)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)

	# Toplama balonu: beyaz konuşma balonu, altında küçük kuyruk.
	var bubble := Button.new()
	bubble.name = "Collect_" + id
	bubble.focus_mode = Control.FOCUS_NONE
	bubble.visible = false
	var bubble_style := Ui.padded(Ui.box(Color("fffaf0"), Ui.INK, 18.0, 4.0), 12, 4, 16, 6)
	var bubble_down := bubble_style.duplicate() as StyleBoxFlat
	bubble_down.bg_color = Color("f1e3c4")
	for state_name in ["normal", "hover", "focus", "disabled"]:
		bubble.add_theme_stylebox_override(state_name, bubble_style)
	bubble.add_theme_stylebox_override("pressed", bubble_down)
	Ui.style_label(bubble, 22, Ui.INK, true)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		bubble.add_theme_color_override(color_name, Ui.INK)
	bubble.add_theme_constant_override("icon_max_width", 30)
	bubble.add_theme_constant_override("h_separation", 8)
	bubble.custom_minimum_size = Vector2(96, 48)
	bubble.pressed.connect(_collect.bind(id))
	var tail := Polygon2D.new()
	tail.color = Ui.INK
	tail.polygon = PackedVector2Array([Vector2(-13, -3), Vector2(13, -3), Vector2(0, 14)])
	var tail_fill := Polygon2D.new()
	tail_fill.color = Color("fffaf0")
	tail_fill.polygon = PackedVector2Array([Vector2(-8, -5), Vector2(8, -5), Vector2(0, 7)])
	tail.add_child(tail_fill)
	bubble.add_child(tail)
	bubble.resized.connect(func() -> void: tail.position = Vector2(bubble.size.x * 0.5, bubble.size.y - 1.0))
	return {"house": house, "pill": pill, "badge": badge, "level": level, "lock": lock,
		"label": label, "bubble": bubble}


## Etiketin rengi: seçili binada altın çerçeve, yükselen binada turuncu.
static func _pill_style(selected: bool, busy: bool) -> StyleBoxFlat:
	var style := Ui.padded(Ui.dark_box(20.0, 0.92), 6, 3, 16, 5)
	if busy:
		style.bg_color = Ui.GOLD_DARK
	style.border_color = Ui.GOLD_LIGHT if selected else Ui.INK
	style.set_border_width_all(4 if selected else 3)
	return style


# --- Açma, kapama, yenileme ---

func open() -> void:
	_status.text = ""
	visible = true
	_diorama.ensure_built()
	_touches.clear()
	_refresh(true)
	_layout()
	_diorama.reset_view()
	_place_overlays()
	Sfx.play(&"ui_open")
	if not LocalProfile.reduce_effects:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## Ada sahnesini açılışta önceden kurar (bkz. BootWarmup).
func prewarm() -> void:
	_diorama.ensure_built()
	# Binalar da kurulsun (modelleri yüklensin); açılışta yeniden tazelenir.
	_refresh(true)
	_diorama.prewarm()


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
	if _diorama.size.y > 0.0:
		_place_overlays()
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
	var upgrade := KingdomRules.upgrading(_state)
	var busy := not upgrade.is_empty() and str(upgrade["id"]) == id
	_diorama.set_building(id, level, not unlocked, busy)
	if _selected == id:
		_diorama.select(id)
	(plot["badge"] as Control).visible = unlocked and level > 0
	(plot["lock"] as Control).visible = not unlocked
	(plot["level"] as Label).text = str(level)
	var label: Label = plot["label"]
	if not unlocked:
		label.text = "Kale %d'te açılır" % int(KingdomRules.building(id).get("needs_kale", 0))
	elif busy:
		label.text = "%s · %s" % [KingdomRules.display_name(id), _duration(KingdomRules.seconds_left(_state, now))]
	else:
		label.text = KingdomRules.display_name(id)
	(plot["pill"] as PanelContainer).add_theme_stylebox_override("panel", _pill_style(_selected == id, busy))
	var bubble: Button = plot["bubble"]
	var amount := KingdomRules.pending(_state, id, now)
	bubble.visible = amount > 0 and not busy
	if bubble.visible:
		var gold := str(KingdomRules.building(id).get("stat", "")) == "gold_per_hour"
		bubble.text = "+%d" % amount
		bubble.icon = ItemIcons.named("coin") if gold else ItemIcons.for_material("diken_lifi")


func _rebuild_resources() -> void:
	for child in _resources.get_children():
		child.queue_free()
	_resources.add_child(_chip(ItemIcons.named("coin"), Ui.number(maxi(Backend.gold, 0))))
	var materials := LootRules.materials_of(Backend.progress)
	for id in RESOURCE_MATERIALS:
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
	# Uçuş, basılan balondan (yoksa ekranın ortasından) başlar.
	var from := get_global_rect().get_center()
	var pressed := find_child("Collect_" + id, true, false) as Control
	if pressed != null and pressed.is_visible_in_tree():
		from = pressed.get_global_rect().get_center()
	var result: Dictionary = await Backend.season("kingdom_collect", {"building": id})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		_refresh(true)
		return
	var texture: Texture2D
	var chip_index := 0
	if result.has("gold"):
		_status.text = "+%d altın toplandı" % int(result["gold"])
		texture = ItemIcons.named("coin")
	else:
		var total := 0
		var most := ""
		var materials: Dictionary = result.get("materials", {})
		for material_id: String in materials:
			total += int(materials[material_id])
			if most == "" or int(materials[material_id]) > int(materials[most]):
				most = material_id
		_status.text = "+%d malzeme toplandı" % total
		texture = ItemIcons.for_material(most) if most != "" else ItemIcons.named("crystal_green")
		chip_index = 1 + maxi(RESOURCE_MATERIALS.find(most), 0)
	_refresh(true)
	# Sayaçlar yeniden kurulup yerleşsin, sonra ikonlar oraya uçsun (bkz. RewardFx).
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var chips := _resources.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	var target: Control = chips[mini(chip_index, chips.size() - 1)] as Control if not chips.is_empty() else null
	var to := target.get_global_rect().get_center() if target != null else from + Vector2(0, -200)
	RewardFx.fly_icons(self, texture, from, to, 7, target)
