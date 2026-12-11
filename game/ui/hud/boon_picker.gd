class_name BoonPicker
extends Control
## Savaş Lütfu seçimi (Şeker 2.0 kartları): dalga temizlenince ekranın
## ortasında üç kart açılır; oyuncu birine dokunur. Altta takım arkadaşlarının
## durumu ("seçti ✓" / "seçiyor... 6") ve "Yenile (1)" düğmesi durur.
## Seçimden sonra kartlar kapanır, takım seçerken üstte küçük bir şerit kalır.
##
## Kartları ve kararı sunucu verir (BoonServer); bu sınıf yalnızca gösterir ve
## dokunuşu iletir. Arka plan dokunuşları geçirir: oyuncu seçerken yürüyebilir.

const CARD_SIZE: Vector2 = Vector2(256.0, 350.0)
const CARD_SHADER: Shader = preload("res://ui/hud/boon_card.gdshader")
## Kartın üstündeki renkli sahnenin yüksekliği ve sahnedeki eşya resminin boyu.
const ART_HEIGHT: float = 150.0
const ICON_SIZE: float = 112.0
const PLATE_HEIGHT: float = 40.0
const CARD_GAP: int = 26
## Nadirliğe göre kartın üst yarısının rengi ve kurdelesinin rengi.
const RARITY_TOP: Dictionary = {
	"common": Color("ffd77a"),
	"rare": Color("8fd3ff"),
	"epic": Color("ff9cc6"),
	"evolution": Color("ffc94a"),
	"deal": Color("ff9cc6"),
}
const RARITY_RIBBON: Dictionary = {
	"common": Color("b9b2d9"),
	"rare": Color("4c7bd9"),
	"epic": Color("e2508f"),
	"evolution": Color("e0473c"),
	"deal": Color("3a2a55"),
}
## Kahramana özel lütfun çipinin rengi.
const HERO_CHIP: Color = Color("e0892b")
## Kuzgun Pazarlığı kartının altındaki "-%20 CAN" çipi.
const DEAL_CHIP: Color = Color("e0473c")
## Aile şeridindeki noktalar.
const FAMILY_DOT: float = 16.0
const FAMILY_EMPTY: Color = Color("e6dcc4")
## Evrim kartında iki parçanın resim boyu.
const PART_ICON_SIZE: float = 78.0
## Lütuf Defteri şeridindeki yuvaların boyu.
const BOOK_SLOT: float = 52.0
const CARD_CREAM: Color = Color("fff8e8")

var roster: PlayerRoster

var _dim: ColorRect
var _center: VBoxContainer
var _over_title: Label
var _title: Label
var _cards: HBoxContainer
var _team_row: HBoxContainer
var _reroll: Button
## Lütuf Defteri: bulunan evrimler (bu cihazın kaydı) ve ? yuvaları.
var _book: PanelContainer
var _book_count: Label
var _book_slots: HBoxContainer
## Lütuf Aileleri şeridi: dört aile, üçer nokta (evrim kartı yokken Defter'in yerinde).
var _families: PanelContainer
var _family_cells: HBoxContainer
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

	_book = _build_book()
	_book.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_center.add_child(_book)
	_families = _build_families()
	_families.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_center.add_child(_families)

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
	var has_evolution := false
	for id: Variant in ids:
		has_evolution = has_evolution or BoonRules.is_evolution(str(id))
	if has_evolution:
		_over_title.text += "  ·  İKİ LÜTFUN BİRLEŞEBİLİR!"
	var levels := boons.levels_of(local.slot)
	# Alttaki şerit: evrim kartı varsa Lütuf Defteri, yoksa Lütuf Aileleri.
	_refresh_book()
	refresh_families(levels)
	_book.visible = _book.visible and has_evolution
	_families.visible = not has_evolution and not BoonRules.families().is_empty()
	for child in _cards.get_children():
		child.queue_free()
	for i in ids.size():
		var card := _make_card(str(ids[i]), int(levels.get(str(ids[i]), 0)), i)
		_cards.add_child(card)
		_reveal(card, i)


