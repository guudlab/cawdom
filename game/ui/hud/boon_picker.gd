class_name BoonPicker
extends Control
## Savaş Lütfu seçimi, "Şeker Tezgâhı" görünüşü (Kaan'ın seçimi 2026-12-13,
## /mnt/project-files/dukkan-lutuf/b-*): dalga temizlenince ekran şeker
## renklerine bürünür, üç kart elde tutulur gibi yelpaze hâlinde aşağıdan
## yaylanarak gelir, her biri konfetiyle açılır. Kartın üstü lütfun ailesinin
## renginde, ortasında büyük düz beyaz simge; nadirlik yıldızla ve yazıyla
## (yalnız renge dayanmaz). Seçilen kart düzleşip büyür, ötekiler düşer;
## aileli lütuf çıkartmaya dönüp alttaki "Çıkartma albümü"ndeki yuvasına
## yapışır. Aile tamamlanırsa "Kor seti tamam!" afişi çıkar.
##
## Efekt kademeleri (game-feel): kartların gelişi küçük, seçim orta, aile
## tamamlanması büyük. Her hareket dinlenme değerine döner; "Efektleri azalt"
## açıksa kartlar yerinde belirir, seçim anında kapanır.
##
## Kartları ve kararı sunucu verir (BoonServer); bu sınıf yalnızca gösterir ve
## dokunuşu iletir. Seçerken girdi sıfırlanır (BoonServer.is_choosing) ve oyun
## kontrolleri gizlenir (covers_screen).

const CARD_SIZE: Vector2 = Vector2(250.0, 340.0)
const CARD_SHADER: Shader = preload("res://ui/hud/boon_candy.gdshader")
const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")
## Kartın üstündeki renkli sahnenin yüksekliği (kenar boşluğu dahil değil).
const ART_INSET: float = 10.0
const ART_HEIGHT: float = 176.0
const GLYPH_SIZE: float = 118.0
const CARD_GAP: float = 30.0
## Yelpaze: yandaki kartların eğimi (derece) ve aşağı inişi.
const FAN_ANGLE: float = 7.0
const FAN_DROP: float = 20.0
## Eski kart renkleri: HUD'daki lütuf çipleri hâlâ bunları kullanır.
const RARITY_TOP: Dictionary = {
	"common": Color("ffd77a"),
	"rare": Color("8fd3ff"),
	"epic": Color("ff9cc6"),
	"evolution": Color("ffc94a"),
	"deal": Color("ff9cc6"),
}
## Nadirlik hapının rengi ve yıldız sayısı.
const RARITY_PILL: Dictionary = {
	"common": Color("b9b2d9"),
	"rare": Color("3b8cf0"),
	"epic": Color("b04bff"),
	"evolution": Color("e0473c"),
	"deal": Color("3a1020"),
}
const RARITY_STARS: Dictionary = {"common": 1, "rare": 2, "epic": 3, "evolution": 3, "deal": 0}
## Ailesiz lütufların sahnesi: [üst, alt, simge gölgesi].
const HERO_ART: Array = [Color("ffd45a"), Color("f08a12"), Color("9a4d00")]
const PLAIN_ART: Dictionary = {
	"common": [Color("ffe08a"), Color("f0a020"), Color("9a5a00")],
	"rare": [Color("8fd6ff"), Color("2f7fe0"), Color("1a4f99")],
	"epic": [Color("e0a0ff"), Color("9a4be0"), Color("5a1f9a")],
	"evolution": [Color("ffe27a"), Color("f0a018"), Color("9a5a00")],
	"deal": [Color("ff5a78"), Color("5a0f2a"), Color("2a0612")],
}
const HERO_CHIP: Color = Color("e0892b")
const DEAL_CHIP: Color = Color("e0473c")
## Kartın yazı mürekkebi ve açıklama rengi.
const CARD_INK: Color = Color("3a2370")
const CARD_TEXT: Color = Color("6a5a90")
## Arka plan şeker perdesi: üst mor, alt pembe.
const VEIL_TOP: Color = Color(0.4, 0.2, 0.82, 0.9)
const VEIL_BOTTOM: Color = Color(0.95, 0.33, 0.62, 0.84)
const TITLE_EDGE: Color = Color("8a2a8a")
## Albüm yuvaları.
const SLOT: float = 44.0
const SLOT_EMPTY: Color = Color("f4f0ff")
const SLOT_LINE: Color = Color("cfc6e8")
const CONFETTI: Array = [Color("ff5f8f"), Color("ffd45a"), Color("7fd6ff"), Color("7be04a"), Color.WHITE]
## Seçim animasyonunun süreleri (saniye).
const PICK_LIFT: float = 0.24
const PICK_FLY: float = 0.5
const BANNER_SECONDS: float = 1.5
## Evrim kartında iki parçanın simge boyu.
const PART_ICON_SIZE: float = 70.0
## Lütuf Defteri şeridindeki yuvaların boyu.
const BOOK_SLOT: float = 52.0

