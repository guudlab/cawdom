class_name LobbyScreen
extends Control
## Ana lobi: ortada büyük tek kahraman (başının üstünde seviye ve adı, iki
## yanında arkadaş davet yuvaları), solda menü, sol altta büyük Sezon Yolu ve
## Krallık karoları, sağda Düello ve Oda, sağ altta bölüm çubuğu ve "Ava çık".
## Arkasında LobbyStage'in 3B sahnesi görünür. Kahraman, Kahramanlar
## penceresinden değiştirilir.
##
## Bu ekran yalnızca istekte bulunur (sinyal yayar); oturumu GameUi başlatır.
##
## PLACEHOLDER: Ekipman, krallık, görevler ve dükkân henüz yok; düğmeleri
## "Yakında" penceresi açar. Elmas ve güç gibi değerler de bu sistemlerle
## birlikte gelecek; o zamana kadar ekranda uydurma sayı gösterilmez.
## Seçili kahramanın seviyesi ve XP'si profil kartında, harcanmamış yetenek
## puanı Ekipman karosundaki kırmızı rozette görünür (ilerleme kaydından).

signal play_requested()
## Dost Düellosu odası kur (tek başına bota karşı, ya da Wi-Fi'da arkadaşla).
signal duel_requested(team_size: int)
signal join_requested(address: String)
## Bekleme odası kur: 0 av, 1-2 düello (takım başına oyuncu).
signal room_requested(team_size: int)
## Karga Kulesi: tek başına (`team` false) ya da kule odası kurarak.
signal tower_requested(team: bool)
signal guest_requested(backend_address: String)
signal host_only_requested()
signal hero_selected(hero: int)
signal profile_changed()

## Menü karoları. "size" verilenler sol alttaki büyük karolardır; diğerleri
## soldaki ince sütunda durur.
const MENU: Array[Dictionary] = [
	{"id": "heroes", "label": "Kahramanlar", "icon": "heroes", "color": "3fa9ff", "soon": ""},
	{"id": "gear", "label": "Ekipman", "icon": "sword", "color": "ff8a3d", "soon": ""},
	{"id": "tower", "label": "Kule", "icon": "tower", "color": "7b6cff", "soon": ""},
	{"id": "shop", "label": "Dükkân", "icon": "shop", "color": "2fbfa8",
		"soon": "Altınla alınan eşyalar ve teklifler burada olacak."},
	{"id": "season", "label": "Sezon Yolu", "icon": "star", "color": "ff6f9a", "soon": "",
		"size": Vector2(196, 122)},
	{"id": "kingdom", "label": "Krallık", "icon": "castle", "color": "9a7bff", "soon": "",
		"size": Vector2(150, 122)},
]
## Büyük karoların simge ve yazı boyu.
const FEATURE_ICON := 50.0
const FEATURE_TEXT := 22
## Menü karosunun boyu (alt kalınlık dahil) ve karolar arası boşluk. Karolar
## solda ince tek sütun olur ki ortadaki kahraman açıkta kalsın.
const TILE_SIZE := Vector2(132, 82)
const TILE_GAP := 10
const TILE_ICON := 32.0
## Karo yazısının iki yanında bırakılan boşluk ve yazının dış çizgisi.
const TILE_TEXT_PAD := 7.0
## Sağ alttaki ana düğme ve sağ sütundaki kare düğmeler.
const PLAY_SIZE := Vector2(300, 112)
const SIDE_SIZE := Vector2(112, 104)
const TILE_TEXT_OUTLINE := 6

var stage: LobbyStage

var _profile_portrait: UiPortrait
var _profile_name: Label
var _profile_role: Label
var _level_chip: PanelContainer
var _level_label: Label
var _xp_bar: UiBar
var _xp_label: Label
## Ekipman karosundaki harcanmamış yetenek puanı rozeti.
var _skill_badge: PanelContainer
var _skill_badge_label: Label
var _gold_pill: PanelContainer
var _gold_label: Label
## Kahramanın başının üstündeki seviye + ad etiketi.
var _head_tag: PanelContainer
var _head_level: Label
var _head_name: Label
var _costume_button: Button
## Kahramanın iki yanındaki arkadaş davet yuvaları (dokununca oda açılır).
var _invites: Array[Button] = []
var _status: Label
var _status_box: PanelContainer
var _play_button: ShinyButton

var _heroes_modal: UiModal
## Taç göstergesi (toplanan Taç Tüyleri; dokununca Masal Defteri açılır).
var _crown: CrownMeter
var _tale_book: TaleBook
var _hero_cards: Array[Dictionary] = []
var _join_modal: UiModal
var _duel_modal: UiModal
var _version: Label
var _join_address: LineEdit
var _settings_modal: UiModal
var _name_edit: LineEdit
var _backend_edit: LineEdit
var _soon_modal: UiModal
var _gear_modal: GearModal
var _season_modal: SeasonModal
var _costume_modal: CostumeModal
var _trophy_modal: TrophyModal
var _tower_modal: TowerModal
var _kingdom_screen: KingdomScreen
var _trophy_label: Label
var _trophy_badge: PanelContainer
var _chest_opening: ChestOpening
## Sezon Yolu karosundaki alınmamış ödül rozeti.
var _season_badge: PanelContainer
var _season_badge_label: Label
var _soon_text: Label

