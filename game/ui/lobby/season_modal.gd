class_name SeasonModal
extends Control
## Sezon Yolu (battle pass) ekranı, "kasaba yolu" düzeni (Kaan, 2026-12-09):
##   - Ödüller sekmesi tam ekran bir SeasonRoad: yandan kayan 3B kasaba, yolda
##     basamak başına parlak ödül küresi (ücretsiz), altında Kraliyet kartı,
##     altta büyük numaralı sayfa düğmeleri.
##   - Üstte geri düğmesi, Ödüller / Görevler sekmeleri, YP çubuğu, altın,
##     Mavi Tüy ve Mavi Elmas; sağ altta Kraliyet Yolu düğmesi.
## Alınabilir ödülün küresi parlar, altında "AL" durur; dokununca ödül alınır ve
## sandık açılışı (ChestOpening) gösterilir.
##
## Ödülü kayıt yazar (Backend.season); ekran yalnızca gösterir.
## PLACEHOLDER (TEST MODU): Kraliyet Yolu gerçek satın alma olmadan test
## düğmesiyle açılır; sunucu ve mağaza doğrulaması hosting ile gelecek.

signal chest_opened(title: String, chest_id: String, cards: Array)
signal closed()
## Görevler sekmesinde "Git": ilgili moda gidilsin ("hunt" ya da "duel").
signal go_requested(target: String)

const TOP_BAR: float = 96.0

var _state: Dictionary = {}
var _today: String = ""
var _busy: bool = false
var _subtitle: Label
var _points_bar: UiBar
var _points_label: Label
var _next_label: Label
var _gold_label: Label
var _road: SeasonRoad
var _rewards: Control
var _quests: QuestPanel
var _tabs: Array[Button] = []
var _currency_labels: Dictionary = {}
var _royal_button: Button
var _status: Label
var _top: HBoxContainer
var _body: Control


func _init() -> void:
	name = "SeasonModal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Lobi rozetleri (z_index 5) ve Sezon Yolu eli (4) bu ekranın üstüne taşmasın.
	z_index = UiModal.Z_INDEX
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var back := TextureRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Şeker 2.0: menülerle aynı mavi zemin (eski mor ekran ayrı bir oyun gibi duruyordu).
	back.texture = _gradient(Color("3f8ff0"), Color("1d2a78"))
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var clouds := DriftClouds.new([["cloud_a", 0.16, 0.2, 300.0, 5.0], ["cloud_b", 0.52, 0.11, 190.0, 8.0],
		["cloud_a", 0.86, 0.3, 240.0, 6.0], ["cloud_b", 0.34, 0.93, 220.0, -5.0], ["cloud_a", 0.74, 0.9, 320.0, -4.0]], 0.2)
	clouds.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(clouds)

	_build_top()
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_build_road()
	_build_quests()

	_status = Ui.text("", 20, Color.WHITE, true)
	_status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_status.offset_top = -40
	_status.offset_bottom = -10
	Ui.outline(_status, 5)
	add_child(_status)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))
	Backend.gold_changed.connect(func(gold: int) -> void: _gold_label.text = Ui.number(maxi(gold, 0)))
	resized.connect(_layout)