var roster: PlayerRoster

var _dim: TextureRect
var _center: VBoxContainer
var _over_title: Label
var _title: Label
var _cards: Control
var _bottom: HBoxContainer
var _team_row: HBoxContainer
var _timer: TimerRing
var _reroll: Button
## Lütuf Defteri: bulunan evrimler (bu cihazın kaydı) ve ? yuvaları.
var _book: PanelContainer
var _book_count: Label
var _book_slots: HBoxContainer
## Çıkartma albümü (Lütuf Aileleri): dört aile, üçer yuva.
var _families: PanelContainer
var _family_cells: HBoxContainer
var _family_slots: Dictionary = {}
var _levels: Dictionary = {}
## Seçimden sonra (ya da kart beklenirken) üstte kalan küçük şerit.
var _wait_pill: PanelContainer
var _wait_label: Label
## Gösterilen kartların turu ve kimlikleri (aynıysa yeniden kurulmaz).
var _shown_key: String = ""
## Bu turda kart seçildi (sunucunun onayı gelene kadar kartlar gizli kalır).
var _sent_round: int = -1
var _team_key: String = ""
## Seçim animasyonu bu ana kadar sürer (Time.get_ticks_msec).
var _anim_until: int = 0
var _banner: Control


## Kalan süre halkası (sayı ortada, halka azalır).
class TimerRing extends Control:
	var seconds: int = 10
	var total: float = 10.0
	var ring: Color = Color("ff3f7e")
	var _label: Label

	func _init() -> void:
		custom_minimum_size = Vector2(62, 62)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label = Ui.text("", 26, TITLE_EDGE, true)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_label)

	func show_seconds(left: int, of: float) -> void:
		seconds = left
		total = maxf(of, 1.0)
		_label.text = str(left)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 5.0
		draw_circle(c + Vector2(0, 3), r + 5.0, Color(0, 0, 0, 0.15))
		draw_circle(c, r + 5.0, Color.WHITE)
		draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.08), 6.0, true)
		var part := clampf(float(seconds) / total, 0.0, 1.0)
		if part > 0.0:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * part, 48, ring, 6.0, true)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var veil := Gradient.new()
	veil.colors = PackedColorArray([VEIL_TOP, VEIL_BOTTOM])
	var veil_texture := GradientTexture2D.new()
	veil_texture.gradient = veil
	veil_texture.fill_from = Vector2(0.5, 0.0)
	veil_texture.fill_to = Vector2(0.5, 1.0)
	veil_texture.width = 4
	veil_texture.height = 64
	_dim = TextureRect.new()
	_dim.name = "Veil"
	_dim.texture = veil_texture
	_dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dim.stretch_mode = TextureRect.STRETCH_SCALE
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Üstteki dalga göstergesinin altında kalsın diye biraz aşağıda ortalanır.
	holder.offset_top = 64.0
	add_child(holder)
	_center = Ui.vbox(4)
	_center.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_child(_center)

	var chip := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 14.0, 0.0), 16, 0, 16, 2))
	chip.name = "OverTitle"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_center.add_child(chip)
	_over_title = Ui.text("", 18, TITLE_EDGE, true)
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(_over_title)
	_title = Ui.text("Bir lütuf seç!", 50, Color.WHITE, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_title, 14, TITLE_EDGE)
	_title.add_theme_constant_override("line_spacing", -14)
	_center.add_child(_title)

	_cards = Control.new()
	_cards.name = "Cards"
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.custom_minimum_size = Vector2(CARD_SIZE.x * 3.0 + CARD_GAP * 2.0 + 40.0, CARD_SIZE.y + FAN_DROP + 24.0)
	_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cards.child_entered_tree.connect(func(_node: Node) -> void: _layout_cards.call_deferred())
	_center.add_child(_cards)

	_bottom = Ui.hbox(14)
	_bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	_center.add_child(_bottom)
	_team_row = Ui.hbox(12)
	_team_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom.add_child(_team_row)
	_timer = TimerRing.new()
	_timer.name = "Timer"
	_timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_timer)
	_reroll = Ui.button("Yenile (1)", ButtonSkin.Role.NEUTRAL, 24)
	_reroll.name = "Reroll"
	_reroll.custom_minimum_size = Vector2(150, 62)
	_reroll.pressed.connect(_on_reroll)
	_bottom.add_child(_reroll)

	# Albüm (ya da Defter) süre ve Yenile ile aynı satırda: yükseklik iPhone'a sığar.
	_book = _build_book()
	_book.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_book)
	_bottom.move_child(_book, 1)
	_families = _build_families()
	_families.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bottom.add_child(_families)
	_bottom.move_child(_families, 1)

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
	var animating := Time.get_ticks_msec() < _anim_until
	if animating and (hunt == null or hunt.phase != HuntRules.Phase.INTERMISSION):
		# Dalga başladı: seçim animasyonu ekranda kalıp oyuncuyu kör etmesin.
		_anim_until = 0
		animating = false
	var active := boons != null and local != null and Session.is_active() and not DuelDirector.is_on() \
			and hunt != null and hunt.phase == HuntRules.Phase.INTERMISSION and boons.is_open()
	if not active and not animating:
		visible = false
		_shown_key = ""
		return
	visible = true
	var choosing := active and boons.local_choosing() and _sent_round != boons.round_id
	_dim.visible = choosing or animating
	_center.visible = choosing or animating
	_wait_pill.visible = active and not choosing and not animating
	if animating:
		return
	if choosing:
		_show_offer(boons, local)
		_update_team(boons, local)
	elif active:
		_wait_label.text = "Takım lütfunu seçiyor...  %d" % boons.seconds_left()