# Kenarlara göre konumlanan kaplar; güvenli alan değişince yeniden yerleşir.
var _profile_button: Button
var _top_right_box: HBoxContainer
var _menu_box: GridContainer
var _feature_row: HBoxContainer
var _side_box: VBoxContainer
var _play_row: HBoxContainer
var _chapter_portrait: UiPortrait
var _chapter_label: Label
var _chapter_name: Label
var _chapter_arrows: Array[Button] = []
## Oynanabilecek en son bölüm (ilerleme kaydından; yeni oyuncuda 0).
var _unlocked: int = 0
var _progress_seen: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_shade()
	_build_profile()
	_build_top_right()
	_build_menu()
	_build_hero_overlay()
	_crown = CrownMeter.new(true)
	_crown.pressed.connect(func() -> void: _tale_book.open_book(Backend.progress))
	add_child(_crown)
	_build_side_buttons()
	_build_play_row()
	_build_status()
	_build_version()
	_build_modals()
	apply_safe_area()
	refresh_profile()


# --- Kurulum ---

## Üstte ve altta hafif kararma: yazılar sahnenin üstünde okunur kalsın.
## Lobide seçili av bölümünü değiştirir. Oklar yalnızca açılmış bölümler
## arasında döner. Seçim, açılacak odaya Session üzerinden geçer.
func _change_chapter(step: int) -> void:
	Session.chapter = posmod(Session.chapter + step, _unlocked + 1)
	_show_chapter()


## İlerleme kaydı geldi: bölümler sırayla açılır, lobi kaldığın (en son açılan)
## bölümü seçer. Kaydı sunucu yazar; burada yalnızca gösterilir.
func _on_progress(progress: Dictionary) -> void:
	var unlocked := HuntChapters.last_unlocked(progress)
	if unlocked != _unlocked or not _progress_seen:
		Session.chapter = unlocked
	_progress_seen = true
	_unlocked = unlocked
	Session.chapter = mini(Session.chapter, _unlocked)
	_show_chapter()
	_show_level()
	_crown.set_count(StoryRules.feathers(progress))
	if stage != null:
		stage.set_costumes(progress)
	for hero in _hero_cards.size():
		(_hero_cards[hero]["picture"] as TextureRect).material = CostumeLook.portrait_material(
			CostumeRules.equipped_of(progress, HeroCatalog.id_of(hero)))


## Seçili kahramanın seviyesi, XP'si ve harcanmamış yetenek puanı. Kayıt
## yoksa (backend'e bağlanılmadı) seviye 1 ve boş çubuk görünür.
func _show_level() -> void:
	var hero_id := HeroCatalog.id_of(LocalProfile.hero)
	var progress := Backend.progress
	var xp := LootRules.hero_xp(progress, hero_id)
	var level := ProgressionRules.level_for_xp(xp)
	_level_label.text = str(level)
	_head_level.text = str(level)
	_head_name.text = HeroCatalog.name_of(LocalProfile.hero)
	_profile_role.text = "%s  ·  Seviye %d" % [HeroCatalog.name_of(LocalProfile.hero), level]
	var step := ProgressionRules.level_progress(xp)
	if step[1] > 0:
		_xp_bar.ratio = float(step[0]) / float(step[1])
		_xp_label.text = "%s / %s XP" % [Ui.number(step[0]), Ui.number(step[1])]
	else:
		_xp_bar.ratio = 1.0
		_xp_label.text = "En yüksek seviye"
	var free := maxi(0, ProgressionRules.skill_points(level)
			- SkillRules.spent(SkillRules.allocation(progress, hero_id)))
	_skill_badge.visible = free > 0
	_skill_badge_label.text = str(free)
	# Rozet: alınabilir Sezon Yolu basamakları + bitmiş görevler ve günün sandığı.
	var claimable := SeasonRules.claimable_count(SeasonRules.state_of(progress, LootRules.today_utc())) \
			+ QuestRules.claimable_count(progress, LootRules.today_utc())
	_season_badge.visible = claimable > 0
	_season_badge_label.text = str(claimable)
	_trophy_label.text = Ui.number(TrophyRules.trophies_of(progress))
	var leagues := TrophyRules.claimable_count(progress)
	_trophy_badge.visible = leagues > 0
	(_trophy_badge.get_child(0) as Label).text = str(leagues)


