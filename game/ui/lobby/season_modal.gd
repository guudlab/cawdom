class_name SeasonModal
extends Control
## Sezon Yolu (battle pass) ekranı, tam ekran "Vitrin" düzeni (Kaan, 2026-12-04):
##   - Solda sezon kartı: Kraliyet Yolu'nun vitrin kostümü, kalan süre ve
##     Kraliyet Yolu'nu açma düğmesi.
##   - Sağda yatay kayan şerit: üstte büyük Kraliyet kartları, ortada basamak
##     yolu, altta küçük ücretsiz kartlar. Yol, madalyonlar ve bulutlar CC0
##     modellerden üretilmiş resimlerdir (bkz. UiArt); yolda seçili kahraman
##     oyuncunun geldiği yerde durur.
##   - Üstte geri düğmesi, Ödüller / Görevler sekmeleri, YP çubuğu ve altın.
## Alınabilir ödülün kartı parlar ve "TOPLA!" yazar; dokununca ödül alınır ve
## sandık açılışı (ChestOpening) gösterilir.
##
## Ödülü kayıt yazar (Backend.season); ekran yalnızca gösterir.
## PLACEHOLDER (TEST MODU): Kraliyet Yolu gerçek satın alma olmadan test
## düğmesiyle açılır; sunucu ve mağaza doğrulaması hosting ile gelecek.

signal chest_opened(title: String, chest_id: String, cards: Array)
signal closed()
## Görevler sekmesinde "Git": ilgili moda gidilsin ("hunt" ya da "duel").
signal go_requested(target: String)

const ROYAL_CARD: Vector2 = Vector2(176, 246)
const FREE_CARD: Vector2 = Vector2(140, 170)
const COLUMN: float = 190.0
const ROYAL_TOP: float = 16.0
const TRACK_Y: float = 316.0
const FREE_TOP: float = 378.0
## Yol resmi (assets/ui/art/road.png) yarı boyda döşenir: bir sütuna tam bir tekrar sığar.
const ROAD_SCALE: float = 0.5
## Henüz yürünmemiş yolun rengi (gölgede kalmış gibi).
const ROAD_AHEAD: Color = Color(0.4, 0.5, 0.82)
const MEDAL: float = 82.0
const WALKER: float = 96.0
const SEASON_CARD: Vector2 = Vector2(270, 592)
## Kart yüzü renkleri: [üst, alt, çerçeve].
const ROYAL_FACE: Array[Color] = [Color("9c88ff"), Color("6650e2"), Color("cfc4ff")]
const FREE_FACE: Array[Color] = [Color("d9efff"), Color("8cc4f5"), Color("f4fbff")]
const CLAIM_RIM: Color = Color("ffd76a")
const CARD_SHADER: Shader = preload("res://ui/lobby/reward_card.gdshader")
const LOCK_BADGE: Texture2D = preload("res://assets/ui/icons/lock_badge.svg")
const TOP_BAR: float = 96.0

var _state: Dictionary = {}
var _today: String = ""
var _busy: bool = false
var _subtitle: Label
var _points_bar: UiBar
var _points_label: Label
var _next_label: Label
var _gold_label: Label
var _scroll: ScrollContainer
var _strip: Control
var _rewards: Control
var _quests: QuestPanel
var _tabs: Array[Button] = []
var _season_card: PanelContainer
var _hero_art: TextureRect
var _costume_name: Label
var _costume_sub: Label
var _days_label: Label
var _royal_button: Button
var _status: Label
var _top: HBoxContainer
var _body: Control


func _init() -> void:
	name = "SeasonModal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	_build_season_card()
	_build_strip()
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
	_top = Ui.hbox(16)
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
	gap.custom_minimum_size = Vector2(24, 0)
	_top.add_child(gap)
	_top.add_child(tabs)
	for entry: Array in [["Rewards", "Ödüller"], ["Quests", "Görevler"]]:
		var tab := Ui.button(entry[1], ButtonSkin.Role.QUIET, 22)
		tab.name = "Tab" + entry[0]
		tab.custom_minimum_size = Vector2(150, 52)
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
	bar_box.custom_minimum_size = Vector2(240, 30)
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