## Kartlar (ya da seçim animasyonu) ekranı kaplıyor mu? Kaplarken oyun
## kontrolleri gizlenir (bkz. GameUi._picking_boon).
func covers_screen() -> bool:
	return visible and _center.visible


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
	for node: Control in [_team_row, _timer, _reroll]:
		node.visible = true
	_over_title.text = "DALGA %d TEMİZLENDİ" % boons.round_wave
	var has_evolution := false
	for id: Variant in ids:
		has_evolution = has_evolution or BoonRules.is_evolution(str(id))
	if has_evolution:
		_over_title.text += "  ·  İKİ LÜTFUN BİRLEŞEBİLİR!"
	var levels := boons.levels_of(local.slot)
	# Alttaki şerit: evrim kartı varsa Lütuf Defteri, yoksa çıkartma albümü.
	_refresh_book()
	refresh_families(levels)
	_book.visible = _book.visible and has_evolution
	_families.visible = not has_evolution and not BoonRules.families().is_empty()
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for i in ids.size():
		var card := _make_card(str(ids[i]), int(levels.get(str(ids[i]), 0)), i)
		_cards.add_child(card)
	_layout_cards()
	for card in _cards.get_children():
		_reveal(card as Control, card.get_index(), _cards.get_child_count())


## Kartları yelpaze gibi dizer: ortadaki dik, yandakiler dışa eğik ve biraz
## aşağıda. Yeri belli olan kart (dinlenme yeri kayıtlı) bir daha taşınmaz.
func _layout_cards() -> void:
	var count := _cards.get_child_count()
	var width := _cards.custom_minimum_size.x
	for card: Control in _cards.get_children():
		if card.has_meta(&"rest"):
			continue
		var k := float(card.get_index()) - float(count - 1) * 0.5
		var rest := Vector2(width * 0.5 + k * (CARD_SIZE.x + CARD_GAP) - CARD_SIZE.x * 0.5,
				18.0 + absf(k) * FAN_DROP)
		card.set_meta(&"rest", rest)
		card.set_meta(&"tilt", k * FAN_ANGLE)
		card.size = CARD_SIZE
		card.pivot_offset = CARD_SIZE * 0.5
		card.position = rest
		card.rotation_degrees = k * FAN_ANGLE