func _show_chapter() -> void:
	var index := HuntChapters.clamp_index(Session.chapter)
	for arrow in _chapter_arrows:
		arrow.visible = _unlocked > 0
	_chapter_portrait.set_texture(Ui.portrait(HuntChapters.text(index, "boss_portrait", "boss_bramble_king")))
	_chapter_label.text = "AV  ·  BÖLÜM %d/%d" % [index + 1, HuntChapters.count()]
	_chapter_name.text = HuntChapters.display_name(index)


func _build_shade() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Ui.NIGHT, 0.28))
	gradient.set_color(1, Color(Ui.NIGHT, 0.32))
	gradient.add_point(0.26, Color(Ui.NIGHT, 0.0))
	gradient.add_point(0.72, Color(Ui.NIGHT, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 128
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_profile() -> void:
	var button := Button.new()
	button.name = "ProfileButton"
	button.focus_mode = Control.FOCUS_NONE
	_profile_button = button
	var normal := Ui.padded(Ui.dark_box(56.0), 9, 9, 30, 9)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	PressFeel.attach(button)
	button.pressed.connect(func() -> void: _settings_modal.open())
	add_child(button)

	var row := Ui.hbox(18)
	row.position = Vector2(9.0, 9.0)
	button.add_child(row)
	_profile_portrait = UiPortrait.new(82.0, Ui.GOLD)
	row.add_child(_profile_portrait)
	var info := Ui.vbox(-2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_profile_name = Ui.text("", 31, Ui.CREAM, true, true)
	info.add_child(_profile_name)
	_profile_role = Ui.text("", 20, Ui.GOLD)
	info.add_child(_profile_role)
	# Seviye içindeki XP ilerlemesi.
	var xp_row := Ui.hbox(8)
	info.add_child(xp_row)
	_xp_bar = UiBar.new(14.0, Ui.CYAN)
	_xp_bar.name = "XpBar"
	_xp_bar.custom_minimum_size.x = 132.0
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.back_color = Color(Ui.INK, 0.9)
	_xp_bar.frame = 2.0
	xp_row.add_child(_xp_bar)
	_xp_label = Ui.text("", 16, Ui.MUTED)
	xp_row.add_child(_xp_label)
	# Seviye madalyonu: portrenin sağ alt köşesine taşan altın çip.
	_level_chip = Ui.panel(Ui.padded(Ui.box(Ui.GOLD, Ui.INK, 16.0, 4.0), 8, 0, 8, 1))
	_level_chip.name = "LevelChip"
	_level_chip.custom_minimum_size = Vector2(38, 34)
	_level_label = Ui.text("1", 22, Color.WHITE, true)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(_level_label, 6)
	_level_chip.add_child(_level_label)
	_profile_portrait.add_child(_level_chip)
	_level_chip.resized.connect(func() -> void:
		_level_chip.position = Vector2(82.0 - _level_chip.size.x * 0.6, 82.0 - _level_chip.size.y * 0.72))
	# Düğme, içindeki satır kadar yer kaplasın.
	row.resized.connect(func() -> void:
		button.custom_minimum_size = row.size + Vector2(39.0, 18.0)
		button.size = button.custom_minimum_size
	)


func _build_top_right() -> void:
	var row := Ui.hbox(15)
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.alignment = BoxContainer.ALIGNMENT_END
	add_child(row)
	_top_right_box = row

	_gold_pill = Ui.panel(Ui.padded(Ui.dark_box(30.0), 11, 9, 22, 9))
	_gold_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold_pill.visible = false
	row.add_child(_gold_pill)
	var gold_row := Ui.hbox(12)
	_gold_pill.add_child(gold_row)
	gold_row.add_child(Ui.icon_rect("coin", 38.0))
	_gold_label = Ui.text("", 26)
	gold_row.add_child(_gold_label)

	# Kupa: dokununca Kupa Yolu açılır.
	var trophy := Button.new()
	trophy.name = "Trophies"
	trophy.focus_mode = Control.FOCUS_NONE
	trophy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed"]:
		trophy.add_theme_stylebox_override(state, Ui.padded(Ui.dark_box(30.0), 11, 9, 22, 9))
	trophy.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	trophy.pressed.connect(func() -> void: _trophy_modal.open())
	PressFeel.attach(trophy, &"ui_tap")
	row.add_child(trophy)
	var trophy_row := Ui.hbox(10)
	trophy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.add_child(trophy_row)
	trophy_row.add_child(ItemIcons.small(ItemIcons.named("crown"), 38.0))
	_trophy_label = Ui.text("0", 26)
	trophy_row.add_child(_trophy_label)
	trophy_row.position = Vector2(11, 9)
	var fit := func() -> void:
		trophy.custom_minimum_size = trophy_row.get_combined_minimum_size() + Vector2(33, 18)
	trophy_row.minimum_size_changed.connect(fit)
	fit.call_deferred()
	_trophy_badge = _count_badge(trophy)
	_trophy_badge.name = "TrophyBadge"

	var settings := Ui.icon_button("settings")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: _settings_modal.open())
	row.add_child(settings)


## Menü: her biri kendi renginde şeker karolar (simge + ad). Küçükler solda
## tek sütun, büyükler (Sezon Yolu, Krallık) sol altta yan yana. Henüz
## olmayan bölümlerin köşesinde kilit rozeti durur.
func _build_menu() -> void:
	var grid := GridContainer.new()
	grid.name = "Menu"
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", TILE_GAP)
	grid.add_theme_constant_override("v_separation", TILE_GAP)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)
	_menu_box = grid
	_feature_row = Ui.hbox(14)
	_feature_row.name = "Features"
	_feature_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_feature_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_feature_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feature_row)
	var label_size := _menu_label_size()
	for entry in MENU:
		var soon: String = entry["soon"]
		var button := _menu_tile(entry, label_size)
		if entry.has("size"):
			_feature_row.add_child(button)
		else:
			grid.add_child(button)
		if entry["id"] == "gear":
			button.pressed.connect(func() -> void: _gear_modal.open_for(LocalProfile.hero))
			_skill_badge = _count_badge(button)
			_skill_badge_label = _skill_badge.get_child(0) as Label
		elif entry["id"] == "kingdom":
			button.pressed.connect(func() -> void: _kingdom_screen.open())
		elif entry["id"] == "tower":
			button.pressed.connect(func() -> void: _tower_modal.open())
		elif entry["id"] == "season":
			button.pressed.connect(func() -> void: _season_modal.open())
			_season_badge = _count_badge(button)
			_season_badge.name = "SeasonBadge"
			_season_badge_label = _season_badge.get_child(0) as Label
		elif soon == "":
			button.pressed.connect(func() -> void: _open_heroes())
		else:
			var label: String = entry["label"]
			button.pressed.connect(func() -> void: _open_soon(label, soon))


