class_name BestiaryModal
extends UiModal
## Canavar Defteri: avlarda yenilen 30 canavarın kartları (bölüm sırasıyla).
## Her kartta portre (hiç yenilmediyse gölge), ad, yenilen sayısı, sıradaki
## eşiğe çubuk ve üç eşik yıldızı. Eşiğe ulaşılınca kartın altında ödül
## düğmesi çıkar. Kayıt TestSave'dedir (bkz. BestiaryRules).

signal chest_opened(title: String, chest_id: String, cards: Array)

const WIDTH: float = 1280.0
const CARD: Vector2 = Vector2(186, 226)
const COLUMNS: int = 6
const PORTRAIT: float = 92.0
const BOSS_RING: Color = Color("d6302f")

var _state: Dictionary = {}
var _busy: bool = false
var _grid: GridContainer
var _seen: Label
var _status: Label


func _init() -> void:
	super._init("Canavar Defteri", WIDTH, "book")
	name = "BestiaryModal"
	var top := Ui.hbox(12)
	content.add_child(top)
	var intro := Ui.text("Avda takımının yendiği her canavar deftere yazılır. Eşiklere ulaş, ödülleri topla!",
			19, Color("4a3d6e"), true)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(intro)
	var plate := Ui.panel(Ui.padded(Ui.box(Color("7a4fd6"), Ui.INK, 16.0, 3.0), 16, 2, 16, 4))
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(plate)
	_seen = Ui.text("", 20, Color.WHITE, true)
	_seen.name = "Seen"
	plate.add_child(_seen)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(0, 408)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(center)
	_grid = GridContainer.new()
	_grid.name = "Cards"
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_grid)
	_status = Ui.text("", 17, Color("b8413a"), true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_status)
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))


func open() -> void:
	_status.text = ""
	show_progress(Backend.progress)
	super.open()


func show_progress(progress: Dictionary) -> void:
	_state = BestiaryRules.state_of(progress)
	_seen.text = "%d / %d görüldü" % [BestiaryRules.seen_count(_state), BestiaryRules.count()]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for monster: Variant in BestiaryRules.monsters():
		_grid.add_child(_card(monster as Dictionary))


func _card(monster: Dictionary) -> Control:
	var kind := str(monster.get("kind", ""))
	var boss := bool(monster.get("boss", false))
	var kills := BestiaryRules.kills_of(_state, kind)
	var seen := kills > 0
	var claimable := BestiaryRules.first_claimable(_state, kind)
	var fill := Color("fff8e8") if seen else Color("e6dfcf")
	var edge := Ui.GOLD_DARK if claimable >= 0 else Color(Ui.INK, 0.35)
	var card := Ui.panel(Ui.padded(Ui.box(fill, edge, 20.0, 4.0 if claimable >= 0 else 3.0), 8, 8, 8, 8))
	card.name = "Card_" + kind
	card.custom_minimum_size = CARD
	var column := Ui.vbox(4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var tag := Ui.text("BOSS · BÖLÜM %d" % (int(monster.get("chapter", 0)) + 1) if boss
			else "BÖLÜM %d" % (int(monster.get("chapter", 0)) + 1), 14,
			BOSS_RING if boss else Color("7a6a9a"), true)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tag)
	var portrait := UiPortrait.new(PORTRAIT, BOSS_RING if boss else Color("4a3d6e"), 0.22, Color("3b2a66"))
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.set_texture(Ui.portrait(str(monster.get("portrait", ""))))
	if not seen:
		portrait.set_gray(true)
		portrait.modulate = Color(0.35, 0.3, 0.45)
	column.add_child(portrait)
	var title := Ui.text(str(monster.get("name", "")) if seen else "???", 18, Ui.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.custom_minimum_size = Vector2(CARD.x - 20, 0)
	column.add_child(title)
	column.add_child(_stars(kind))
	if claimable >= 0:
		column.add_child(_claim_button(kind, claimable))
	else:
		var target := BestiaryRules.next_threshold(_state, kind)
		var bar := UiBar.new(12.0, Color("7a4fd6"))
		bar.back_color = Color(Ui.INK, 0.15)
		bar.custom_minimum_size = Vector2(CARD.x - 36, 12)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.ratio = 1.0 if target < 0 else float(kills) / float(target)
		column.add_child(bar)
		var count := Ui.text("%d yenildi · tamam" % kills if target < 0 else "%d / %d" % [kills, target],
				16, Color("6a5a8a"), true)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(count)
	return card


## Üç eşik yıldızı: alınan altın, ulaşılan ama alınmayan parlak, kalan boş.
func _stars(kind: String) -> Control:
	var row := Ui.hbox(4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var reached := BestiaryRules.reached(_state, kind)
	for tier in BestiaryRules.tiers(kind).size():
		var done := BestiaryRules.is_claimed(_state, kind, tier)
		var color := Ui.GOLD if done else (Ui.GOLD_LIGHT if tier < reached else Color(Ui.INK, 0.2))
		row.add_child(Ui.icon_rect("star_fill" if tier < reached else "star", 22.0, color))
	return row


func _claim_button(kind: String, tier: int) -> Button:
	var reward := BestiaryRules.reward(kind, tier)
	var button := Ui.button("", ButtonSkin.Role.POSITIVE, 18, &"ui_confirm")
	button.name = "Claim_" + kind
	button.custom_minimum_size = Vector2(CARD.x - 28, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := Ui.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.add_child(RewardArt.picture(reward, 32.0))
	var label := Ui.text("Al " + RewardArt.short_label(reward), 18, Color.WHITE, true)
	Ui.outline(label, 5, ButtonSkin.color(ButtonSkin.Role.POSITIVE, "edge"))
	row.add_child(label)
	button.pressed.connect(_on_claim.bind(kind, tier))
	return button


func _on_claim(kind: String, tier: int) -> void:
	if _busy:
		return
	_busy = true
	_status.text = ""
	var result: Dictionary = await Backend.season("claim_bestiary",
		{"kind": kind, "tier": tier, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	chest_opened.emit("%s · DEFTER ÖDÜLÜ" % str(BestiaryRules.entry(kind).get("name", "")).to_upper(), "",
		result.get("cards", []))