## Tek kart (Şeker Tezgâhı): kalın beyaz kenarlı kart; üstte ailenin
## renginde dönen ışıklı sahne ve büyük düz beyaz simge, üst kenarda nadirlik
## yıldızları, sağ kenarda aile (ya da kahraman) çıkartması, altta ad,
## açıklama ve "NADİR · KOR" hapı. Yükseltmede sahnenin sol üstünde seviye.
func _make_card(id: String, level: int, index: int) -> Control:
	var rarity := BoonRules.rarity(id)
	var evolution := rarity == BoonRules.EVOLUTION
	var deal := BoonRules.is_deal(id)
	var family := BoonRules.family_of(id)
	var hero_id := BoonRules.hero_of(id)
	var colors := card_colors(id)
	var button := Button.new()
	button.name = "Card%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE
	button.size = CARD_SIZE
	button.pivot_offset = CARD_SIZE * 0.5
	button.set_meta(&"boon", id)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(_on_card.bind(index, button))
	PressFeel.attach(button, &"ui_tap")

	# Gövde: kart şekli ve sahne gölgelendiricide çizilir.
	var skin := ShaderMaterial.new()
	skin.shader = CARD_SHADER
	var pad := 14.0
	skin.set_shader_parameter(&"rect_size", CARD_SIZE + Vector2.ONE * pad * 2.0)
	skin.set_shader_parameter(&"pad", pad)
	skin.set_shader_parameter(&"inset", ART_INSET)
	skin.set_shader_parameter(&"art_height", ART_HEIGHT)
	skin.set_shader_parameter(&"art_top", colors[0])
	skin.set_shader_parameter(&"art_bottom", colors[1])
	skin.set_shader_parameter(&"epic", 1.0 if rarity == "epic" or evolution else 0.0)
	skin.set_shader_parameter(&"motion", 0.0 if LocalProfile.reduce_effects else 1.0)
	skin.set_shader_parameter(&"sink", ButtonSkin.SINK)
	if deal:
		skin.set_shader_parameter(&"face_color", Color("2a0d1c"))
	button.set_meta(&"skin", skin)
	var body := ColorRect.new()
	body.material = skin
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.position = -Vector2.ONE * pad
	body.size = CARD_SIZE + Vector2.ONE * pad * 2.0
	button.add_child(body)

	# İçerik, basılınca gövdeyle birlikte iner.
	var content := Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = CARD_SIZE
	button.add_child(content)
	button.button_down.connect(func() -> void:
		skin.set_shader_parameter(&"pressed", 1.0)
		content.position.y = ButtonSkin.SINK)
	button.button_up.connect(func() -> void:
		skin.set_shader_parameter(&"pressed", 0.0)
		content.position.y = 0.0)

	var art_center := Vector2(CARD_SIZE.x * 0.5, ART_INSET + ART_HEIGHT * 0.5)
	if evolution:
		var pair := _evolution_art(id)
		pair.position = art_center - pair.size * 0.5
		content.add_child(pair)
	elif deal:
		var crow := PageSkin.picture(CROW, 150.0)
		crow.size = Vector2.ONE * 150.0
		crow.position = art_center - crow.size * 0.5
		content.add_child(crow)
	else:
		var glyph := _glyph(BoonRules.glyph(id), GLYPH_SIZE, colors[2])
		glyph.position = art_center - glyph.size * 0.5
		content.add_child(glyph)

	# Nadirlik yıldızları kartın üst kenarına biner.
	var stars := Ui.hbox(0)
	stars.name = "Stars"
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in int(RARITY_STARS.get(rarity, 1)):
		stars.add_child(Ui.icon_rect("star_fill", 32.0, Ui.GOLD_LIGHT))
	content.add_child(stars)
	_pin_center(stars, -16.0, 32.0)

	# Sağ kenarda aile ya da kahraman çıkartması.
	var sticker := _origin_chip(id)
	if sticker != null:
		sticker.position = Vector2(CARD_SIZE.x - 50.0, ART_INSET + ART_HEIGHT - 44.0)
		content.add_child(sticker)

	if level > 0:
		var up := _small_chip("SEVİYE %d" % (level + 1), "arrow_up", Color(0.1, 0.05, 0.25, 0.45))
		up.name = "Level"
		up.position = Vector2(20, 20)
		content.add_child(up)

	var ink := Color.WHITE if deal else CARD_INK
	var title := Ui.text(BoonRules.display_name(id), 26, ink, true)
	title.name = "Name"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(8.0, ART_INSET + ART_HEIGHT + 6.0)
	title.size = Vector2(CARD_SIZE.x - 16.0, 34.0)
	title.clip_text = true
	content.add_child(title)

	var text := Ui.text(BoonRules.describe(id, level + 1), 17 if evolution else 19,
			Color("ffd0d8") if deal else CARD_TEXT, false, false)
	text.name = "Text"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", -5)
	text.position = Vector2(14.0, ART_INSET + ART_HEIGHT + 40.0)
	text.size = Vector2(CARD_SIZE.x - 28.0, 72.0)
	content.add_child(text)

	var foot: Control
	if evolution:
		foot = _evolution_foot()
	elif deal:
		foot = _deal_foot(id)
	else:
		var label := str(BoonRules.RARITY_NAMES.get(rarity, ""))
		if hero_id != "":
			label += " · " + PageSkin.upper(HeroCatalog.name_of(_hero_index(hero_id)))
		elif family != "":
			label += " · " + PageSkin.upper(str(BoonRules.family(family).get("name", family)))
		foot = _pill(label, RARITY_PILL.get(rarity, Ui.MUTED),
				CARD_INK if rarity == "common" else Color.WHITE)
		foot.name = "RarityPill"
	content.add_child(foot)
	_pin_center(foot, CARD_SIZE.y - 36.0, 28.0)
	return button


## Kartın sahne renkleri [üst, alt, simge gölgesi]: aileli lütufta ailenin
## rengi, kahramana özelde altın turuncu, ötekilerde nadirliğin rengi.
static func card_colors(id: String) -> Array:
	var family := BoonRules.family_of(id)
	if BoonRules.is_deal(id):
		return PLAIN_ART["deal"]
	if family != "":
		var base := family_color(family)
		return [base.lightened(0.32), base.darkened(0.05), base.darkened(0.5)]
	if BoonRules.hero_of(id) != "":
		return HERO_ART
	return PLAIN_ART.get(BoonRules.rarity(id), PLAIN_ART["common"])