func _build_season_card() -> void:
	var style := Ui.box(Color("f2ad33"), Ui.INK, 24.0, 6.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 8)
	_season_card = Ui.panel(style)
	_season_card.name = "SeasonCard"
	_season_card.custom_minimum_size = SEASON_CARD
	_season_card.clip_contents = true
	_body.add_child(_season_card)
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_card.add_child(layer)
	var glow := TextureRect.new()
	glow.texture = _radial(Color("ffe39a"), Color("c56a14"))
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(glow)
	var rays := SunRays.new(Color(1, 1, 1, 0.22), 420.0)
	rays.count = 22
	rays.glow = 0.0
	rays.position = Vector2(SEASON_CARD.x * 0.5, 250)
	layer.add_child(rays)

	var ribbon := Ui.panel(Ui.box(Color("e8483a"), Ui.INK, 0.0, 5.0))
	ribbon.position = Vector2(-6, 16)
	ribbon.size = Vector2(SEASON_CARD.x + 12, 46)
	layer.add_child(ribbon)
	var ribbon_text := Ui.text("KRALİYET YOLU", 24, Color.WHITE, true)
	ribbon_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(ribbon_text, 6)
	ribbon.add_child(ribbon_text)

	var days := Ui.panel(Ui.padded(Ui.dark_box(20.0, 1.0), 10, 3, 14, 4))
	days.position = Vector2(14, 72)
	layer.add_child(days)
	var days_row := Ui.hbox(6)
	days.add_child(days_row)
	days_row.add_child(Ui.icon_rect("clock", 22.0))
	_days_label = Ui.text("", 20, Color.WHITE, true)
	days_row.add_child(_days_label)

	# Vitrin kostümü çimen bir adacığın üstünde durur.
	var pedestal := UiArt.sprite("pedestal", Vector2(250, 146))
	pedestal.position = Vector2((SEASON_CARD.x - 250.0) * 0.5, 304)
	layer.add_child(pedestal)
	_hero_art = TextureRect.new()
	_hero_art.name = "Showcase"
	_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_art.position = Vector2(-20, 98)
	_hero_art.size = Vector2(SEASON_CARD.x + 40, 320)
	_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hero_art)

	_costume_name = Ui.text("", 26, Color.WHITE, true)
	_costume_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_costume_name.position = Vector2(0, 430)
	_costume_name.size = Vector2(SEASON_CARD.x, 34)
	Ui.outline(_costume_name, 6)
	layer.add_child(_costume_name)
	_costume_sub = Ui.text("", 16, Color.WHITE, true)
	_costume_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_costume_sub.position = Vector2(0, 464)
	_costume_sub.size = Vector2(SEASON_CARD.x, 24)
	Ui.outline(_costume_sub, 5)
	layer.add_child(_costume_sub)

	_royal_button = Ui.button("KRALİYETİ AÇ", ButtonSkin.Role.PRIMARY, 28)
	_royal_button.name = "UnlockRoyal"
	_royal_button.position = Vector2(18, SEASON_CARD.y - 94)
	_royal_button.size = Vector2(SEASON_CARD.x - 36, 72)
	_royal_button.pressed.connect(_unlock_royal)
	layer.add_child(_royal_button)


