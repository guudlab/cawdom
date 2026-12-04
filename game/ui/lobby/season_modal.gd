class_name SeasonModal
extends UiModal
## Sezon Yolu (battle pass) penceresi. Üstte ücretsiz şerit, ortada basamak
## çubuğu, altta Kraliyet Yolu (ücretli) şeridi; yatay kaydırılır. Alınabilir
## ödülün kutusu parlar ve "TOPLA" yazar; dokununca ödül alınır ve sandık
## açılışı (ChestOpening) gösterilir.
##
## Ödülü kayıt yazar (Backend.season); pencere yalnızca gösterir.
## PLACEHOLDER (TEST MODU): Kraliyet Yolu gerçek satın alma olmadan test
## düğmesiyle açılır; sunucu ve mağaza doğrulaması hosting ile gelecek.

signal chest_opened(title: String, chest_id: String, cards: Array)

const WIDTH: float = 1220.0
const CELL: float = 132.0
const COLUMN_WIDTH: float = 148.0
const NODE_ROW: float = 58.0
const LABEL_WIDTH: float = 150.0
const ROYAL_FILL: Color = Color("f8d77c")
const FREE_FILL: Color = Color("e6f4ff")

var _state: Dictionary = {}
var _today: String = ""
var _busy: bool = false
var _season_label: Label
var _tier_label: Label
var _scroll: ScrollContainer
var _columns: HBoxContainer
var _footer_text: Label
var _royal_button: Button
var _royal_chip: PanelContainer
var _status: Label


func _init() -> void:
	super._init("Sezon Yolu", WIDTH)
	name = "SeasonModal"
	var header := Ui.hbox(12)
	content.add_child(header)
	_season_label = _chip(header, "clock")
	_tier_label = _chip(header, "star")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_status = Ui.text("", Ui.TEXT_MIN, WindowSkin.color("warn"))
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_status)

	var body := Ui.hbox(12)
	content.add_child(body)
	var labels := Ui.vbox(0)
	body.add_child(labels)
	labels.add_child(_lane_label("ÜCRETSİZ", "Herkese açık", FREE_FILL, ""))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, NODE_ROW)
	labels.add_child(gap)
	labels.add_child(_lane_label("KRALİYET", "Ücretli yol", ROYAL_FILL, "crown"))

	_scroll = ScrollContainer.new()
	_scroll.name = "Tiers"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(0, CELL * 2 + NODE_ROW + 40)
	body.add_child(_scroll)
	_columns = Ui.hbox(0)
	_columns.name = "Columns"
	_scroll.add_child(_columns)

	var footer := Ui.hbox(16)
	content.add_child(footer)
	_footer_text = Ui.text("", 19, Ui.CREAM, false, true)
	_footer_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_footer_text)
	_royal_button = Ui.button("Kraliyet Yolu'nu Aç (TEST)", ButtonSkin.Role.PRIMARY, 26)
	_royal_button.name = "UnlockRoyal"
	_royal_button.icon = ItemIcons.named("crown")
	_royal_button.expand_icon = true
	_royal_button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 8)
	_royal_button.add_theme_constant_override("icon_max_width", 40)
	_royal_button.pressed.connect(_unlock_royal)
	footer.add_child(_royal_button)
	_royal_chip = Ui.panel(Ui.padded(Ui.box(Color("2f9e5b"), Ui.INK, 18.0, 4.0), 18, 6, 18, 8))
	_royal_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chip_text := Ui.text("Kraliyet Yolu açık", 22, Color.WHITE, true)
	Ui.outline(chip_text, 5)
	_royal_chip.add_child(chip_text)
	footer.add_child(_royal_chip)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))


func open() -> void:
	show_progress(Backend.progress)
	super.open()
	_scroll_to_current.call_deferred()


## Kaydı gösterir. `today` testler için ("" bugün, UTC).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = SeasonRules.state_of(progress, _today)
	var index := int(_state["index"])
	var points := int(_state["points"])
	var reached := SeasonRules.tier_for_points(points)
	var step := SeasonRules.tier_progress(points)
	_season_label.text = "%s  ·  %d gün kaldı" % [SeasonRules.season_name(index),
		SeasonRules.days_left(_today)]
	if reached >= SeasonRules.tier_count():
		_tier_label.text = "Basamak %d / %d  ·  yol tamam" % [reached, SeasonRules.tier_count()]
	else:
		_tier_label.text = "Basamak %d / %d  ·  %d/%d YP" % [reached, SeasonRules.tier_count(), step[0], step[1]]
	var royal := bool(_state["royal"])
	_royal_button.visible = not royal and Backend.test_mode()
	_royal_chip.visible = royal
	if not Backend.test_mode():
		_footer_text.text = "Sezon Yolu kaydı şimdilik yalnızca bu cihazda (test modu) tutulur; sunucu açılınca hesabına geçecek."
	elif royal:
		_footer_text.text = "Her basamak iki ödül verir. Yol Puanı (YP) av ve düellolardan gelir; Kraliyet Yolu'nda %%%d fazla." % roundi((float(GameData.table("season").get("royal_bonus", 1.0)) - 1.0) * 100.0)
	else:
		_footer_text.text = "Kraliyet Yolu'nu açınca geçtiğin %d basamağın ücretli ödülleri hemen senin olur, sonrakiler ikisini birden verir." % reached
	_rebuild(reached)


func _rebuild(reached: int) -> void:
	for child in _columns.get_children():
		child.queue_free()
	for tier in range(1, SeasonRules.tier_count() + 1):
		var column := Ui.vbox(0)
		column.name = "Tier%d" % tier
		column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
		column.add_child(_cell(tier, "free", reached))
		column.add_child(_node(tier, reached))
		column.add_child(_cell(tier, "royal", reached))
		_columns.add_child(column)