## Tüm karolarda aynı yazı boyu: en uzun ad (Kahramanlar) karonun içinde
## iki yanda boşluk kalacak şekilde sığana kadar küçülür.
func _menu_label_size() -> int:
	var font := Ui.font(true)
	var room := TILE_SIZE.x - TILE_TEXT_PAD * 2.0 - TILE_TEXT_OUTLINE
	var size := Ui.TEXT_MIN
	while size > 14:
		var widest := 0.0
		for entry in MENU:
			if entry.has("size"):
				continue
			widest = maxf(widest, font.get_string_size(
				entry["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if widest <= room:
			break
		size -= 1
	return size


func _menu_tile(entry: Dictionary, label_size: int) -> Button:
	var button := Ui.button("", ButtonSkin.Role.NEUTRAL)
	button.name = (entry["id"] as String).capitalize()
	var feature: bool = entry.has("size")
	var tile: Vector2 = entry["size"] if feature else TILE_SIZE
	button.custom_minimum_size = tile
	var tint := Color(str(entry["color"]))
	(button.get_node(^"Face") as ButtonFace).set_colors(
		tint.lightened(0.22), tint, tint.darkened(0.3))
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_bottom = -ButtonSkin.DROP
	button.add_child(column)
	var picture := Ui.icon_rect(entry["icon"], FEATURE_ICON if feature else TILE_ICON)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Ui.text(entry["label"], FEATURE_TEXT if feature else label_size, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(label, TILE_TEXT_OUTLINE)
	column.add_child(label)
	# Basılınca içerik gövdeyle birlikte iner.
	button.button_down.connect(func() -> void: column.position.y = ButtonSkin.SINK)
	button.button_up.connect(func() -> void: column.position.y = 0.0)
	if entry["soon"] != "":
		var badge := Ui.panel(Ui.box(Color("9aa0b5"), Ui.INK, 18.0, 4.0))
		badge.custom_minimum_size = Vector2(36, 36)
		badge.position = Vector2(tile.x - 26.0, -10.0)
		badge.size = badge.custom_minimum_size
		var lock := Ui.icon_rect("lock", 18.0)
		lock.set_anchors_preset(Control.PRESET_CENTER)
		lock.offset_left = -9.0
		lock.offset_right = 9.0
		lock.offset_top = -9.0
		lock.offset_bottom = 9.0
		badge.add_child(lock)
		button.add_child(badge)
	return button


## Karonun sağ üst köşesinde kırmızı sayı rozeti (ör. verilecek yetenek puanı).
## Sayı yokken gizlidir.
func _count_badge(button: Button) -> PanelContainer:
	var badge := Ui.panel(Ui.padded(Ui.box(Ui.RED, Ui.INK, 20.0, 4.0), 10, 0, 10, 2))
	badge.name = "SkillPointBadge"
	badge.custom_minimum_size = Vector2(40, 40)
	badge.visible = false
	var label := Ui.text("", 22, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(label, 5)
	badge.add_child(label)
	button.add_child(badge)
	badge.resized.connect(func() -> void:
		badge.position = Vector2(button.size.x - badge.size.x + 12.0, -12.0))
	return badge


## Kahramanın çevresi: başının üstünde seviye + ad etiketi, sol altında Kostüm
## düğmesi, iki yanında arkadaş davet yuvaları. Yerleri her karede sahnedeki
## kahramanı izler (bkz. `_process`).
func _build_hero_overlay() -> void:
	_head_tag = Ui.panel(Ui.padded(Ui.dark_box(26.0), 8, 6, 20, 6))
	_head_tag.name = "HeroTag"
	_head_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head_tag)
	var row := Ui.hbox(10)
	_head_tag.add_child(row)
	var medal := Ui.panel(Ui.padded(Ui.box(Ui.GOLD, Ui.INK, 20.0, 4.0), 10, 0, 10, 2))
	medal.custom_minimum_size = Vector2(44, 44)
	row.add_child(medal)
	_head_level = Ui.text("1", 24, Color.WHITE, true)
	_head_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(_head_level, 6)
	medal.add_child(_head_level)
	_head_name = Ui.text("", 26, Ui.CREAM, true)
	row.add_child(_head_name)

	_costume_button = Ui.button("Kostüm", ButtonSkin.Role.NEUTRAL, 18)
	_costume_button.name = "CostumeButton"
	_costume_button.custom_minimum_size = Vector2(118, 62)
	_costume_button.pressed.connect(func() -> void: _costume_modal.open_for(LocalProfile.hero))
	add_child(_costume_button)

	for slot in 2:
		var invite := Ui.button("+", ButtonSkin.Role.QUIET, 54)
		invite.name = "Invite%d" % slot
		invite.custom_minimum_size = Vector2(96, 96)
		invite.modulate = Color(1.0, 1.0, 1.0, 0.8)
		invite.pressed.connect(func() -> void: _join_modal.open())
		add_child(invite)
		_invites.append(invite)


## Sağ sütun: Düello ve Oda (arkadaşlarla), ganimet göstergelerinin altında.
func _build_side_buttons() -> void:
	_side_box = Ui.vbox(14)
	_side_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_side_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_side_box)
	var duel := _side_button("Düello", "sword", ButtonSkin.Role.POSITIVE)
	duel.name = "DuelButton"
	duel.pressed.connect(func() -> void: _duel_modal.open())
	_side_box.add_child(duel)
	var join := _side_button("Oda", "party", ButtonSkin.Role.NEUTRAL)
	join.name = "JoinButton"
	join.pressed.connect(func() -> void: _join_modal.open())
	_side_box.add_child(join)


## Kare düğme: üstte simge, altında kısa ad.
func _side_button(label: String, icon_name: String, role: ButtonSkin.Role) -> Button:
	var button := Ui.button(label, role, 18)
	button.icon = Ui.icon(icon_name)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 40)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.custom_minimum_size = SIDE_SIZE
	Ui.set_button_margins(button, Vector4(6, 12, 6, 8))
	return button


## Sağ alt: bölüm çubuğu (◀ boss portresi, bölüm adı ▶) ve AVA ÇIK.
func _build_play_row() -> void:
	_play_row = Ui.hbox(14)
	_play_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_play_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_play_row)

	var card := Ui.panel(Ui.padded(Ui.cream_card(26.0), 12, 8, 12, 8))
	card.name = "ChapterBar"
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	_play_row.add_child(card)
	var row := Ui.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	_chapter_portrait = UiPortrait.new(78.0, Ui.INK, 0.28, Color("c9f2a3"))
	for step: int in [-1, 1]:
		var arrow := Ui.button("◀" if step < 0 else "▶", ButtonSkin.Role.NEUTRAL, 20)
		arrow.name = "ChapterPrev" if step < 0 else "ChapterNext"
		arrow.custom_minimum_size = Vector2(52, 50)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arrow.pressed.connect(_change_chapter.bind(step))
		_chapter_arrows.append(arrow)
	var info := Ui.vbox(-2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.custom_minimum_size.x = 190.0
	row.add_child(_chapter_arrows[0])
	row.add_child(_chapter_portrait)
	row.add_child(info)
	row.add_child(_chapter_arrows[1])
	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	_chapter_label = Ui.text("", Ui.TEXT_MIN, Color("6a45c4"))
	_chapter_label.add_theme_font_override("font", spaced)
	info.add_child(_chapter_label)
	_chapter_name = Ui.text("", 28, Ui.INK, true)
	info.add_child(_chapter_name)
	Backend.progress_changed.connect(_on_progress)
	if not Backend.progress.is_empty():
		_on_progress(Backend.progress)
	_show_chapter()

	_play_button = ShinyButton.new("AVA ÇIK", "Co-op  ·  1-%d oyuncu" % Session.MAX_PLAYERS)
	_play_button.name = "PlayButton"
	_play_button.custom_minimum_size = PLAY_SIZE
	_play_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_play_button.pressed.connect(func() -> void: play_requested.emit())
	_play_row.add_child(_play_button)


## Üst ortada küçük sürüm yazısı (hata bildirirken hangi derleme olduğu görünsün).
func _build_version() -> void:
	_version = Ui.text(BuildInfo.label(), 16, Color(Ui.MUTED, 0.75))
	_version.name = "Version"
	_version.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_version.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_version)


func _build_status() -> void:
	_status_box = Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.92), Ui.GOLD, 24.0), 26, 10, 26, 10))
	_status_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_status_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_status_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status_box.visible = false
	add_child(_status_box)
	_status = Ui.text("", 22)
	_status_box.add_child(_status)