func _build_strip() -> void:
	_rewards = Control.new()
	_rewards.name = "Rewards"
	_rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_rewards)
	_scroll = ScrollContainer.new()
	_scroll.name = "Tiers"
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rewards.add_child(_scroll)
	_strip = Control.new()
	_strip.name = "Strip"
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_strip)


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
	var card_scale := minf(1.0, _body.size.y / (SEASON_CARD.y + 8.0))
	_season_card.scale = Vector2.ONE * card_scale
	_season_card.position = Vector2.ZERO
	_season_card.size = SEASON_CARD
	var strip_left := SEASON_CARD.x * card_scale + 24.0
	_rewards.position = Vector2(strip_left, 0)
	_rewards.size = Vector2(_body.size.x - strip_left + right, _body.size.y)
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
	_season_card.visible = index == 0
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
	_days_label.text = "%d gün" % days
	_points_bar.ratio = float(step[0]) / float(maxi(step[1], 1))
	_points_label.text = "%d / %d" % [step[0], step[1]] if reached < SeasonRules.tier_count() else "Yol tamam"
	_next_label.text = str(mini(reached + 1, SeasonRules.tier_count()))

	var royal := bool(_state["royal"])
	var showcase := _showcase_costume()
	_hero_art.texture = Ui.portrait(CostumeRules.hero_of(showcase) + "_full")
	_hero_art.material = CostumeLook.portrait_material(showcase)
	_costume_name.text = CostumeRules.display_name(showcase)
	_costume_sub.text = "sezon kostümü + %d ödül" % (SeasonRules.tier_count() - 1)
	_royal_button.text = "AÇIK" if royal else "KRALİYETİ AÇ"
	_royal_button.disabled = royal or not Backend.test_mode()
	_quests.show_progress(progress, today)
	Ui.set_button_role(_royal_button, ButtonSkin.Role.POSITIVE if royal else ButtonSkin.Role.PRIMARY)
	_rebuild(reached)


## Kraliyet şeridindeki ilk kostüm (vitrinde gösterilir).
static func _showcase_costume() -> String:
	for tier in range(1, SeasonRules.tier_count() + 1):
		var reward := SeasonRules.reward(tier, "royal")
		if str(reward.get("type", "")) == "costume":
			return str(reward.get("id", ""))
	return ""


func _rebuild(reached: int) -> void:
	# Eskiler hemen ağaçtan çıkar ki yeni düğümler aynı adı (ör. Royal11) alsın.
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	var count := SeasonRules.tier_count()
	var width := COLUMN * count + 40.0
	_strip.custom_minimum_size = Vector2(width, FREE_TOP + FREE_CARD.y + 20)
	# Yol: yürünen kısım aydınlık, kalan kısım gölgede.
	var step := SeasonRules.tier_progress(int(_state["points"]))
	var walked := 0.0
	if reached >= count:
		walked = width
	elif reached > 0:
		walked = (reached - 0.5 + float(step[0]) / float(maxi(step[1], 1))) * COLUMN
	_strip.add_child(_road(width, ROAD_AHEAD))
	var lit := Control.new()
	lit.name = "RoadWalked"
	lit.clip_contents = true
	lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit.position = Vector2(0, TRACK_Y - 60.0)
	lit.size = Vector2(walked, 120.0)
	var bright := _road(width, Color.WHITE)
	bright.position.y -= lit.position.y
	lit.add_child(bright)
	_strip.add_child(lit)
	for tier in range(1, count + 1):
		var x := (tier - 1) * COLUMN
		var royal := _cell(tier, "royal", reached, ROYAL_CARD)
		royal.position = Vector2(x + (COLUMN - ROYAL_CARD.x) * 0.5, ROYAL_TOP)
		_strip.add_child(royal)
		var free := _cell(tier, "free", reached, FREE_CARD)
		free.position = Vector2(x + (COLUMN - FREE_CARD.x) * 0.5, FREE_TOP)
		_strip.add_child(free)
		_strip.add_child(_node(tier, reached, x + COLUMN * 0.5))
	if reached > 0 and reached < count:
		_strip.add_child(_walker(walked, "%d/%d" % [step[0], step[1]]))