## Düz beyaz simge, altında rengin koyu tonunda kalın gölge (çıkartma gibi).
static func _glyph(icon: String, side: float, shade: Color) -> Control:
	var holder := Control.new()
	holder.name = "Glyph"
	holder.size = Vector2.ONE * side
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var under := Ui.icon_rect(icon, side, shade)
	under.size = holder.size
	under.position = Vector2(0, 6)
	holder.add_child(under)
	var top := Ui.icon_rect(icon, side, Color.WHITE)
	top.size = holder.size
	holder.add_child(top)
	return holder


## Kartın sağındaki yuvarlak çıkartma: kahramana özel lütufta kahramanın
## portresi, aileli lütufta ailenin simgesi; ikisi de yoksa null.
static func _origin_chip(id: String) -> Control:
	var hero_id := BoonRules.hero_of(id)
	var family := BoonRules.family_of(id)
	if hero_id == "" and family == "":
		return null
	var fill := HERO_CHIP if hero_id != "" else family_color(family)
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = Color.WHITE
	box.set_border_width_all(5)
	box.set_corner_radius_all(30)
	box.shadow_color = Color(0, 0, 0, 0.2)
	box.shadow_size = 3
	box.shadow_offset = Vector2(0, 3)
	var chip := Panel.new()
	chip.add_theme_stylebox_override("panel", box)
	chip.size = Vector2(60, 60)
	chip.pivot_offset = chip.size * 0.5
	chip.rotation_degrees = 12.0
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art: TextureRect
	if hero_id != "":
		chip.name = "HeroChip"
		chip.tooltip_text = HeroCatalog.name_of(_hero_index(hero_id))
		art = TextureRect.new()
		art.texture = Ui.portrait(hero_id)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.position = Vector2(7, 7)
		art.size = Vector2(46, 46)
	else:
		chip.name = "FamilyChip"
		chip.tooltip_text = str(BoonRules.family(family).get("name", family))
		art = Ui.icon_rect(str(BoonRules.family(family).get("icon", "")), 30.0, Color.WHITE)
		art.position = Vector2(15, 15)
		art.size = Vector2(30, 30)
	chip.add_child(art)
	return chip


static func _small_chip(content: String, icon: String, color: Color) -> PanelContainer:
	var chip := Ui.panel(Ui.padded(Ui.box(color, color, 13.0, 0.0), 8, 1, 10, 2))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Ui.hbox(4)
	chip.add_child(row)
	if icon != "":
		row.add_child(Ui.icon_rect(icon, 18.0, Color.WHITE))
	row.add_child(Ui.text(content, 15, Color.WHITE, true))
	return chip


static func _pill(content: String, fill: Color, ink: Color) -> PanelContainer:
	var pill := Ui.panel(Ui.padded(Ui.box(fill, fill, 13.0, 0.0), 14, 0, 14, 2))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(Ui.text(content, 16, ink, true))
	return pill


static func family_color(family: String) -> Color:
	return Color(str(BoonRules.family(family).get("color", "8a7cb0")))


static func _hero_index(hero_id: String) -> int:
	for index in HeroCatalog.count():
		if HeroCatalog.id_of(index) == hero_id:
			return index
	return 0


## Kuzgun Pazarlığı kartının altı: kırmızı "-%20 CAN" çipi.
func _deal_foot(id: String) -> Control:
	var cost := -float((BoonRules.find(id).get("effects", {}) as Dictionary).get("health", 0.0))
	var chip := Ui.panel(Ui.padded(Ui.box(DEAL_CHIP, DEAL_CHIP, 14.0, 0.0), 12, 0, 14, 2))
	chip.name = "DealCost"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Ui.hbox(6)
	chip.add_child(row)
	row.add_child(Ui.icon_rect("heart_fill", 18.0, Color.WHITE))
	row.add_child(Ui.text("-%%%d CAN" % roundi(cost * 100.0), 17, Color.WHITE, true))
	return chip


## Evrim kartının sahnesi: iki parçanın simgesi beyaz baloncuklarda, arada "+".
func _evolution_art(id: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pieces := BoonRules.parts(id)
	for i in pieces.size():
		if i > 0:
			var plus := Ui.text("+", 44, Color.WHITE, true)
			Ui.outline(plus, 8, Color("9a5a00"))
			plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(plus)
		var colors := card_colors(pieces[i])
		var bubble := Ui.panel(Ui.padded(Ui.box(colors[1], Color.WHITE, PART_ICON_SIZE * 0.5, 4.0), 12, 12, 12, 12))
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.add_child(Ui.icon_rect(BoonRules.glyph(pieces[i]), PART_ICON_SIZE - 24.0, Color.WHITE))
		row.add_child(bubble)
	row.size = row.get_combined_minimum_size()
	return row


## Evrim kartının altı: kırmızı "BİRLEŞTİR" çipi.
func _evolution_foot() -> Control:
	var chip := _pill("BİRLEŞTİR", RARITY_PILL["evolution"], Color.WHITE)
	chip.name = "EvolutionPill"
	return chip


## Lütuf Defteri şeridi: başlık, "Keşfedilen evrim n / 6" ve evrim yuvaları.
func _build_book() -> PanelContainer:
	var panel := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 24.0, 0.0), 18, 8, 18, 8))
	panel.name = "BoonBook"
	var row := Ui.hbox(18)
	panel.add_child(row)
	var words := Ui.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(Ui.text("Lütuf Defteri", 22, CARD_INK, true))
	_book_count = Ui.text("", 16, CARD_TEXT, true)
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