func _build_top() -> void:
	_top = Ui.hbox(10)
	_top.name = "Top"
	add_child(_top)
	var back := Ui.icon_button("chevron_left", ButtonSkin.Role.NEUTRAL, 68.0, 30.0)
	back.name = "Back"
	back.pressed.connect(close)
	_top.add_child(back)
	var titles := Ui.vbox(-6)
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(titles)
	var title := Ui.text("SEZON YOLU", 34, Color.WHITE, true)
	Ui.outline(title, 7)
	titles.add_child(title)
	_subtitle = Ui.text("", 17, Color.WHITE, true)
	Ui.outline(_subtitle, 5)
	titles.add_child(_subtitle)

	var tabs := Ui.hbox(0)
	tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(8, 0)
	_top.add_child(gap)
	_top.add_child(tabs)
	for entry: Array in [["Rewards", "Ödüller"], ["Quests", "Görevler"]]:
		var tab := Ui.button(entry[1], ButtonSkin.Role.QUIET, 22)
		tab.name = "Tab" + entry[0]
		tab.custom_minimum_size = Vector2(132, 52)
		var index := _tabs.size()
		tab.pressed.connect(func() -> void: _show_tab(index))
		tabs.add_child(tab)
		_tabs.append(tab)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(spacer)
	var yp := UiArt.picture(load("res://assets/ui/rewards/star_gold.png") as Texture2D, Vector2(54, 54))
	yp.name = "PointsStar"
	yp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var yp_text := Ui.text("YP", 16, Ui.INK, true)
	yp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	yp_text.offset_top = 4.0
	yp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yp.add_child(yp_text)
	_top.add_child(yp)
	var bar_box := Control.new()
	bar_box.custom_minimum_size = Vector2(170, 30)
	bar_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(bar_box)
	_points_bar = UiBar.new(30.0, Color("5fd06a"))
	_points_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_box.add_child(_points_bar)
	_points_label = Ui.text("", 17, Color.WHITE, true)
	_points_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(_points_label, 4)
	bar_box.add_child(_points_label)
	var next := UiArt.sprite("medal_gold", Vector2(56, 56))
	next.name = "NextTier"
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next_label = Ui.text("", 22, Color.WHITE, true)
	_next_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(_next_label, 5)
	next.add_child(_next_label)
	_top.add_child(next)
	var gold := Ui.panel(Ui.padded(Ui.dark_box(26.0, 1.0), 8, 4, 18, 4))
	gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gold_row := Ui.hbox(8)
	gold.add_child(gold_row)
	gold_row.add_child(Ui.icon_rect("coin", 32.0))
	_gold_label = Ui.text("", 22, Color.WHITE, true)
	gold_row.add_child(_gold_label)
	_top.add_child(gold)
	for id: String in ["feathers", "gems"]:
		var pill := Ui.panel(Ui.padded(Ui.dark_box(26.0, 1.0), 6, 2, 16, 2))
		pill.name = "Wallet_" + id
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pill_row := Ui.hbox(6)
		pill.add_child(pill_row)
		pill_row.add_child(UiArt.picture(load(WalletRules.texture_path(id)) as Texture2D, Vector2(38, 38)))
		var amount := Ui.text("0", 22, Color.WHITE, true)
		pill_row.add_child(amount)
		_currency_labels[id] = amount
		_top.add_child(pill)


func _build_road() -> void:
	_rewards = Control.new()
	_rewards.name = "Rewards"
	_rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_rewards)
	_road = SeasonRoad.new()
	_road.set_anchors_preset(Control.PRESET_FULL_RECT)
	_road.tier_pressed.connect(_on_tier)
	_rewards.add_child(_road)
	_royal_button = Ui.button("KRALİYET YOLU", ButtonSkin.Role.PRIMARY, 22)
	_royal_button.name = "UnlockRoyal"
	_royal_button.custom_minimum_size = Vector2(230, 64)
	_royal_button.pressed.connect(_unlock_royal)
	_rewards.add_child(_royal_button)


## Görevler sekmesi: günlük, haftalık, başarımlar ve günün sandığı (bkz. QuestPanel).
func _build_quests() -> void:
	_quests = QuestPanel.new()
	_quests.visible = false
	_body.add_child(_quests)
	_quests.claimed.connect(func(title: String, chest_id: String, cards: Array) -> void:
		chest_opened.emit(title, chest_id, cards))
	_quests.go_requested.connect(func(target: String) -> void:
		close()
		go_requested.emit(target))


func _layout() -> void:
	var left := SafeArea.left
	var right := SafeArea.right
	_top.position = Vector2(left, SafeArea.top_margin(10.0))
	_top.size = Vector2(size.x - left - right, 70)
	var top := SafeArea.top_margin(TOP_BAR + 8.0)
	_body.position = Vector2(left, top)
	_body.size = Vector2(size.x - left - right, size.y - top - SafeArea.bottom_margin(16.0))
	# Kasaba yolu kenardan kenara uzanır (güvenli alan yalnızca düğmeleri iter);
	# üst çubuğun altından ekranın dibine kadar.
	var road_top := SafeArea.top_margin(TOP_BAR)
	_rewards.position = Vector2(-left, road_top - top)
	_rewards.size = Vector2(size.x, size.y - road_top)
	_royal_button.size = _royal_button.custom_minimum_size
	_royal_button.position = Vector2(size.x - right - _royal_button.size.x - 16.0,
		_rewards.size.y - SeasonRoad.NAV_H + (SeasonRoad.NAV_H - _royal_button.size.y) * 0.5)
	# Görevler sekmesi bütün genişliği kullanır (sezon kartı gizlenir).
	_quests.position = Vector2.ZERO
	_quests.size = Vector2(_body.size.x, _body.size.y)


