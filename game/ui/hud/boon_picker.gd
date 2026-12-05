class_name BoonPicker
extends Control
## Savaş Lütfu seçimi (Oyuncak Kutusu stili): dalga temizlenince ekranın
## ortasında üç kart açılır; oyuncu birine dokunur. Altta takım arkadaşlarının
## durumu ("seçti ✓" / "seçiyor... 6") ve "Yenile (1)" düğmesi durur.
## Seçimden sonra kartlar kapanır, takım seçerken üstte küçük bir şerit kalır.
##
## Kartları ve kararı sunucu verir (BoonServer); bu sınıf yalnızca gösterir ve
## dokunuşu iletir. Arka plan dokunuşları geçirir: oyuncu seçerken yürüyebilir.

const CARD_SIZE: Vector2 = Vector2(250.0, 336.0)
const CARD_GAP: int = 26
## Nadirliğe göre kartın üst yarısının rengi ve kurdelesinin rengi.
const RARITY_TOP: Dictionary = {
	"common": Color("ffd77a"),
	"rare": Color("8fd3ff"),
	"epic": Color("ff9cc6"),
}
const RARITY_RIBBON: Dictionary = {
	"common": Color("b9b2d9"),
	"rare": Color("4c7bd9"),
	"epic": Color("e2508f"),
}
const CARD_CREAM: Color = Color("fff8e8")

var roster: PlayerRoster

var _dim: ColorRect
var _center: VBoxContainer
var _over_title: Label
var _title: Label
var _cards: HBoxContainer
var _team_row: HBoxContainer
var _reroll: Button
## Seçimden sonra (ya da kart beklenirken) üstte kalan küçük şerit.
var _wait_pill: PanelContainer
var _wait_label: Label
## Gösterilen kartların turu ve kimlikleri (aynıysa yeniden kurulmaz).
var _shown_key: String = ""
## Bu turda kart seçildi (sunucunun onayı gelene kadar kartlar gizli kalır).
var _sent_round: int = -1
var _team_key: String = ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(Ui.NIGHT, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Üstteki dalga göstergesinin altında kalsın diye biraz aşağıda ortalanır.
	holder.offset_top = 64.0
	add_child(holder)
	_center = Ui.vbox(2)
	_center.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_child(_center)

	_over_title = Ui.text("", 24, Color("ffd43b"), true)
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_over_title, 8, ButtonSkin.EDGE)
	_center.add_child(_over_title)
	_title = Ui.text("Bir lütuf seç", 46, Ui.CREAM, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_title, 12, ButtonSkin.EDGE)
	_title.add_theme_constant_override("line_spacing", -12)
	_center.add_child(_title)

	_cards = Ui.hbox(CARD_GAP)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.custom_minimum_size = Vector2(0, CARD_SIZE.y + 28.0)
	_center.add_child(_cards)

	var bottom := Ui.hbox(14)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_center.add_child(bottom)
	_team_row = Ui.hbox(12)
	_team_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_team_row)
	_reroll = Ui.button("Yenile (1)", ButtonSkin.Role.NEUTRAL, 24)
	_reroll.name = "Reroll"
	_reroll.custom_minimum_size = Vector2(150, 62)
	_reroll.pressed.connect(_on_reroll)
	bottom.add_child(_reroll)

	# Seçimden sonra: üstte "Takım seçiyor..." şeridi.
	_wait_pill = Ui.panel(Ui.padded(Ui.dark_box(30.0, 0.9), 22, 8, 22, 10))
	_wait_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wait_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_wait_pill.offset_top = 190.0
	_wait_pill.visible = false
	add_child(_wait_pill)
	var wait_row := Ui.hbox(14)
	_wait_pill.add_child(wait_row)
	_wait_label = Ui.text("", 22, Ui.CREAM, true, true)
	wait_row.add_child(_wait_label)


func _process(_delta: float) -> void:
	var boons := BoonServer.current
	var local := roster.local_avatar() if roster != null else null
	var hunt := HuntDirector.current
	var active := boons != null and local != null and Session.is_active() and not DuelDirector.is_on() \
			and hunt != null and hunt.phase == HuntRules.Phase.INTERMISSION and boons.is_open()
	if not active:
		visible = false
		_shown_key = ""
		return
	visible = true
	var choosing := boons.local_choosing() and _sent_round != boons.round_id
	_dim.visible = choosing
	_center.visible = choosing
	_wait_pill.visible = not choosing
	if choosing:
		_show_offer(boons, local)
		_update_team(boons, local)
	else:
		_wait_label.text = "Takım lütfunu seçiyor...  %d" % boons.seconds_left()