func _build_modals() -> void:
	# Kahraman seçimi.
	_heroes_modal = UiModal.new("Kahramanlar", 980.0)
	_heroes_modal.name = "HeroesModal"
	add_child(_heroes_modal)
	var cards := Ui.hbox(16)
	_heroes_modal.content.add_child(cards)
	for hero in HeroCatalog.count():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var column := Ui.vbox(4)
		card.add_child(column)
		var picture := TextureRect.new()
		picture.texture = Ui.portrait(HeroCatalog.id_of(hero) + "_full")
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(0, 92)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(picture)
		var name_label := Ui.text(HeroCatalog.name_of(hero), 28, Ui.CREAM, true, true)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name_label)
		var role := Ui.text("%s  ·  %s" % [HeroCatalog.given_name_of(hero), HeroCatalog.role_of(hero)],
			18, Ui.MUTED, false, true)
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(role)
		column.add_child(HeroIdentity.new(hero))
		# Seç ve Kostüm yan yana (kimlik bölümü yer kaplıyor).
		var actions := Ui.hbox(8)
		column.add_child(actions)
		var pick := Ui.button("Seç", ButtonSkin.Role.POSITIVE, 24, &"ui_toggle")
		pick.name = "Pick%d" % hero
		pick.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN - 8)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void: _select_hero(hero))
		actions.add_child(pick)
		var dress := Ui.button("Kostüm", ButtonSkin.Role.NEUTRAL, 22)
		dress.name = "Costume%d" % hero
		dress.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN - 8)
		dress.pressed.connect(func() -> void:
			_heroes_modal.close()
			_costume_modal.open_for(hero))
		actions.add_child(dress)
		_hero_cards.append({"card": card, "pick": pick, "picture": picture})
	var note := Ui.text(
		"Kostümler Sezon Yolu ve sandıklardan çıkar; yalnızca görünüştür, güç vermez.",
		Ui.TEXT_MIN, Ui.MUTED, false, true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heroes_modal.content.add_child(note)
	_tale_book = TaleBook.new()
	add_child(_tale_book)

	# Düello: 1v1 ya da 2v2.
	_duel_modal = UiModal.new("Dost Düellosu", 660.0)
	_duel_modal.name = "DuelModal"
	add_child(_duel_modal)
	var duel_note := Ui.text(
		"Hemen başlar, boş yerlere bot gelir. Arkadaşlarınla oynamak için \"Arkadaşlarla oyna\"dan oda kur. Kupa ve Sezon Yolu puanı kazandırır (bota karşı kupa yarıdır).",
		20, Ui.MUTED, false, true)
	duel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duel_modal.content.add_child(duel_note)
	var sizes := Ui.hbox(16)
	_duel_modal.content.add_child(sizes)
	for team_size in [1, 2]:
		var pick := Ui.button("%dv%d" % [team_size, team_size], ButtonSkin.Role.POSITIVE, 30)
		pick.name = "Duel%dv%d" % [team_size, team_size]
		pick.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 16)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void:
			_duel_modal.close()
			duel_requested.emit(team_size))
		sizes.add_child(pick)

	# Arkadaşlarla oyna: oda kur (oyun öncesi bekleme odası) ya da koda katıl.
	_join_modal = UiModal.new("Arkadaşlarla oyna", 820.0)
	_join_modal.name = "JoinModal"
	add_child(_join_modal)
	_join_modal.content.add_child(Ui.text("Oda kur", 26, Ui.CREAM, true, true))
	var create_note := Ui.text(
		"Oda açılır ama oyun hemen başlamaz: ekranda bir oda kodu görünür, arkadaşların o kodla katılır. Herkes gelince başlatırsın; gelen olmazsa botlarla başla.",
		20, Ui.MUTED, false, true)
	create_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_modal.content.add_child(create_note)
	var modes := Ui.hbox(14)
	_join_modal.content.add_child(modes)
	for entry: Array in [["RoomHunt", "Av", 0], ["RoomDuel1", "Düello 1v1", 1], ["RoomDuel2", "Düello 2v2", 2]]:
		var team_size: int = entry[2]
		var create := Ui.button(entry[1], ButtonSkin.Role.POSITIVE, 26)
		create.name = entry[0]
		create.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 8)
		create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		create.pressed.connect(func() -> void:
			_join_modal.close()
			room_requested.emit(team_size))
		modes.add_child(create)

	_join_modal.content.add_child(Ui.text("Koda katıl", 26, Ui.CREAM, true, true))
	var join_note := Ui.text(
		"Arkadaşının oda ekranındaki kodu yaz. Aynı Wi-Fi ağında (ya da birinin telefonunun kişisel erişim noktasında) olmalısınız.",
		20, Ui.MUTED, false, true)
	join_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_modal.content.add_child(join_note)
	var join_row := Ui.hbox(14)
	_join_modal.content.add_child(join_row)
	_join_address = Ui.line_edit("Oda kodu (ör. K7QM)")
	_join_address.name = "Address"
	_join_address.text = LocalProfile.join_address
	_join_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(_join_address)
	var connect_button := Ui.button("Katıl", ButtonSkin.Role.PRIMARY, 26)
	connect_button.name = "Connect"
	connect_button.custom_minimum_size = Vector2(200, Ui.TOUCH_MIN)
	connect_button.pressed.connect(_submit_join)
	# Ekran klavyesindeki "git" tuşu da bağlanır.
	_join_address.text_submitted.connect(func(_text: String) -> void: _submit_join())
	join_row.add_child(connect_button)

	# Ayarlar: solda oyuncunun kendi ayarları, sağda geliştirme araçları.
	_settings_modal = UiModal.new("Ayarlar", 980.0)
	_settings_modal.name = "SettingsModal"
	add_child(_settings_modal)
	var settings_columns := Ui.hbox(28)
	_settings_modal.content.add_child(settings_columns)
	var player_column := Ui.vbox(10)
	player_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_column.size_flags_stretch_ratio = 1.0
	settings_columns.add_child(player_column)
	var dev_column := Ui.vbox(10)
	dev_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_column.size_flags_stretch_ratio = 1.0
	settings_columns.add_child(dev_column)

	player_column.add_child(Ui.text("Oyuncu adın", 21, Ui.GOLD))
	_name_edit = Ui.line_edit("Adını yaz (en fazla %d harf)" % ProfileRules.NAME_MAX_LENGTH)
	_name_edit.name = "Name"
	_name_edit.max_length = ProfileRules.NAME_MAX_LENGTH
	_name_edit.text = LocalProfile.player_name
	_name_edit.text_changed.connect(func(_text: String) -> void: _save_name())
	player_column.add_child(_name_edit)
	for setting: StringName in [SettingToggle.SOUND, SettingToggle.MUSIC, SettingToggle.HAPTICS, SettingToggle.REDUCE_EFFECTS]:
		player_column.add_child(SettingToggle.create_row(setting))

	dev_column.add_child(Ui.text("Oyun", 21, Ui.GOLD))
	dev_column.add_child(SettingToggle.create_row(SettingToggle.COMPANION, "Yapay zekâ arkadaş"))
	dev_column.add_child(Ui.text("Geliştirici", 21, Ui.GOLD))
	dev_column.add_child(SettingToggle.create_row(SettingToggle.STATS, "Ağ ve FPS"))
	_backend_edit = Ui.line_edit("Backend adresi (ör. 192.168.1.20:7350)")
	_backend_edit.name = "Backend"
	_backend_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	_backend_edit.text = LocalProfile.backend_address if LocalProfile.backend_address != "" else LaunchOptions.backend
	dev_column.add_child(_backend_edit)
	var dev_buttons := Ui.hbox(10)
	var guest := Ui.button("Misafir girişi", ButtonSkin.Role.NEUTRAL, 22)
	guest.name = "Guest"
	guest.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	guest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guest.pressed.connect(func() -> void:
		_settings_modal.close()
		guest_requested.emit(_backend_edit.text)
	)
	dev_buttons.add_child(guest)
	dev_column.add_child(dev_buttons)
	var host := Ui.button("Sunucu aç", ButtonSkin.Role.NEUTRAL, 22)
	host.name = "HostOnly"
	host.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.pressed.connect(func() -> void:
		_settings_modal.close()
		host_only_requested.emit()
	)
	dev_buttons.add_child(host)

	_gear_modal = GearModal.new()
	add_child(_gear_modal)
	_season_modal = SeasonModal.new()
	add_child(_season_modal)
	_kingdom_screen = KingdomScreen.new()
	add_child(_kingdom_screen)
	_costume_modal = CostumeModal.new()
	add_child(_costume_modal)
	_trophy_modal = TrophyModal.new()
	add_child(_trophy_modal)
	_tower_modal = TowerModal.new()
	add_child(_tower_modal)
	_tower_modal.climb_requested.connect(func() -> void: tower_requested.emit(false))
	_tower_modal.team_requested.connect(func() -> void: tower_requested.emit(true))

	# Henüz olmayan bölümler.
	_soon_modal = UiModal.new("Yakında", 600.0)
	_soon_modal.name = "SoonModal"
	add_child(_soon_modal)
	_soon_text = Ui.text("", 22, Ui.CREAM, false, true)
	_soon_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_soon_modal.content.add_child(_soon_text)
	var soon_note := Ui.text("Bu bölüm henüz yapılmadı; sonraki fazlarda eklenecek.", Ui.TEXT_MIN, Ui.MUTED, false, true)
	soon_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_soon_modal.content.add_child(soon_note)

	# Sandık açılışı her pencerenin üstünde durur.
	_chest_opening = ChestOpening.new()
	add_child(_chest_opening)
	_season_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	# Görevlerdeki "Git": av ya da düello seçimi.
	_season_modal.go_requested.connect(func(target: String) -> void:
		if target == "duel":
			_duel_modal.open()
		elif target == "hunt":
			play_requested.emit())
	_trophy_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	_tower_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))