## `tab`: 0 Ödüller, 1 Görevler.
func open(tab: int = 0) -> void:
	show_progress(Backend.progress)
	_gold_label.text = Ui.number(maxi(Backend.gold, 0))
	_show_tab(tab)
	visible = true
	_layout()
	Sfx.play(&"ui_open")
	if not LocalProfile.reduce_effects:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	_scroll_to_current.call_deferred()
	LocalProfile.season_hint_seen = true
	LocalProfile.save()


func close() -> void:
	if not visible:
		return
	visible = false
	Sfx.play(&"ui_close")
	closed.emit()


func is_open() -> bool:
	return visible


func _show_tab(index: int) -> void:
	for i in _tabs.size():
		Ui.set_button_role(_tabs[i], ButtonSkin.Role.PRIMARY if i == index else ButtonSkin.Role.QUIET)
	_rewards.visible = index == 0
	_quests.visible = index == 1


## Kaydı gösterir. `today` testler için ("" bugün, UTC).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = SeasonRules.state_of(progress, _today)
	var index := int(_state["index"])
	var points := int(_state["points"])
	var reached := SeasonRules.tier_for_points(points)
	var step := SeasonRules.tier_progress(points)
	var days := SeasonRules.days_left(_today)
	_subtitle.text = "%s  ·  %d gün kaldı" % [SeasonRules.season_name(index), days]
	_points_bar.ratio = float(step[0]) / float(maxi(step[1], 1))
	_points_label.text = "%d / %d" % [step[0], step[1]] if reached < SeasonRules.tier_count() else "Yol tamam"
	_next_label.text = str(mini(reached + 1, SeasonRules.tier_count()))

	var royal := bool(_state["royal"])
	_royal_button.text = "KRALİYET AÇIK" if royal else "KRALİYET YOLU"
	_royal_button.disabled = royal or not Backend.test_mode()
	_quests.show_progress(progress, today)
	Ui.set_button_role(_royal_button, ButtonSkin.Role.POSITIVE if royal else ButtonSkin.Role.PRIMARY)
	for id: String in _currency_labels:
		(_currency_labels[id] as Label).text = Ui.number(WalletRules.amount(progress, id))
	_road.show_state(_state, reached)


## İlk alınabilir basamağa (yoksa ulaşılan basamağa) kayar.
func _scroll_to_current() -> void:
	var reached := SeasonRules.tier_for_points(int(_state.get("points", 0)))
	var target := maxi(reached, 1)
	for tier in range(1, reached + 1):
		if SeasonRules.can_claim(_state, tier, "free") or SeasonRules.can_claim(_state, tier, "royal"):
			target = tier
			break
	_road.scroll_to_tier(target)


## Sandık ödülünün "Ne çıkar?" penceresi (ilk dokunuşta kurulur).
var _odds: ChestOddsModal


func _on_tier(track: String, tier: int) -> void:
	if SeasonRules.can_claim(_state, tier, track):
		_claim(track, tier)
	else:
		_explain(track, tier, SeasonRules.tier_for_points(int(_state.get("points", 0))))
		# Alınamayan sandık ödülüne dokununca içinden ne çıkabileceği görünür.
		var reward := SeasonRules.reward(tier, track)
		if str(reward.get("type", "")) == "chest":
			if _odds == null:
				_odds = ChestOddsModal.new()
				add_child(_odds)
			_odds.open_for(str(reward.get("chest", "")))


func _explain(track: String, tier: int, reached: int) -> void:
	if (_state.get("claimed_" + track, []) as Array).has(tier):
		_status.text = "Bu ödülü aldın."
	elif track == "royal" and not bool(_state.get("royal", false)):
		_status.text = "Kraliyet Yolu ödülü: önce Kraliyet Yolu'nu aç."
	elif tier > reached:
		_status.text = "Basamak %d'e ulaşınca alınır." % tier


func _claim(track: String, tier: int) -> void:
	if _busy:
		return
	_busy = true
	_status.text = ""
	var result: Dictionary = await Backend.season("claim_tier",
		{"track": track, "tier": tier, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var chest := str(result.get("chest", ""))
	var title := ChestRules.display_name(chest).to_upper() if chest != "" \
		else "BASAMAK %d ÖDÜLÜ" % tier
	chest_opened.emit(title, chest, result.get("cards", []))


func _unlock_royal() -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("unlock_royal")
	_busy = false
	_status.text = str(result.get("error", ""))


static func _gradient(from: Color, to: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.3, 0.2)
	texture.fill_to = Vector2(1.1, 1.1)
	texture.width = 256
	texture.height = 128
	return texture