## Çıkartma albümü (Lütuf Aileleri): beyaz şerit, her aileye üç yuva.
func _build_families() -> PanelContainer:
	var panel := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 26.0, 0.0), 18, 8, 18, 8))
	panel.name = "BoonFamilies"
	var row := Ui.hbox(18)
	panel.add_child(row)
	var words := Ui.vbox(-4)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(Ui.text("Çıkartma", 18, CARD_INK, true))
	words.add_child(Ui.text("albümü", 18, CARD_INK, true))
	words.tooltip_text = "Aynı aileden %d lütuf: aile gücü" % BoonRules.family_size()
	_family_cells = Ui.hbox(16)
	row.add_child(_family_cells)
	return panel


## Albümü lütuflara göre yeniden çizer: dolu yuva ailenin renginde çıkartma,
## boş yuva soluk. Gücü açılan ailenin yuvaları altın kenarlıdır; dokununca
## (ipucu) gücün etkisi yazar.
func refresh_families(levels: Dictionary) -> void:
	_levels = levels.duplicate()
	_family_slots.clear()
	for child in _family_cells.get_children():
		_family_cells.remove_child(child)
		child.queue_free()
	var counts := BoonRules.family_counts(levels)
	var size := BoonRules.family_size()
	for family in BoonRules.family_ids():
		var info := BoonRules.family(family)
		var count := int(counts.get(family, 0))
		var cell := Ui.hbox(6)
		cell.name = "Family_" + family
		cell.tooltip_text = "%s gücü: %s" % [str(info.get("name", "")), str(info.get("text", ""))]
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var slots: Array[Panel] = []
		for i in size:
			var slot := Panel.new()
			slot.name = "Slot%d" % i
			slot.custom_minimum_size = Vector2.ONE * SLOT
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_paint_slot(slot, family, i < count, count >= size)
			cell.add_child(slot)
			slots.append(slot)
		_family_slots[family] = slots
		_family_cells.add_child(cell)


func _paint_slot(slot: Panel, family: String, filled: bool, complete: bool) -> void:
	for child in slot.get_children():
		child.queue_free()
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(12)
	if filled:
		box.bg_color = family_color(family)
		box.border_color = Ui.GOLD_LIGHT if complete else family_color(family).darkened(0.25)
		box.set_border_width_all(3 if complete else 0)
		box.border_width_bottom = 4 if not complete else 3
		var icon := Ui.icon_rect(str(BoonRules.family(family).get("icon", "")), SLOT - 18.0, Color.WHITE)
		icon.position = Vector2(9, 8)
		icon.size = Vector2.ONE * (SLOT - 18.0)
		slot.add_child(icon)
	else:
		box.bg_color = SLOT_EMPTY
		box.border_color = SLOT_LINE
		box.set_border_width_all(3)
	slot.add_theme_stylebox_override("panel", box)


func _update_team(boons: BoonServer, local: Player) -> void:
	var parts: PackedStringArray = []
	for avatar: Player in roster.slots:
		if avatar.peer_id != 0 and avatar != local:
			parts.append("%d:%d:%d" % [avatar.slot, avatar.hero, boons.state_of(avatar.slot)])
	var key := ",".join(parts) + "|%d" % boons.seconds_left()
	if key == _team_key:
		return
	_team_key = key
	_timer.show_seconds(boons.seconds_left(), float(BoonRules.pick_ticks()) / Balance.TICKRATE)
	for child in _team_row.get_children():
		child.queue_free()
	if parts.is_empty():
		return
	for avatar: Player in roster.slots:
		if avatar.peer_id == 0 or avatar == local:
			continue
		var chip := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 28.0, 0.0), 6, 5, 16, 5))
		_team_row.add_child(chip)
		var row := Ui.hbox(8)
		chip.add_child(row)
		var portrait := UiPortrait.new(38.0, Ui.player_color(avatar.slot))
		portrait.set_texture(Ui.portrait(HeroCatalog.id_of(avatar.hero)))
		row.add_child(portrait)
		var name_label := Ui.text(avatar.shown_name(), 19, CARD_INK, true)
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_label)
		var done := boons.state_of(avatar.slot) == BoonServer.State.CHOSEN
		var state := Ui.text("seçti ✓" if done else "seçiyor...", 19,
				Color("2c9a54") if done else TITLE_EDGE, true)
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)