# --- Davranış ---

## Kenardaki öğeleri cihazın güvenli alanına göre yerleştirir (bkz. SafeArea).
func apply_safe_area() -> void:
	_profile_button.position = Vector2(SafeArea.left, SafeArea.top_margin(26.0))
	_top_right_box.offset_right = -SafeArea.right
	_top_right_box.offset_top = SafeArea.top_margin(30.0)
	_menu_box.position = Vector2(SafeArea.left, SafeArea.top_margin(150.0))
	_feature_row.offset_left = SafeArea.left
	_feature_row.offset_bottom = -SafeArea.bottom_margin(18.0)
	_side_box.offset_right = -SafeArea.right
	_side_box.offset_top = SafeArea.top_margin(128.0)
	_play_row.offset_right = -SafeArea.right
	_play_row.offset_bottom = -SafeArea.bottom_margin(18.0)
	# Durum mesajı bölüm çubuğunun üstünde çıkar.
	_status_box.offset_bottom = -SafeArea.bottom_margin(150.0)
	_version.offset_top = SafeArea.top_margin(4.0)
	_crown.place_top_center(SafeArea.top_margin(30.0))
	if stage != null:
		stage.set_selected(LocalProfile.hero, false)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or stage == null:
		return
	# Etiket, Kostüm düğmesi ve davet yuvaları sahnedeki kahramanı izler.
	var hero := LocalProfile.hero
	var head := stage.hero_head(hero)
	_head_tag.position = head + Vector2(-_head_tag.size.x * 0.5, -_head_tag.size.y - 6.0)
	_costume_button.position = stage.hero_anchor(hero) + Vector2(-250.0, -80.0)
	for slot in _invites.size():
		var invite := _invites[slot]
		invite.position = stage.invite_anchor(slot) + Vector2(-invite.size.x * 0.5, -170.0)