## Tek kart (Şeker 2.0): üstte nadirlik renginde dönen ışıklı sahne ve süzülen
## eşya resmi, ortada sahneyle gövdenin sınırına binen ad plakası, altta
## açıklama ve seviye noktaları (dolu: sahip olunan, parlayan: bu seçimle
## gelecek seviye). Üst kenarda nadirlik kurdelesi.
func _make_card(id: String, level: int, index: int) -> Control:
	var rarity := BoonRules.rarity(id)
	var evolution := rarity == BoonRules.EVOLUTION
	var deal := BoonRules.is_deal(id)
	var epic := rarity == "epic" or evolution or deal
	var button := Button.new()
	button.name = "Card%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE
	button.pivot_offset = CARD_SIZE * 0.5
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(_on_card.bind(index, button))
	PressFeel.attach(button, &"ui_tap")

	# Gövde: kart şekli ve sahne gölgelendiricide çizilir.
	var skin := ShaderMaterial.new()
	skin.shader = CARD_SHADER
	var pad := 12.0
	skin.set_shader_parameter(&"rect_size", CARD_SIZE + Vector2.ONE * pad * 2.0)
	skin.set_shader_parameter(&"pad", pad)
	skin.set_shader_parameter(&"art_height", ART_HEIGHT)
	var top: Color = RARITY_TOP.get(rarity, Ui.GOLD)
	skin.set_shader_parameter(&"art_top", top.lightened(0.25))
	skin.set_shader_parameter(&"art_bottom", top.darkened(0.12))
	skin.set_shader_parameter(&"cream", CARD_CREAM)
	skin.set_shader_parameter(&"edge_color", Ui.INK)
	skin.set_shader_parameter(&"lip_color", (RARITY_RIBBON.get(rarity, Ui.MUTED) as Color).darkened(0.35))
	skin.set_shader_parameter(&"epic", 1.0 if epic else 0.0)
	skin.set_shader_parameter(&"sink", ButtonSkin.SINK)
	button.set_meta(&"skin", skin)
	var body := ColorRect.new()
	body.material = skin
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.position = -Vector2.ONE * pad
	body.size = CARD_SIZE + Vector2.ONE * pad * 2.0
	button.add_child(body)

	# İçerik, basılınca gövdeyle birlikte iner.
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = CARD_SIZE
	button.add_child(content)
	button.button_down.connect(func() -> void:
		skin.set_shader_parameter(&"pressed", 1.0)
		content.position.y = ButtonSkin.SINK)
	button.button_up.connect(func() -> void:
		skin.set_shader_parameter(&"pressed", 0.0)
		content.position.y = 0.0)

	var icon: Control
	var icon_y := ART_HEIGHT * 0.56 - ICON_SIZE * 0.5
	if evolution:
		# Evrim: iki parçanın resmi arada "+" ile.
		icon = _evolution_art(id)
		icon_y = ART_HEIGHT * 0.5 - icon.size.y * 0.5
		icon.position = Vector2((CARD_SIZE.x - icon.size.x) * 0.5, icon_y)
	else:
		var picture := TextureRect.new()
		picture.texture = ItemIcons.named(BoonRules.icon(id))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.size = Vector2.ONE * ICON_SIZE
		picture.position = Vector2((CARD_SIZE.x - ICON_SIZE) * 0.5, icon_y)
		icon = picture
	content.add_child(icon)
	if not LocalProfile.reduce_effects:
		# Eşya sahnede hafifçe süzülür.
		var bob := icon.create_tween().set_loops()
		bob.tween_property(icon, "position:y", icon_y - 6.0, 0.9 + 0.1 * index) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(icon, "position:y", icon_y + 2.0, 0.9 + 0.1 * index) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Ad plakası: sahne ile gövdenin sınırına biner.
	var plate := Ui.panel(Ui.padded(Ui.box(Ui.INK, Ui.INK, 18.0, 0.0), 16, 2, 16, 4))
	content.add_child(plate)
	var title := Ui.text(BoonRules.display_name(id), 24, Ui.GOLD_LIGHT if evolution else Color.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(title)
	_pin_center(plate, ART_HEIGHT - PLATE_HEIGHT * 0.5, PLATE_HEIGHT)

	var text := Ui.text(BoonRules.describe(id, level + 1), 17 if evolution else 19, Color("4a3a6b"), false, false)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.position = Vector2(18.0, ART_HEIGHT + PLATE_HEIGHT * 0.5 + 8.0)
	text.size = Vector2(CARD_SIZE.x - 36.0, 96.0)
	content.add_child(text)

	var foot: Control
	if evolution:
		foot = _evolution_foot()
	elif deal:
		foot = _deal_foot(id)
	else:
		foot = _level_foot(id, level)
	content.add_child(foot)
	_pin_center(foot, CARD_SIZE.y - ButtonSkin.DROP - 44.0, 28.0)

	# Nadirlik kurdelesi kartın üst kenarına biner.
	var ribbon := Ui.panel(Ui.padded(Ui.box(RARITY_RIBBON.get(rarity, Ui.MUTED), Ui.INK, 14.0, 3.0), 14, 1, 14, 3))
	var ribbon_text := Ui.text(str(BoonRules.RARITY_NAMES.get(rarity, "")), 16, Color.WHITE, true)
	ribbon.add_child(ribbon_text)
	content.add_child(ribbon)
	_pin_center(ribbon, -15.0, 30.0)

	# Sol üstte aile ya da kahraman çipi.
	var chip := _origin_chip(id)
	if chip != null:
		chip.position = Vector2(12, 22)
		content.add_child(chip)
	return button


## Kartın sol üstündeki çip: kahramana özel lütufta portre + kahraman adı,
## aileli lütufta ailenin simgesi + adı; ikisi de yoksa null.
static func _origin_chip(id: String) -> Control:
	var hero_id := BoonRules.hero_of(id)
	if hero_id != "":
		var hero := 0
		for index in HeroCatalog.count():
			if HeroCatalog.id_of(index) == hero_id:
				hero = index
		var chip := _small_chip(PageSkin.upper(HeroCatalog.name_of(hero)), "", HERO_CHIP)
		chip.name = "HeroChip"
		var portrait := TextureRect.new()
		portrait.texture = Ui.portrait(hero_id)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(24, 24)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := chip.get_child(0)
		row.add_child(portrait)
		row.move_child(portrait, 0)
		return chip
	var family := BoonRules.family_of(id)
	if family == "":
		return null
	var info := BoonRules.family(family)
	var made := _small_chip(PageSkin.upper(str(info.get("name", family))), str(info.get("icon", "")),
			family_color(family))
	made.name = "FamilyChip"
	return made


static func _small_chip(content: String, icon: String, color: Color) -> PanelContainer:
	var chip := Ui.panel(Ui.padded(Ui.box(color, color, 13.0, 0.0), 8, 1, 10, 2))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Ui.hbox(4)
	chip.add_child(row)
	if icon != "":
		row.add_child(Ui.icon_rect(icon, 18.0, Color.WHITE))
	row.add_child(Ui.text(content, 15, Color.WHITE, true))
	return chip


static func family_color(family: String) -> Color:
	return Color(str(BoonRules.family(family).get("color", "8a7cb0")))


## Kuzgun Pazarlığı kartının altı: kırmızı "-%20 CAN" çipi.
func _deal_foot(id: String) -> Control:
	var cost := -float((BoonRules.find(id).get("effects", {}) as Dictionary).get("health", 0.0))
	var chip := Ui.panel(Ui.padded(Ui.box(DEAL_CHIP, Ui.INK, 14.0, 3.0), 14, 0, 14, 2))
	chip.name = "DealCost"
	chip.add_child(Ui.text("-%%%d CAN" % roundi(cost * 100.0), 17, Color.WHITE, true))
	return chip


## Evrim kartının sahnesi: iki parçanın resmi, aralarında altın "+".
func _evolution_art(id: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pieces := BoonRules.parts(id)
	for i in pieces.size():
		if i > 0:
			var plus := Ui.text("+", 40, Ui.GOLD_LIGHT, true)
			Ui.outline(plus, 8, ButtonSkin.EDGE)
			plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(plus)
		var bubble := Ui.panel(Ui.padded(Ui.box(Color("fff8ea"), Ui.INK, PART_ICON_SIZE * 0.5, 3.0), 6, 6, 6, 6))
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = ItemIcons.named(BoonRules.icon(pieces[i]))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * (PART_ICON_SIZE - 12.0)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.add_child(picture)
		row.add_child(bubble)
	row.size = row.get_combined_minimum_size()
	return row


## Evrim kartının altı: kırmızı "BİRLEŞTİR" çipi.
func _evolution_foot() -> Control:
	var chip := Ui.panel(Ui.padded(Ui.box(Color("e0473c"), Ui.INK, 14.0, 3.0), 16, 0, 16, 2))
	chip.add_child(Ui.text("BİRLEŞTİR", 17, Color.WHITE, true))
	return chip


## Lütuf Defteri şeridi: başlık, "Keşfedilen evrim n / 6" ve evrim yuvaları.
func _build_book() -> PanelContainer:
	var panel := Ui.panel(Ui.padded(Ui.cream_card(20.0), 18, 8, 18, 8))
	panel.name = "BoonBook"
	var row := Ui.hbox(18)
	panel.add_child(row)
	var words := Ui.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(Ui.text("Lütuf Defteri", 22, Ui.INK, true))
	_book_count = Ui.text("", 16, Color("7a6a9a"), true)
	words.add_child(_book_count)
	_book_slots = Ui.hbox(10)
	row.add_child(_book_slots)
	return panel


## Defteri bu cihazın kaydından yeniden çizer (bulunan: resmi, bulunmayan: ?).
func _refresh_book() -> void:
	var found := BoonBook.discovered()
	var all := BoonRules.evolution_ids()
	_book.visible = not all.is_empty()
	_book_count.text = "Keşfedilen evrim %d / %d" % [found.size(), all.size()]
	for child in _book_slots.get_children():
		child.queue_free()
	for id in all:
		_book_slots.add_child(BoonBook.slot(id, found.has(id), BOOK_SLOT))


## Lütuf Aileleri şeridi: başlık ve dört ailenin ilerlemesi (üçer nokta).
func _build_families() -> PanelContainer:
	var panel := Ui.panel(Ui.padded(Ui.cream_card(20.0), 18, 8, 18, 8))
	panel.name = "BoonFamilies"
	var row := Ui.hbox(18)
	panel.add_child(row)
	var words := Ui.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(Ui.text("Lütuf Aileleri", 22, Ui.INK, true))
	words.add_child(Ui.text("Aynı aileden %d lütuf: aile gücü" % BoonRules.family_size(), 16, Color("7a6a9a"), true))
	_family_cells = Ui.hbox(18)
	row.add_child(_family_cells)
	return panel


## Şeridi lütuflara göre yeniden çizer. Gücü açılan ailenin simgesi altın
## halkalıdır; dokununca (ipucu) gücün etkisi yazar.
func refresh_families(levels: Dictionary) -> void:
	for child in _family_cells.get_children():
		child.queue_free()
	var counts := BoonRules.family_counts(levels)
	var size := BoonRules.family_size()
	for family in BoonRules.family_ids():
		var info := BoonRules.family(family)
		var color := family_color(family)
		var count := int(counts.get(family, 0))
		var active := count >= size
		var cell := Ui.hbox(6)
		cell.name = "Family_" + family
		cell.tooltip_text = "%s gücü: %s" % [str(info.get("name", "")), str(info.get("text", ""))]
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bubble := Ui.panel(Ui.box(color, Ui.GOLD_LIGHT if active else Ui.INK, 21.0, 4.0 if active else 3.0))
		bubble.custom_minimum_size = Vector2(42, 42)
		var icon := Ui.icon_rect(str(info.get("icon", "")), 22.0, Color.WHITE)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bubble.add_child(icon)
		cell.add_child(bubble)
		var pips := Ui.hbox(4)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for i in size:
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2.ONE * FAMILY_DOT
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.add_theme_stylebox_override("panel",
					Ui.box(color if i < count else FAMILY_EMPTY, Ui.INK, FAMILY_DOT * 0.5, 3.0))
			pips.add_child(dot)
		cell.add_child(pips)
		_family_cells.add_child(cell)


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
	var skin := card.get_meta(&"skin") as ShaderMaterial
	var tween := card.create_tween().set_parallel(true)
	tween.tween_property(card, "scale", Vector2(1.1, 1.1), 0.1)
	tween.tween_method(func(v: float) -> void: skin.set_shader_parameter(&"flash", v), 0.7, 0.0, 0.3)


func _on_reroll() -> void:
	var boons := BoonServer.current
	if boons == null or not boons.local_choosing() or int(boons.local_offer.get("rerolls", 0)) <= 0:
		return
	# Yeni kartlar gelene kadar düğme bir daha basılmasın.
	boons.local_offer["rerolls"] = 0
	boons.request_reroll()


## Kartlar sırayla, ters yüzden çevrilir gibi açılır: yatayda daralmış hâlden
## açılır, bir an beyaz parlar ve hafifçe yaylanır. "Efektleri azalt" açıksa anlık.
func _reveal(card: Control, index: int) -> void:
	var skin := card.get_meta(&"skin") as ShaderMaterial
	if LocalProfile.reduce_effects:
		return
	card.scale = Vector2(0.0, 0.92)
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_interval(0.09 * index)
	tween.tween_callback(func() -> void: Sfx.play(&"ui_tap"))
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, 0.1)
	tween.tween_property(card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: skin.set_shader_parameter(&"flash", v), 0.8, 0.0, 0.45)


## Düğümü kartın ortasına, üstten `top` aşağıya sabitler; genişliği içeriğe
## göre kendiliğinden ayarlanır (iki yana eşit büyür).
static func _pin_center(node: Control, top: float, height: float) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER_TOP)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.offset_left = 0.0
	node.offset_right = 0.0
	node.offset_top = top
	node.offset_bottom = top + height


## Kartın altı: yeni lütufta altın "YENİ" çipi; yükseltmede seviye noktaları
## (dolu: sahip olunan, parlayan altın: bu seçimle gelecek, boş: kalan).
func _level_foot(id: String, level: int) -> Control:
	if level <= 0:
		var chip := Ui.panel(Ui.padded(Ui.box(Ui.GOLD_LIGHT, Ui.INK, 14.0, 3.0), 14, 0, 14, 2))
		chip.add_child(Ui.text("YENİ", 17, Ui.INK, true))
		return chip
	var row := Ui.hbox(7)
	var most := maxi(BoonRules.max_level(id), level + 1)
	for i in most:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(18, 18)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := Color("8a7cb0")
		if i == level:
			fill = Ui.GOLD_LIGHT
		elif i > level:
			fill = Color("e6dcc4")
		var style := Ui.box(fill, Ui.INK, 9.0, 3.0)
		dot.add_theme_stylebox_override("panel", style)
		row.add_child(dot)
		if i == level and not LocalProfile.reduce_effects:
			dot.pivot_offset = Vector2(9, 9)
			var pulse := dot.create_tween().set_loops()
			pulse.tween_property(dot, "scale", Vector2.ONE * 1.25, 0.45).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(dot, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	return row