## Altıgen karolardan yol şeridi (yan yana döşenen tek resim).
func _road(width: float, tint: Color) -> TextureRect:
	var road := TextureRect.new()
	road.texture = UiArt.texture("road")
	road.stretch_mode = TextureRect.STRETCH_TILE
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	road.modulate = tint
	road.scale = Vector2.ONE * ROAD_SCALE
	road.size = Vector2(width / ROAD_SCALE, road.texture.get_height())
	# Resimde yol çizgisi ortanın biraz üstündedir.
	road.position = Vector2(0, TRACK_Y - road.texture.get_height() * ROAD_SCALE * 0.5 + 6.0)
	return road


## Yolda oyuncunun geldiği yerde duran seçili kahraman ve altındaki puan etiketi.
func _walker(at: float, points: String) -> Control:
	var walker := Control.new()
	walker.name = "Walker"
	walker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walker.position = Vector2(at, TRACK_Y)
	var hero_id := HeroCatalog.id_of(LocalProfile.hero)
	var hero := UiArt.picture(Ui.portrait(hero_id + "_full"), Vector2(WALKER, WALKER))
	hero.material = CostumeLook.portrait_material(CostumeRules.equipped_of(Backend.progress, hero_id))
	hero.position = Vector2(-WALKER * 0.5, -WALKER + 12.0)
	walker.add_child(hero)
	var chip := Ui.panel(Ui.padded(Ui.box(Ui.INK, Ui.GOLD, 14.0, 3.0), 10, 0, 10, 2))
	chip.name = "PointsChip"
	chip.add_child(Ui.text(points, 17, Color.WHITE, true))
	chip.position = Vector2(-38, 14)
	chip.custom_minimum_size = Vector2(76, 0)
	(chip.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	walker.add_child(chip)
	if not LocalProfile.reduce_effects:
		var hop := hero.create_tween().set_loops()
		hop.tween_property(hero, "position:y", hero.position.y - 7.0, 0.5).set_trans(Tween.TRANS_SINE)
		hop.tween_property(hero, "position:y", hero.position.y, 0.5).set_trans(Tween.TRANS_SINE)
	return walker


func _scroll_to_current() -> void:
	var reached := SeasonRules.tier_for_points(int(_state.get("points", 0)))
	var target := reached
	for tier in range(1, reached + 1):
		if SeasonRules.can_claim(_state, tier, "free") or SeasonRules.can_claim(_state, tier, "royal"):
			target = tier
			break
	_scroll.scroll_horizontal = maxi(0, roundi((target - 2) * COLUMN))


func _cell(tier: int, track: String, reached: int, card: Vector2) -> Control:
	var reward := SeasonRules.reward(tier, track)
	var claimed := (_state.get("claimed_" + track, []) as Array).has(tier)
	var claimable := SeasonRules.can_claim(_state, tier, track)
	var locked := track == "royal" and not bool(_state.get("royal", false))
	var button := Button.new()
	button.name = "%s%d" % [track.capitalize(), tier]
	button.focus_mode = Control.FOCUS_NONE
	button.size = card
	button.custom_minimum_size = card
	var style := Ui.box(Ui.INK, Ui.INK, 18.0, 0.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 6)
	if claimable:
		style.shadow_color = Ui.GOLD_LIGHT
		style.shadow_size = 12
		style.shadow_offset = Vector2.ZERO
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var face := _card_face(track, tier, card, claimable)
	if claimed:
		face.modulate = Color(0.75, 0.75, 0.8)
	button.add_child(face)

	var column := Ui.vbox(2)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture := RewardArt.picture(reward, minf(card.x - 24.0, card.y - 56.0))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Ui.text(RewardArt.short_label(reward), 24 if track == "royal" else 20, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(label, 6)
	column.add_child(label)
	if claimed:
		column.modulate = Color(1, 1, 1, 0.5)
		button.add_child(_badge("check", Color("7ee0a1"), Vector2(card.x - 44, card.y - 44)))
	elif locked:
		button.add_child(_lock_badge(card))
	if claimable:
		var tag := Ui.panel(Ui.padded(Ui.box(Ui.RED, Ui.INK, 12.0, 4.0), 10, 0, 10, 2))
		tag.name = "Claim"
		var tag_text := Ui.text("TOPLA!", 17, Color.WHITE, true)
		Ui.outline(tag_text, 4)
		tag.add_child(tag_text)
		tag.position = Vector2(card.x * 0.5 - 42, 6)
		button.add_child(tag)
		button.pressed.connect(_claim.bind(track, tier))
		PressFeel.attach(button, &"ui_confirm")
	else:
		button.pressed.connect(_explain.bind(track, tier, reached))
	return button


## Kartın parlak yüzü (reward_card.gdshader): degrade dolgu, açık renkli iç çerçeve,
## ikonun arkasında hafif ışık ve kartlar boyunca dalga gibi geçen parıltı.
func _card_face(track: String, tier: int, card: Vector2, claimable: bool) -> ColorRect:
	const INSET: float = 4.0
	var colors := ROYAL_FACE if track == "royal" else FREE_FACE
	var face := ColorRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.position = Vector2(INSET, INSET)
	face.size = card - Vector2(INSET, INSET) * 2.0
	var material := ShaderMaterial.new()
	material.shader = CARD_SHADER
	material.set_shader_parameter("card_size", face.size)
	material.set_shader_parameter("radius", 14.0)
	material.set_shader_parameter("fill_top", colors[0])
	material.set_shader_parameter("fill_bottom", colors[1])
	material.set_shader_parameter("rim", CLAIM_RIM if claimable else colors[2])
	material.set_shader_parameter("rim_width", 6.0 if claimable else 5.0)
	var picture_side := minf(card.x - 24.0, card.y - 56.0)
	material.set_shader_parameter("glow_center",
		Vector2(0.5, (card.y * 0.5 - 15.0 - INSET) / face.size.y))
	material.set_shader_parameter("glow_radius", picture_side * 0.75 / face.size.y)
	material.set_shader_parameter("glow_strength", 0.9 if track == "royal" else 0.9)
	material.set_shader_parameter("shine_phase", -tier * 0.22)
	face.material = material
	return face


## Kilitli Kraliyet kartının köşesindeki beyaz, hafif yamuk asma kilit.
func _lock_badge(card: Vector2) -> Control:
	const SIDE: float = 56.0
	var lock := TextureRect.new()
	lock.name = "Lock"
	lock.texture = LOCK_BADGE
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.size = Vector2(SIDE, SIDE)
	lock.pivot_offset = lock.size * 0.5
	lock.rotation_degrees = 14.0
	lock.position = Vector2(card.x - SIDE + 12.0, -14.0)
	return lock


func _badge(icon_name: String, fill: Color, at: Vector2) -> Control:
	var badge := Ui.panel(Ui.box(fill, Ui.INK, 19.0, 4.0))
	badge.custom_minimum_size = Vector2(38, 38)
	badge.position = at
	var picture := Ui.icon_rect(icon_name, 20.0, Color.WHITE if icon_name == "lock" else Ui.INK)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(picture)
	return badge


## Basamak madalyonu: ulaşılan altın, ulaşılmayan taş.
func _node(tier: int, reached: int, center_x: float) -> Control:
	var done := tier <= reached
	var medal := UiArt.sprite("medal_gold" if done else "medal_stone", Vector2(MEDAL, MEDAL))
	medal.name = "Tier%d" % tier
	medal.position = Vector2(center_x - MEDAL * 0.5, TRACK_Y - MEDAL * 0.5)
	var number := Ui.text(str(tier), 24, Color.WHITE, true)
	number.set_anchors_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(number, 6)
	medal.add_child(number)
	return medal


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


static func _radial(from: Color, to: Color) -> GradientTexture2D:
	var texture := _gradient(from, to)
	texture.fill_from = Vector2(0.5, 0.42)
	texture.fill_to = Vector2(1.2, 1.0)
	texture.width = 128
	texture.height = 256
	return texture