func _on_card(index: int, card: Control) -> void:
	var boons := BoonServer.current
	if boons == null or not boons.local_choosing():
		return
	_sent_round = boons.round_id
	boons.request_pick(index)
	_celebrate(card)


## Seçim (orta kademe; aile tamamlanırsa büyük): seçilen kart düzleşip büyür,
## ötekiler düşer; aileli lütuf çıkartma olup albümdeki yuvasına yapışır.
func _celebrate(card: Control) -> void:
	if LocalProfile.reduce_effects or not is_inside_tree():
		return
	var id := str(card.get_meta(&"boon", ""))
	var family := BoonRules.family_of(id)
	var slot: Control = null
	var completes := false
	if family != "" and _families.visible and _family_slots.has(family):
		var counts := BoonRules.family_counts(_levels)
		var before := int(counts.get(family, 0))
		var after := int(BoonRules.family_counts(BoonRules.add(_levels.duplicate(), id)).get(family, 0))
		if after > before and before < (_family_slots[family] as Array).size():
			slot = (_family_slots[family] as Array)[before]
			completes = after >= BoonRules.family_size()
	var seconds := PICK_LIFT + 0.25 + (PICK_FLY + 0.35 if slot != null else 0.3)
	if completes:
		seconds += BANNER_SECONDS
	_anim_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	for node: Control in [_team_row, _timer, _reroll]:
		node.visible = false
	for other: Control in _cards.get_children():
		other.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stop_bob(other)
		if other == card:
			continue
		var rest: Vector2 = other.get_meta(&"rest", other.position)
		var fall := other.create_tween().set_parallel(true)
		fall.tween_property(other, "position:y", rest.y + 560.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(other, "rotation_degrees", float(other.get_meta(&"tilt", 0.0)) * 3.0, 0.45)
		fall.tween_property(other, "modulate:a", 0.0, 0.45)
	var rest: Vector2 = card.get_meta(&"rest", card.position)
	var skin := card.get_meta(&"skin") as ShaderMaterial
	var lift := card.create_tween()
	lift.set_parallel(true)
	lift.tween_property(card, "position:y", rest.y - 50.0, PICK_LIFT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lift.tween_property(card, "rotation_degrees", 0.0, PICK_LIFT)
	lift.tween_property(card, "scale", Vector2.ONE * 1.15, PICK_LIFT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if skin != null:
		lift.tween_method(func(v: float) -> void: skin.set_shader_parameter(&"flash", v), 0.6, 0.0, 0.3)
	lift.set_parallel(false)
	lift.tween_interval(0.25)
	if slot == null:
		# Ailesiz lütuf: kart parlayıp içine çekilir.
		lift.tween_callback(func() -> void: _confetti(card.get_global_rect().get_center(), 22))
		lift.set_parallel(true)
		lift.tween_property(card, "scale", Vector2.ONE * 1.35, 0.3).set_trans(Tween.TRANS_SINE)
		lift.tween_property(card, "modulate:a", 0.0, 0.3)
		return
	# Aileli lütuf: kart dönerek küçülür ve yuvaya yapışır.
	lift.tween_callback(func() -> void:
		var target := slot.get_global_rect().get_center()
		var origin := _cards.get_global_rect().position
		var end := target - origin - CARD_SIZE * 0.5
		var fly := card.create_tween().set_parallel(true)
		fly.tween_property(card, "position", end, PICK_FLY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.tween_property(card, "scale", Vector2.ONE * 0.16, PICK_FLY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.tween_property(card, "rotation_degrees", 360.0, PICK_FLY)
		fly.set_parallel(false)
		fly.tween_callback(func() -> void:
			card.visible = false
			_stick(slot, family, completes)))


## Çıkartma yuvasına yapışır: yuva dolar, zıplar, konfeti saçılır; aile
## tamamlandıysa afiş çıkar.
func _stick(slot: Control, family: String, completes: bool) -> void:
	Sfx.play(&"ui_confirm")
	var size := BoonRules.family_size()
	var cell := slot.get_parent()
	for other in cell.get_children():
		if other is Panel:
			var index := other.get_index()
			_paint_slot(other as Panel, family, index <= slot.get_index(), completes and index < size)
	slot.pivot_offset = slot.size * 0.5
	slot.scale = Vector2.ONE * 1.6
	slot.rotation_degrees = 20.0
	var pop := slot.create_tween().set_parallel(true)
	pop.tween_property(slot, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(slot, "rotation_degrees", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_confetti(slot.get_global_rect().get_center(), 26 if completes else 14)
	if completes:
		_show_banner(family)


## "Kor seti tamam!" afişi ve ailenin gücü (büyük kademe; tek flaş yok).
func _show_banner(family: String) -> void:
	if _banner != null and is_instance_valid(_banner):
		_banner.queue_free()
	var info := BoonRules.family(family)
	var color := family_color(family)
	var column := Ui.vbox(6)
	column.name = "SetBanner"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 40.0, 0.0), 30, 8, 34, 10))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(pill)
	var row := Ui.hbox(14)
	pill.add_child(row)
	var badge := Ui.panel(Ui.box(color, color, 26.0, 0.0))
	badge.custom_minimum_size = Vector2(52, 52)
	var icon := Ui.icon_rect(str(info.get("icon", "")), 32.0, Color.WHITE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_child(icon)
	row.add_child(badge)
	row.add_child(Ui.text("%s seti tamam!" % str(info.get("name", family)), 42, color.darkened(0.15), true))
	var power := Ui.text(str(info.get("text", "")), 24, Color.WHITE, true)
	Ui.outline(power, 8, TITLE_EDGE)
	power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(power)
	add_child(column)
	column.size = column.get_combined_minimum_size()
	column.position = Vector2((size.x - column.size.x) * 0.5, size.y * 0.36)
	column.pivot_offset = column.size * 0.5
	column.scale = Vector2.ONE * 0.3
	column.modulate.a = 0.0
	_banner = column
	var tween := column.create_tween()
	tween.set_parallel(true)
	tween.tween_property(column, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(column, "modulate:a", 1.0, 0.15)
	tween.set_parallel(false)
	tween.tween_interval(BANNER_SECONDS - 0.4)
	tween.tween_property(column, "modulate:a", 0.0, 0.25)
	tween.tween_callback(column.queue_free)
	_confetti(column.position + column.size * 0.5 + get_global_rect().position, 36)


## Şeker renklerinde tek seferlik konfeti (ekran koordinatında `at`).
func _confetti(at: Vector2, amount: int) -> void:
	if LocalProfile.reduce_effects:
		return
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = amount
	burst.lifetime = 1.0
	burst.position = at - get_global_rect().position
	burst.direction = Vector2(0, -1)
	burst.spread = 180.0
	burst.gravity = Vector2(0, 720)
	burst.initial_velocity_min = 220.0
	burst.initial_velocity_max = 460.0
	burst.angular_velocity_min = -400.0
	burst.angular_velocity_max = 400.0
	burst.scale_amount_min = 7.0
	burst.scale_amount_max = 12.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.colors = PackedColorArray(CONFETTI)
	burst.color_initial_ramp = ramp
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.7, 1.0])
	burst.color_ramp = fade
	add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _on_reroll() -> void:
	var boons := BoonServer.current
	if boons == null or not boons.local_choosing() or int(boons.local_offer.get("rerolls", 0)) <= 0:
		return
	# Yeni kartlar gelene kadar düğme bir daha basılmasın.
	boons.local_offer["rerolls"] = 0
	boons.request_reroll()


## Kartlar elde açılan yelpaze gibi aşağıdan yaylanarak gelir; yerine oturunca
## bir an parlar, konfeti saçar ve hafifçe süzülmeye başlar.
func _reveal(card: Control, index: int, count: int) -> void:
	var skin := card.get_meta(&"skin") as ShaderMaterial
	if LocalProfile.reduce_effects:
		return
	var rest: Vector2 = card.get_meta(&"rest", card.position)
	var tilt := float(card.get_meta(&"tilt", 0.0))
	var k := float(index) - float(count - 1) * 0.5
	card.position = Vector2(_cards.custom_minimum_size.x * 0.5 - CARD_SIZE.x * 0.5 - k * 40.0, rest.y + 480.0)
	card.rotation_degrees = 0.0
	card.scale = Vector2.ONE * 0.7
	var tween := card.create_tween()
	tween.tween_interval(0.12 + 0.12 * index)
	tween.tween_callback(func() -> void: Sfx.play(&"ui_tap"))
	tween.set_parallel(true)
	tween.tween_property(card, "position", rest, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation_degrees", tilt, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		_confetti(card.get_global_rect().get_center(), 12)
		_bob(card, rest, index))
	tween.parallel().tween_method(func(v: float) -> void: skin.set_shader_parameter(&"flash", v), 0.7, 0.0, 0.35)


func _bob(card: Control, rest: Vector2, index: int) -> void:
	if not is_instance_valid(card):
		return
	var bob := card.create_tween().set_loops()
	bob.tween_property(card, "position:y", rest.y - 8.0, 1.1 + 0.15 * index).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(card, "position:y", rest.y, 1.1 + 0.15 * index).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	card.set_meta(&"bob", bob)


static func _stop_bob(card: Control) -> void:
	var bob: Variant = card.get_meta(&"bob", null)
	if bob is Tween and (bob as Tween).is_valid():
		(bob as Tween).kill()


## Düğümü kartın ortasına, üstten `top` aşağıya sabitler; genişliği içeriğe
## göre kendiliğinden ayarlanır (iki yana eşit büyür).
static func _pin_center(node: Control, top: float, height: float) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER_TOP)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.offset_left = 0.0
	node.offset_right = 0.0
	node.offset_top = top
	node.offset_bottom = top + height