## Hesaptaki altın; bilinmiyorsa (-1) gösterge gizlenir.
func set_gold(gold: int) -> void:
	_gold_pill.visible = gold >= 0
	_gold_label.text = Ui.number(gold)


## Ekranın altında kısa bir durum ya da hata mesajı gösterir (boş: gizle).
func set_status(message: String) -> void:
	_status.text = message
	_status_box.visible = message != ""


func set_busy(busy: bool) -> void:
	_play_button.disabled = busy


## Profil kartını ve kahraman etiketini kayıtlı tercihlere göre yeniler.
func refresh_profile() -> void:
	var hero := LocalProfile.hero
	_profile_portrait.set_texture(Ui.portrait(HeroCatalog.id_of(hero)))
	_profile_name.text = LocalProfile.player_name if LocalProfile.player_name != "" else "Oyuncu"
	_show_level()
	for i in _hero_cards.size():
		var chosen := i == hero
		(_hero_cards[i]["card"] as PanelContainer).add_theme_stylebox_override("panel", Ui.padded(
			Ui.box(Color(Ui.NAVY, 0.55), Ui.GOLD if chosen else Color(Ui.CREAM, 0.2), 24.0), 14, 12, 14, 14))
		WindowSkin.adapt(_hero_cards[i]["card"])
		var pick := _hero_cards[i]["pick"] as Button
		pick.text = "Seçili" if chosen else "Seç"
		pick.disabled = chosen
	if stage != null:
		stage.set_selected(hero)


func _select_hero(hero: int) -> void:
	if hero == LocalProfile.hero:
		return
	LocalProfile.hero = ProfileRules.clean_hero(hero)
	LocalProfile.save()
	refresh_profile()
	hero_selected.emit(LocalProfile.hero)


func _save_name() -> void:
	LocalProfile.player_name = ProfileRules.clean_name(_name_edit.text)
	LocalProfile.save()
	refresh_profile()
	profile_changed.emit()


func _submit_join() -> void:
	_join_modal.close()
	join_requested.emit(_join_address.text)


func _open_heroes() -> void:
	_heroes_modal.open()


func _open_soon(title: String, description: String) -> void:
	_soon_modal.set_title(title)
	_soon_text.text = description
	_soon_modal.open()