func _scroll_to_current() -> void:
	var reached := SeasonRules.tier_for_points(int(_state.get("points", 0)))
	# İlk alınmamış ödüle ya da sıradaki basamağa kaydır.
	var target := reached
	for tier in range(1, reached + 1):
		if SeasonRules.can_claim(_state, tier, "free") or SeasonRules.can_claim(_state, tier, "royal"):
			target = tier
			break
	_scroll.scroll_horizontal = maxi(0, roundi((target - 2) * COLUMN_WIDTH))


func _cell(tier: int, track: String, reached: int) -> Control:
	var reward := SeasonRules.reward(tier, track)
	var claimed := (_state.get("claimed_" + track, []) as Array).has(tier)
	var claimable := SeasonRules.can_claim(_state, tier, track)
	var locked := track == "royal" and not bool(_state.get("royal", false))
	var holder := MarginContainer.new()
	for side: String in ["margin_left", "margin_right"]:
		holder.add_theme_constant_override(side, roundi((COLUMN_WIDTH - CELL) * 0.5))
	holder.add_theme_constant_override("margin_top", 12)
	var button := Button.new()
	button.name = "%s%d" % [track.capitalize(), tier]
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(CELL, CELL)
	var fill := ROYAL_FILL if track == "royal" else FREE_FILL
	var style := Ui.box(fill, Ui.INK, 20.0, 5.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 5)
	if claimable:
		style.border_color = Color("ffffff")
		style.expand_margin_left = 3
		style.expand_margin_right = 3
		style.expand_margin_top = 3
		style.expand_margin_bottom = 3
		style.shadow_color = Ui.GOLD
		style.shadow_size = 8
		style.shadow_offset = Vector2.ZERO
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	holder.add_child(button)

	var column := Ui.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture := RewardArt.picture(reward, 84.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Ui.text(RewardArt.short_label(reward), 19, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(label, 5)
	column.add_child(label)
	if claimed or (tier > reached and not claimable):
		column.modulate = Color(1, 1, 1, 0.5 if claimed else 0.85)

	if claimed:
		button.add_child(_corner_badge("check", Color("7ee0a1"), Vector2(CELL - 34, CELL - 34)))
	elif locked:
		button.add_child(_corner_badge("lock", Ui.INK, Vector2(CELL - 34, -6)))
	if claimable:
		var tag := Ui.panel(Ui.padded(Ui.box(Ui.RED, Ui.INK, 12.0, 4.0), 10, 0, 10, 2))
		tag.name = "Claim"
		var tag_text := Ui.text("TOPLA!", 17, Color.WHITE, true)
		Ui.outline(tag_text, 4)
		tag.add_child(tag_text)
		tag.position = Vector2(CELL * 0.5 - 42, -18)
		button.add_child(tag)
		button.pressed.connect(_claim.bind(track, tier))
		PressFeel.attach(button, &"ui_confirm")
	else:
		button.pressed.connect(_explain.bind(track, tier, reached))
	return holder


func _corner_badge(icon_name: String, fill: Color, at: Vector2) -> Control:
	var badge := Ui.panel(Ui.box(fill, Ui.INK, 19.0, 4.0))
	badge.custom_minimum_size = Vector2(40, 40)
	badge.position = at
	var picture := Ui.icon_rect(icon_name, 20.0, Color.WHITE if icon_name == "lock" else Ui.INK)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(picture)
	return badge


## Basamak numarası ve arkasındaki çubuk parçası (geçilen basamaklarda altın).
func _node(tier: int, reached: int) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(COLUMN_WIDTH, NODE_ROW)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var done := tier <= reached
	var bar := Ui.panel(Ui.box(Ui.GOLD if done else Ui.NIGHT, Ui.INK, 0.0, 0.0))
	bar.position = Vector2(0, NODE_ROW * 0.5 - 10)
	bar.size = Vector2(COLUMN_WIDTH, 20)
	row.add_child(bar)
	var circle := Ui.panel(Ui.box(Color("f2ad33") if done else Color("6c6488"), Ui.INK, 26.0, 5.0))
	circle.custom_minimum_size = Vector2(52, 52)
	circle.size = Vector2(52, 52)
	circle.position = Vector2(COLUMN_WIDTH * 0.5 - 26, NODE_ROW * 0.5 - 26)
	row.add_child(circle)
	var number := Ui.text(str(tier), 22, Color.WHITE, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(number, 5)
	circle.add_child(number)
	return row


func _lane_label(title: String, sub: String, fill: Color, icon_name: String) -> Control:
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 12)
	var style := Ui.box(fill, Ui.INK, 20.0, 5.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 5)
	var card := Ui.panel(style)
	card.custom_minimum_size = Vector2(LABEL_WIDTH, CELL)
	holder.add_child(card)
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	if icon_name != "":
		var picture := TextureRect.new()
		picture.texture = ItemIcons.named(icon_name)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(48, 40)
		column.add_child(picture)
	var head := Ui.text(title, 24, Color.WHITE, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(head, 6)
	column.add_child(head)
	var under := Ui.text(sub, 16, Ui.INK)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(under)
	return holder


func _chip(parent: Control, icon_name: String) -> Label:
	var chip := Ui.panel(Ui.padded(Ui.dark_box(20.0, 1.0), 12, 4, 16, 6))
	parent.add_child(chip)
	var row := Ui.hbox(8)
	chip.add_child(row)
	row.add_child(Ui.icon_rect(icon_name, 24.0))
	var label := Ui.text("", 20, Color("fff8e8"), true)
	row.add_child(label)
	return label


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