func _show_offer(boons: BoonServer, local: Player) -> void:
	var ids: Array = boons.local_offer.get("ids", [])
	var key := "%d:%s" % [int(boons.local_offer.get("round", 0)), ",".join(ids)]
	var rerolls := int(boons.local_offer.get("rerolls", 0))
	_reroll.text = "Yenile (%d)" % rerolls
	_reroll.disabled = rerolls <= 0
	Ui.set_button_role(_reroll, ButtonSkin.Role.NEUTRAL if rerolls > 0 else ButtonSkin.Role.QUIET)
	if key == _shown_key:
		return
	_shown_key = key
	_over_title.text = "DALGA %d TEMİZLENDİ" % boons.round_wave
	for child in _cards.get_children():
		child.queue_free()
	var levels := boons.levels_of(local.slot)
	for i in ids.size():
		var card := _make_card(str(ids[i]), int(levels.get(str(ids[i]), 0)), i)
		_cards.add_child(card)
		# Kartlar sırayla, hafif zıplayarak açılır.
		card.scale = Vector2(0.6, 0.6)
		card.modulate.a = 0.0
		var tween := card.create_tween()
		tween.tween_interval(0.07 * i)
		tween.set_parallel(true)
		tween.tween_property(card, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(card, "modulate:a", 1.0, 0.18)


## Tek kart: üstte nadirlik renginde ikon alanı ve kurdele, altta krem gövdede
## ad, açıklama ve "Yeni lütuf" ya da "Seviye 1 → 2".
func _make_card(id: String, level: int, index: int) -> Control:
	var rarity := BoonRules.rarity(id)
	var epic := rarity == "epic"
	var button := Button.new()
	button.name = "Card%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE
	button.pivot_offset = CARD_SIZE * 0.5
	var frame := Ui.box(CARD_CREAM, Color("ffc94d") if epic else Ui.INK, 26.0, 7.0 if epic else 5.0)
	frame.shadow_color = Ui.INK
	frame.shadow_size = 1
	frame.shadow_offset = Vector2(0.0, 7.0)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, frame)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(_on_card.bind(index, button))
	PressFeel.attach(button, &"ui_tap")

	var column := Ui.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 6
	column.offset_top = 6
	column.offset_right = -6
	column.offset_bottom = -6
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)

	var top_style := Ui.box(RARITY_TOP.get(rarity, Ui.GOLD), Ui.INK, 20.0, 0.0)
	top_style.corner_radius_bottom_left = 0
	top_style.corner_radius_bottom_right = 0
	top_style.border_width_bottom = 4
	var top := Ui.panel(top_style)
	top.custom_minimum_size = Vector2(0, 140)
	column.add_child(top)
	var icon := TextureRect.new()
	icon.texture = ItemIcons.named(BoonRules.icon(id))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(108, 108)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)

	var body := Ui.vbox(6)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(spacer)
	var title := Ui.text(BoonRules.display_name(id), 27, Ui.INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var text := Ui.text(BoonRules.describe(id, level + 1), 18, Color("4a3a6b"), false, false)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(CARD_SIZE.x - 40.0, 0)
	text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(text)
	var foot := "Yeni lütuf" if level <= 0 else "Seviye %d → %d" % [level, level + 1]
	var foot_label := Ui.text(foot, 18, Color("7a68a6"), true, true)
	foot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(foot_label)
	var bottom_gap := Control.new()
	bottom_gap.custom_minimum_size = Vector2(0, 12)
	bottom_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(bottom_gap)

	# Nadirlik kurdelesi kartın üst kenarına biner.
	var ribbon := Ui.panel(Ui.padded(Ui.box(RARITY_RIBBON.get(rarity, Ui.MUTED), Ui.INK, 14.0, 4.0), 14, 1, 14, 3))
	ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ribbon.offset_top = -16
	button.add_child(ribbon)
	var ribbon_text := Ui.text(str(BoonRules.RARITY_NAMES.get(rarity, "")), 17, Color.WHITE, true)
	Ui.outline(ribbon_text, 5, ButtonSkin.EDGE)
	ribbon.add_child(ribbon_text)
	return button


func _update_team(boons: BoonServer, local: Player) -> void:
	var parts: PackedStringArray = []
	for avatar: Player in roster.slots:
		if avatar.peer_id != 0 and avatar != local:
			parts.append("%d:%d:%d" % [avatar.slot, avatar.hero, boons.state_of(avatar.slot)])
	var key := ",".join(parts) + "|%d" % boons.seconds_left()
	if key == _team_key:
		return
	_team_key = key
	for child in _team_row.get_children():
		child.queue_free()
	if parts.is_empty():
		var alone := Ui.text("Süre: %d" % boons.seconds_left(), 22, Ui.CREAM, true, true)
		Ui.outline(alone, 6, ButtonSkin.EDGE)
		_team_row.add_child(alone)
		return
	var label := Ui.text("Takım:", 22, Ui.CREAM, true, true)
	Ui.outline(label, 6, ButtonSkin.EDGE)
	_team_row.add_child(label)
	for avatar: Player in roster.slots:
		if avatar.peer_id == 0 or avatar == local:
			continue
		var chip := Ui.panel(Ui.padded(Ui.dark_box(28.0, 0.9), 6, 5, 16, 5))
		_team_row.add_child(chip)
		var row := Ui.hbox(8)
		chip.add_child(row)
		var portrait := UiPortrait.new(38.0, Ui.player_color(avatar.slot))
		portrait.set_texture(Ui.portrait(HeroCatalog.id_of(avatar.hero)))
		row.add_child(portrait)
		var name_label := Ui.text(avatar.shown_name(), 19, Ui.CREAM, true, true)
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_label)
		var done := boons.state_of(avatar.slot) == BoonServer.State.CHOSEN
		var state := Ui.text("seçti ✓" if done else "seçiyor... %d" % boons.seconds_left(), 19,
				Ui.MINT if done else Ui.GOLD_LIGHT, true, true)
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)


func _on_card(index: int, card: Control) -> void:
	var boons := BoonServer.current
	if boons == null or not boons.local_choosing():
		return
	_sent_round = boons.round_id
	boons.request_pick(index)
	var tween := card.create_tween()
	tween.tween_property(card, "scale", Vector2(1.08, 1.08), 0.08)
	tween.tween_property(card, "scale", Vector2.ONE, 0.1)


func _on_reroll() -> void:
	var boons := BoonServer.current
	if boons == null or not boons.local_choosing() or int(boons.local_offer.get("rerolls", 0)) <= 0:
		return
	# Yeni kartlar gelene kadar düğme bir daha basılmasın.
	boons.local_offer["rerolls"] = 0
	boons.request_reroll()
