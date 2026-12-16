class_name LobbyScreen
extends Control
## Ana lobi: ortada büyük tek kahraman (başının üstünde seviye ve adı, iki
## yanında arkadaş davet yuvaları), solda menü (Kahramanlar, Ekipman, Dükkân),
## sol altta büyük Sezon Yolu ve Krallık karoları, sağ üstte küçük Giriş Ödülü
## ve Defter karoları, sağ altta Modlar düğmesi, bölüm kartı ve "Ava çık".
## Oyun modları (Günün Avı, Kule, Kapışma, Düello) lobide tek tek durmaz;
## Modlar düğmesinin açtığı ModePage'dedir (Kaan, 2026-12-15: "çok fazla buton").
## Oda, kahramanın yanındaki davet yuvalarından kurulur.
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
## Kuzgun Kapışı: 10 kişilik tekli kapışma.
signal showdown_requested()
signal join_requested(address: String)
## Bekleme odası kur: 0 av, 1-2 düello (takım başına oyuncu).
signal room_requested(team_size: int)
## Karga Kulesi: tek başına (`team` false) ya da kule odası kurarak.
signal tower_requested(team: bool)
## Günün Avı: tek başına (`team` false) ya da oda kurarak (hak düşülmüştür).
signal daily_requested(team: bool)
signal guest_requested(backend_address: String)
signal host_only_requested()
signal hero_selected(hero: int)
signal profile_changed()

## Menü karoları. "icon", karonun 3B simgesidir (bkz. ButtonSkin.art). "size" verilenler sol alttaki büyük karolardır; diğerleri
## soldaki ince sütunda durur. Hepsi aynı mavi (bkz. `_build_menu`).
const MENU: Array[Dictionary] = [
	{"id": "heroes", "label": "Kahramanlar", "icon": "heroes", "soon": ""},
	{"id": "gear", "label": "Ekipman", "icon": "gear", "soon": ""},
	{"id": "shop", "label": "Dükkân", "icon": "shop", "soon": ""},
	{"id": "season", "label": "Sezon Yolu", "icon": "season", "soon": "",
		"size": Vector2(240, 100)},
	{"id": "kingdom", "label": "Krallık", "icon": "kingdom", "soon": "",
		"size": Vector2(150, 100)},
]
## Büyük karoların simge boyu.
const FEATURE_ICON := 46.0
## Menü karosunun boyu (alt kalınlık dahil), karolar arası boşluk, simge ve
## yazı boyu. Karolar solda ince tek sütun olur ki ortadaki kahraman açıkta kalsın.
const TILE_SIZE := Vector2(206, 66)
const TILE_GAP := 12
const BADGE_SHINE: Shader = preload("res://ui/lobby/badge_shine.gdshader")
## Bildirim rozetinin düğmenin sağ ve üst kenarından dışarı taşma payı.
const BADGE_OUT := 10.0
const TILE_ICON := 50.0
const TILE_TEXT := 20
## Sağ alttaki ana düğme ve sağ sütundaki düğmeler.
const PLAY_SIZE := Vector2(300, 104)
## Sağ üstteki küçük karolar (Giriş Ödülü, Defter) ve simgeleri; Modlar düğmesinin eni.
const SMALL_TILE := Vector2(86, 82)
const SMALL_ICON := 54.0
const MODES_WIDTH := 118.0
## Bölüm kartındaki yazı sütununun eni. Dar ekranda (16:9) alt sıradaki her
## şey biraz daralır ki sol alttaki karolarla sağ alttaki sıra çakışmasın
## (bkz. `_fit_bottom`); bunlar o daraltılmış ölçülerdir.
const CHAPTER_INFO := 170.0
const COMPACT_INFO := 150.0
const COMPACT_MODES := 104.0
const COMPACT_PLAY := 262.0
const COMPACT_SEASON := 216.0
const COMPACT_KINGDOM := 112.0
## Sol alt ve sağ alt sıralar arasında kalması gereken en az boşluk.
const BOTTOM_GAP := 20.0
## Davet elipsinin, sahnedeki davet noktasından yukarı kayması (kahramanın
## ayak hizasına gelsin).
const INVITE_LIFT := 70.0
## Döndürme alanının genişliği, kahramanın ekrandaki boyuna oranla.
const SPIN_AREA_WIDTH := 0.6

## Günün giriş ödülü alınmadıysa takvim lobiye girince bir kez kendiliğinden
## açılır. Araçlar (tools/capture.gd) ekran görüntüsü bozulmasın diye kapatır.
static var auto_calendar: bool = true

const STAR_GOLD: Texture2D = preload("res://assets/ui/rewards/star_gold.png")
const STAR_EMPTY: Texture2D = preload("res://assets/ui/rewards/star_empty.png")
var stage: LobbyStage

var _profile_portrait: UiPortrait
var _profile_name: Label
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
var _invites: Array[InviteSpot] = []
var _status: Label
var _status_box: PanelContainer
var _play_button: ShinyButton

## Tam sayfa kahraman seçme ekranı (kahramana ya da "Kahramanlar"a dokununca).
var _hero_screen: HeroSelectScreen
var _join_modal: UiModal
var _duel_modal: UiModal
var _version: Label
var _join_address: LineEdit
var _settings_modal: UiModal
var _account_name: Label
var _account_status: Label
var _link_button: Button
var _sign_out_button: Button
var _nickname_modal: NicknameModal
var _login_modal: LoginModal
var _delete_modal: UiModal
var _backend_edit: LineEdit
var _soon_modal: UiModal
var _gear_page: GearPage
var _season_page: SeasonPage
var _costume_modal: CostumeModal
var _trophy_modal: TrophyModal
var _tower_page: TowerPage
var _daily_page: DailyPage
var _shop_page: ShopPage
var _shop_badge: PanelContainer
## Modlar sayfası ve lobideki Modlar düğmesinin rozeti (Günün Avı + Kule).
var _mode_page: ModePage
var _modes_badge: PanelContainer
var _calendar_modal: LoginCalendarModal
var _calendar_badge: PanelContainer
var _bestiary_modal: BestiaryModal
var _bestiary_badge: PanelContainer
## Takvim bu oturumda kendiliğinden açıldı mı (ya da açılmasına gerek kalmadı mı).
var _calendar_checked: bool = false
var _kingdom_screen: KingdomScreen
var _trophy_label: Label
var _trophy_badge: PanelContainer
var _chest_opening: ChestOpening
## Sezon Yolu karosundaki alınmamış ödül rozeti.
var _season_badge: PanelContainer
var _season_badge_label: Label
var _season_hint: SeasonHint
var _soon_text: Label
## Kahramanı parmakla döndürme alanı (görünmez) ve son sürükleme hızı (piksel/sn).
var _spin_area: Control
var _spin_velocity: float = 0.0
## Kahramana dokunma mı, döndürme mi: basılıyken parmağın kat ettiği yol
## (tuval pikseli) ve basıldığı an. Kısa ve yerinde dokunuş kahraman seçme
## ekranını açar.
const TAP_TRAVEL: float = 14.0
const TAP_MSEC: int = 350
var _spin_travel: float = 0.0
var _spin_pressed_at: int = 0

# Kenarlara göre konumlanan kaplar; güvenli alan değişince yeniden yerleşir.
var _profile_button: Button
var _top_right_box: HBoxContainer
var _menu_box: GridContainer
var _feature_row: HBoxContainer
var _side_box: VBoxContainer
var _play_row: HBoxContainer
var _chapter_info: VBoxContainer
var _modes_button: Button
var _chapter_portrait: UiPortrait
var _chapter_label: Label
var _chapter_name: Label
var _chapter_arrows: Array[Button] = []
var _chapter_state: Label
var _chapter_state_icon: TextureRect
## Bölüm kartında kademe yıldızları ve zorluk çipi (bkz. DifficultyModal).
var _chapter_stars: Array[TextureRect] = []
var _tier_chip: Button
var _difficulty_modal: DifficultyModal
## Sezon Yolu karosundaki ilerleme çubuğu ve "Kademe N · X gün" satırı.
var _season_bar: UiBar
## Oynanabilecek en son bölüm (ilerleme kaydından; yeni oyuncuda 0).
var _unlocked: int = 0
var _progress_seen: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_shade()
	# Düğmelerin altında kalsın diye ilk eklenir: düğmeler her zaman önceliklidir.
	_build_spin_area()
	_build_profile()
	_build_top_right()
	_build_menu()
	_build_hero_overlay()
	_build_side_buttons()
	_build_play_row()
	_build_status()
	_build_version()
	_build_modals()
	apply_safe_area()
	resized.connect(_fit_bottom)
	refresh_profile()


# --- Kurulum ---

## Üstte ve altta hafif kararma: yazılar sahnenin üstünde okunur kalsın.
## Lobide seçili av bölümünü değiştirir. Oklar yalnızca açılmış bölümler
## arasında döner. Seçim, açılacak odaya Session üzerinden geçer.
func _change_chapter(step: int) -> void:
	Session.chapter = posmod(Session.chapter + step, _unlocked + 1)
	_clamp_tier()
	_show_chapter()


## Seçili kademe bu bölümde açık değilse açık olan en yükseğe iner. Yalnızca
## oyuncu bölüm değiştirince ya da kayıt gelince (sunucu `--tier`ı ezilmesin).
func _clamp_tier() -> void:
	var index := HuntChapters.clamp_index(Session.chapter)
	Session.tier = mini(DifficultyRules.clamp_tier(Session.tier),
			DifficultyRules.highest_unlocked(Backend.progress, index))


## İlerleme kaydı geldi: bölümler sırayla açılır, lobi kaldığın (en son açılan)
## bölümü seçer. Kaydı sunucu yazar; burada yalnızca gösterilir.
func _on_progress(progress: Dictionary) -> void:
	var unlocked := HuntChapters.last_unlocked(progress)
	if unlocked != _unlocked or not _progress_seen:
		Session.chapter = unlocked
	_progress_seen = true
	_unlocked = unlocked
	Session.chapter = mini(Session.chapter, _unlocked)
	_clamp_tier()
	_show_chapter()
	_show_level()
	if stage != null:
		stage.set_costumes(progress)
	_hero_screen.show_costumes(progress)
	_hero_screen.show_progress(progress)
	# Seçili kahraman kilitliyse (ör. kayıt değişti) Şövalye'ye dönülür.
	var usable := HeroUnlockRules.usable(progress, LocalProfile.hero)
	if usable != LocalProfile.hero:
		_select_hero(usable)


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
	var step := ProgressionRules.level_progress(xp)
	if step[1] > 0:
		_xp_bar.ratio = float(step[0]) / float(step[1])
		_xp_label.text = "%s/%s" % [Ui.number(step[0]), Ui.number(step[1])]
	else:
		_xp_bar.ratio = 1.0
		_xp_label.text = "En yüksek"
	var free := maxi(0, ProgressionRules.skill_points(level)
			- SkillRules.spent(SkillRules.allocation(progress, hero_id)))
	_skill_badge.visible = free > 0
	_skill_badge_label.text = str(free)
	# Rozet: alınabilir Sezon Yolu basamakları + bitmiş görevler ve günün sandığı.
	var today := LootRules.today_utc()
	var season := SeasonRules.state_of(progress, today)
	var step_points := SeasonRules.tier_progress(int(season.get("points", 0)))
	_season_bar.ratio = float(step_points[0]) / float(maxi(1, step_points[1]))
	var claimable := SeasonRules.claimable_count(season) \
			+ QuestRules.claimable_count(progress, LootRules.today_utc())
	_season_badge.visible = claimable > 0
	_season_badge_label.text = str(claimable)
	_season_hint.refresh(progress)
	# Modlar: Kule'de alınmayı bekleyen kat sandıkları; Günün Avı'nda açılacak
	# sandık varsa onların sayısı, yoksa kalan hak. Lobideki Modlar düğmesi
	# ikisinin toplamını gösterir.
	var tower := TowerRules.state_of(progress, today)
	var chests := TowerRules.claimable(tower).size()
	var daily := DailyRules.state_of(progress, today)
	var tries := DailyRules.tries_left(daily)
	var count := DailyRules.claimable(daily).size()
	if count == 0:
		count = tries
	_mode_page.set_badge("tower", chests)
	_mode_page.set_badge("daily", count)
	_mode_page.set_subtitle("daily", "Bugünün bossu\n%d hak kaldı" % tries)
	var best := int(tower.get("best", 0))
	_mode_page.set_subtitle("tower",
		"Kat kat tırman\nRekor: kat %d" % best if best > 0 else "Kat kat tırman\nHer hafta yeni")
	_modes_badge.visible = chests + count > 0
	(_modes_badge.get_child(0) as Label).text = str(chests + count)
	if _shop_badge != null:
		# Dükkân: alınmamış Günün Hediyesi.
		var gift := ShopRules.claimable_count(progress, today)
		_shop_badge.visible = gift > 0
		(_shop_badge.get_child(0) as Label).text = str(gift)
	var login := LoginCalendarRules.claimable_count(progress, today)
	_calendar_badge.visible = login > 0
	(_calendar_badge.get_child(0) as Label).text = "!"
	var bestiary := BestiaryRules.claimable_count(progress)
	_bestiary_badge.visible = bestiary > 0
	(_bestiary_badge.get_child(0) as Label).text = str(bestiary)
	_trophy_label.text = Ui.number(TrophyRules.trophies_of(progress))
	var leagues := TrophyRules.claimable_count(progress)
	_trophy_badge.visible = leagues > 0
	(_trophy_badge.get_child(0) as Label).text = str(leagues)


func _show_chapter() -> void:
	var index := HuntChapters.clamp_index(Session.chapter)
	for arrow in _chapter_arrows:
		arrow.disabled = _unlocked == 0
	_chapter_portrait.set_texture(Ui.portrait(HuntChapters.text(index, "boss_portrait", "boss_bramble_king")))
	_chapter_label.text = "BÖLÜM %d / %d" % [index + 1, HuntChapters.count()]
	_chapter_name.text = HuntChapters.display_name(index)
	_mode_page.set_subtitle("hunt", "Bölüm %d / %d\n1-%d oyuncu" % [index + 1, HuntChapters.count(), Session.MAX_PLAYERS])
	var progress := Backend.progress
	var stars := DifficultyRules.stars(progress, index)
	for i in _chapter_stars.size():
		_chapter_stars[i].texture = STAR_GOLD if i < stars else STAR_EMPTY
		_chapter_stars[i].visible = stars > 0
	_chapter_state.visible = stars == 0
	_chapter_state.text = "Boss bekliyor"
	_chapter_state.add_theme_color_override("font_color", Color("6e6590"))
	_tier_chip.text = DifficultyRules.display_name(Session.tier) + "  ▾"
	var chip := Ui.box(DifficultyRules.color(Session.tier).darkened(0.15), Ui.INK, 15.0, 3.0)
	chip.content_margin_left = 12
	chip.content_margin_right = 12
	chip.content_margin_top = 0
	chip.content_margin_bottom = 2
	for state_name in ["normal", "hover", "pressed", "focus"]:
		_tier_chip.add_theme_stylebox_override(state_name, chip)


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
	var normal := Ui.padded(Ui.dark_box(48.0), 8, 8, 26, 8)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	PressFeel.attach(button)
	button.pressed.connect(func() -> void: _settings_modal.open())
	add_child(button)

	var row := Ui.hbox(14)
	row.position = Vector2(8.0, 8.0)
	button.add_child(row)
	_profile_portrait = UiPortrait.new(74.0, Ui.GOLD)
	row.add_child(_profile_portrait)
	var info := Ui.vbox(2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_profile_name = Ui.text("", 27, Color.WHITE, true)
	info.add_child(_profile_name)
	# Seviye rozeti, XP çubuğu ve sayısı tek satırda.
	var xp_row := Ui.hbox(8)
	info.add_child(xp_row)
	_level_chip = _level_medal(28.0, 17)
	_level_chip.name = "LevelChip"
	_level_label = _level_chip.get_child(0) as Label
	xp_row.add_child(_level_chip)
	_xp_bar = UiBar.new(14.0, Ui.GOLD)
	_xp_bar.name = "XpBar"
	_xp_bar.custom_minimum_size.x = 150.0
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.back_color = Color(0.0, 0.0, 0.0, 0.35)
	_xp_bar.frame = 2.0
	xp_row.add_child(_xp_bar)
	_xp_label = Ui.text("", 17, Color(Color.WHITE, 0.75), false, true)
	xp_row.add_child(_xp_label)
	# Düğme, içindeki satır kadar yer kaplasın.
	row.resized.connect(func() -> void:
		button.custom_minimum_size = row.size + Vector2(34.0, 16.0)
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

	var settings := Ui.icon_button("settings", ButtonSkin.Role.NEUTRAL, 64.0, 30.0)
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: _settings_modal.open())
	row.add_child(settings)


## Menü: hepsi aynı mavi şeker karolar (solda simge, yanında ad). Renk artık
## bölümü değil, düğmenin ne yaptığını söyler: ana eylem altın, olağanlar mavi,
## henüz olmayan bölüm gri ve köşesinde kilit. Küçükler solda tek sütun,
## büyükler (Sezon Yolu, Krallık) sol altta yan yana.
func _build_menu() -> void:
	var grid := GridContainer.new()
	grid.name = "Menu"
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", TILE_GAP)
	grid.add_theme_constant_override("v_separation", TILE_GAP)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)
	_menu_box = grid
	_feature_row = Ui.hbox(16)
	_feature_row.name = "Features"
	_feature_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feature_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_feature_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_feature_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feature_row)
	for entry in MENU:
		var soon: String = entry["soon"]
		var button: Button
		if entry["id"] == "season":
			button = _season_tile(entry)
		elif entry.has("size"):
			button = _feature_tile(entry)
		else:
			button = _menu_tile(entry)
		if entry.has("size"):
			button.size_flags_vertical = Control.SIZE_SHRINK_END
			_feature_row.add_child(button)
		else:
			grid.add_child(button)
		if entry["id"] == "gear":
			button.pressed.connect(func() -> void: _gear_page.open_for(LocalProfile.hero))
			_skill_badge = _count_badge(button)
			_skill_badge_label = _skill_badge.get_child(0) as Label
		elif entry["id"] == "kingdom":
			button.pressed.connect(func() -> void: _kingdom_screen.open())
		elif entry["id"] == "shop":
			button.pressed.connect(func() -> void: _shop_page.open())
			_shop_badge = _count_badge(button)
			_shop_badge.name = "ShopBadge"
		elif entry["id"] == "season":
			button.pressed.connect(func() -> void: _season_page.open_tab())
			_season_badge = _count_badge(button)
			_season_badge.name = "SeasonBadge"
			_season_badge_label = _season_badge.get_child(0) as Label
			# Pencerelerin altında kalsın diye pencerelerden önce eklenir.
			_season_hint = SeasonHint.new(button)
			add_child(_season_hint)
		elif soon == "":
			button.pressed.connect(func() -> void: _open_heroes())
		else:
			var label: String = entry["label"]
			button.pressed.connect(func() -> void: _open_soon(label, soon))


## Sol sütundaki ince karo: solda dolu simge, yanında ad.
func _menu_tile(entry: Dictionary) -> Button:
	var locked: bool = entry["soon"] != ""
	var button := _wide_button(entry["label"], entry["icon"],
		ButtonSkin.Role.QUIET if locked else ButtonSkin.Role.NEUTRAL)
	button.name = (entry["id"] as String).capitalize()
	button.custom_minimum_size = TILE_SIZE
	if locked:
		_lock_badge(button)
	return button


## Karonun sağ üst köşesinde kırmızı sayı rozeti (ör. verilecek yetenek puanı).
## Sayı yokken gizlidir.
func _count_badge(button: Control) -> PanelContainer:
	var style := Ui.padded(Ui.box(Color("ff4d4d"), Color.TRANSPARENT, 17.0, 0.0), 8, 0, 8, 1)
	# Kontür yok; yalnızca altında yumuşak bir gölge, rengi turuncu karodan ayırır.
	style.shadow_color = Color(Ui.INK, 0.35)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	var badge := Ui.panel(style)
	badge.name = "SkillPointBadge"
	# Rozet görünür kaldıkça (ödül alınana kadar) içinden parıltı geçer.
	var shine := ShaderMaterial.new()
	shine.shader = BADGE_SHINE
	badge.material = shine
	badge.resized.connect(func() -> void: shine.set_shader_parameter("box_size", badge.size))
	badge.custom_minimum_size = Vector2(34, 34)
	badge.visible = false
	var label := Ui.text("", 19, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(label)
	_pin_corner(button, badge)
	return badge


## Kahramanın üstünde görünmez bir dokunma alanı: basılı tutup yana sürükleyince
## kahraman 360° döner, bırakınca biraz süzülüp durur. Yeri her karede
## kahramanı izler (bkz. `_process`).
func _build_spin_area() -> void:
	_spin_area = Control.new()
	_spin_area.name = "HeroSpinArea"
	_spin_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_spin_area.gui_input.connect(_on_spin_input)
	add_child(_spin_area)


func _on_spin_input(event: InputEvent) -> void:
	if stage == null:
		return
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_spin_travel = 0.0
			_spin_pressed_at = Time.get_ticks_msec()
		else:
			stage.spin_release(_spin_velocity)
			# Parmak neredeyse hiç kaymadan kalktı: döndürme değil dokunma.
			if _spin_travel <= TAP_TRAVEL and Time.get_ticks_msec() - _spin_pressed_at <= TAP_MSEC:
				_open_heroes(_spin_area.position + button.position)
		_spin_velocity = 0.0
		_spin_area.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_spin_travel += motion.relative.length()
		stage.spin_drag(motion.relative.x)
		_spin_velocity = motion.velocity.x
		_spin_area.accept_event()


## Kahramanın çevresi: başının üstünde seviye + ad etiketi ve hemen yanında
## yuvarlak kostüm düğmesi; iki yanında zemine çizilmiş arkadaş davet yerleri.
## Yerleri her karede sahnedeki kahramanı izler (bkz. `_process`).
func _build_hero_overlay() -> void:
	_head_tag = Ui.panel(Ui.padded(Ui.dark_box(25.0, 0.9), 6, 4, 18, 4))
	_head_tag.name = "HeroTag"
	_head_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head_tag)
	var row := Ui.hbox(10)
	_head_tag.add_child(row)
	var medal := _level_medal(34.0, 20)
	row.add_child(medal)
	_head_level = medal.get_child(0) as Label
	_head_name = Ui.text("", 25, Color.WHITE, true)
	row.add_child(_head_name)

	_costume_button = Ui.icon_button("shirt", ButtonSkin.Role.NEUTRAL, 60.0, 28.0)
	_costume_button.name = "CostumeButton"
	_costume_button.pressed.connect(func() -> void: _costume_modal.open_for(LocalProfile.hero))
	add_child(_costume_button)

	for slot in 2:
		var invite := InviteSpot.new()
		invite.name = "Invite%d" % slot
		invite.pressed.connect(func() -> void: _join_modal.open())
		add_child(invite)
		_invites.append(invite)


## Sağ üst: ganimet göstergelerinin altında iki küçük karo, Giriş Ödülü ve
## Canavar Defteri (oyun modları Modlar sayfasında, oda davet yuvalarında).
func _build_side_buttons() -> void:
	_side_box = Ui.vbox(TILE_GAP)
	_side_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_side_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_side_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_side_box)
	var row := Ui.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_END
	_side_box.add_child(row)
	var calendar := _small_tile("Ödül", "calendar")
	calendar.name = "CalendarButton"
	calendar.pressed.connect(func() -> void: _calendar_modal.open())
	row.add_child(calendar.get_parent())
	_calendar_badge = _count_badge(calendar)
	_calendar_badge.name = "CalendarBadge"
	var bestiary := _small_tile("Defter", "bestiary")
	bestiary.name = "BestiaryButton"
	bestiary.pressed.connect(func() -> void: _bestiary_modal.open())
	row.add_child(bestiary.get_parent())
	_bestiary_badge = _count_badge(bestiary)
	_bestiary_badge.name = "BestiaryBadge"


## Küçük kare karo: ortada simge, altında (düğmenin dışında) kısa ad. Düğmeyi
## döndürür; ad ile birlikte duran kap `get_parent()` ile alınır.
func _small_tile(label: String, art_name: String) -> Button:
	var column := Ui.vbox(-4)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	var button := Ui.button("", ButtonSkin.Role.NEUTRAL)
	button.custom_minimum_size = SMALL_TILE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var picture := UiArt.picture(ButtonSkin.art(art_name), Vector2(SMALL_ICON, SMALL_ICON))
	picture.name = "Art"
	button.add_child(picture)
	var place := func() -> void:
		var down := button.get_draw_mode() == BaseButton.DRAW_PRESSED \
			or button.get_draw_mode() == BaseButton.DRAW_HOVER_PRESSED
		picture.position = Vector2((button.size.x - SMALL_ICON) * 0.5,
			(button.size.y - ButtonSkin.DROP - SMALL_ICON) * 0.5 + (ButtonSkin.SINK if down else 0.0))
	button.resized.connect(place)
	button.button_down.connect(place)
	button.button_up.connect(place)
	place.call()
	column.add_child(button)
	var text := Ui.text(label, 17, Color.WHITE, true, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(text, ButtonSkin.TEXT_OUTLINE + 3, Ui.INK)
	column.add_child(text)
	return button


## Modlar düğmesi (bölüm kartının solunda): oyun modlarını ModePage'de açar.
## Rozeti Günün Avı ve Kule'de bekleyenlerin toplamıdır (bkz. `_on_progress`).
func _modes_tile() -> Button:
	var button := Ui.button("", ButtonSkin.Role.NEUTRAL)
	button.name = "ModesButton"
	button.custom_minimum_size = Vector2(MODES_WIDTH, PLAY_SIZE.y)
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	var column := _tile_column(button)
	var picture := UiArt.picture(ButtonSkin.art("emote_sword"), Vector2(TILE_ICON, TILE_ICON))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Ui.text("Modlar", TILE_TEXT, Color.WHITE, true, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(label, ButtonSkin.TEXT_OUTLINE + 3, ButtonSkin.text_outline_color(ButtonSkin.Role.NEUTRAL))
	column.add_child(label)
	button.pressed.connect(func() -> void: _mode_page.open())
	_modes_badge = _count_badge(button)
	_modes_badge.name = "ModesBadge"
	return button


## Modlar sayfasında seçilen modu açar.
func _on_mode_picked(id: String) -> void:
	match id:
		"daily":
			_daily_page.open()
		"tower":
			_tower_page.open()
		"showdown":
			showdown_requested.emit()
		"duel":
			_duel_modal.open()


## Sağ alt: bölüm kartı (‹ boss portresi, bölüm adı ve durumu ›) ve AVA ÇIK.
func _build_play_row() -> void:
	_play_row = Ui.hbox(16)
	_play_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_play_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_play_row)
	# Sayfa burada kurulur (ağaca `_build_modals` ekler): ilerleme rozetleri
	# aşağıda `_on_progress` ile hemen yazılır.
	_mode_page = ModePage.new()
	_mode_page.mode_picked.connect(_on_mode_picked)
	_modes_button = _modes_tile()
	_play_row.add_child(_modes_button)

	var card_style := Ui.cream_card(26.0)
	card_style.border_width_left = 4
	card_style.border_width_top = 4
	card_style.border_width_right = 4
	card_style.border_width_bottom = 4
	card_style.shadow_offset = Vector2(0.0, 5.0)
	var card := Ui.panel(Ui.padded(card_style, 2, 6, 2, 6))
	card.name = "ChapterBar"
	card.custom_minimum_size.y = PLAY_SIZE.y - 5.0
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	_play_row.add_child(card)
	var row := Ui.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	_chapter_portrait = UiPortrait.new(72.0, Ui.INK, 0.26, Color("8fd070"))
	for step: int in [-1, 1]:
		var arrow := Button.new()
		arrow.name = "ChapterPrev" if step < 0 else "ChapterNext"
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.flat = true
		arrow.icon = Ui.icon("chevron_left" if step < 0 else "chevron")
		arrow.expand_icon = true
		arrow.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arrow.add_theme_constant_override("icon_max_width", 26)
		arrow.custom_minimum_size = Vector2(44, 82)
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color",
				"icon_hover_pressed_color", "icon_focus_color"]:
			arrow.add_theme_color_override(state, Ui.INK)
		arrow.add_theme_color_override("icon_disabled_color", Color(Ui.INK, 0.25))
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			arrow.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		arrow.pressed.connect(_change_chapter.bind(step))
		PressFeel.attach(arrow, &"ui_tap")
		_chapter_arrows.append(arrow)
	var info := Ui.vbox(0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.custom_minimum_size.x = CHAPTER_INFO
	_chapter_info = info
	row.add_child(_chapter_arrows[0])
	row.add_child(_chapter_portrait)
	row.add_child(info)
	row.add_child(_chapter_arrows[1])
	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	_chapter_label = Ui.text("", 16, Color("1f6fd6"))
	_chapter_label.add_theme_font_override("font", spaced)
	info.add_child(_chapter_label)
	_chapter_name = Ui.text("", 27, Ui.INK, true)
	info.add_child(_chapter_name)
	# Bölümün durumu: kademe yıldızları (Normal, Zor, Kâbus) ve zorluk çipi;
	# hiç bitmediyse "Boss bekliyor".
	var state_row := Ui.hbox(5)
	info.add_child(state_row)
	for i in DifficultyRules.count():
		var star := TextureRect.new()
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(22, 22)
		star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		state_row.add_child(star)
		_chapter_stars.append(star)
	_chapter_state_icon = Ui.icon_rect("check", 18.0, Color("2e9e4f"))
	_chapter_state_icon.visible = false
	state_row.add_child(_chapter_state_icon)
	_chapter_state = Ui.text("", 17, Color("2e9e4f"), false, true)
	_chapter_state.name = "ChapterState"
	state_row.add_child(_chapter_state)
	_tier_chip = Button.new()
	_tier_chip.name = "TierChip"
	_tier_chip.focus_mode = Control.FOCUS_NONE
	_tier_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tier_chip.custom_minimum_size = Vector2(0, 30)
	Ui.style_label(_tier_chip, 16, Color.WHITE, true)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_tier_chip.add_theme_color_override(color_name, Color.WHITE)
	_tier_chip.add_theme_constant_override("outline_size", 4)
	_tier_chip.add_theme_color_override("font_outline_color", Ui.INK)
	_tier_chip.pressed.connect(func() -> void:
		_difficulty_modal.open_for(HuntChapters.clamp_index(Session.chapter)))
	PressFeel.attach(_tier_chip, &"ui_tap")
	state_row.add_child(_tier_chip)
	Backend.progress_changed.connect(_on_progress)
	if not Backend.progress.is_empty():
		_on_progress(Backend.progress)
	_show_chapter()

	_play_button = ShinyButton.new("AVA ÇIK", "Co-op  ·  1-%d oyuncu" % Session.MAX_PLAYERS, 42)
	_play_button.art = ButtonSkin.art("attack")
	_play_button.name = "PlayButton"
	_play_button.custom_minimum_size = PLAY_SIZE
	_play_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_play_button.pressed.connect(func() -> void: play_requested.emit())
	_play_row.add_child(_play_button)


## Sürüm yazısı yalnızca geliştirme derlemesinde lobinin üstünde görünür;
## oyuncu derlemesinde Ayarlar penceresinin altında durur (hata bildirirken
## hangi derleme olduğu yine bulunabilsin).
func _build_version() -> void:
	_version = Ui.text(BuildInfo.label(), 16, Color(Ui.MUTED, 0.75))
	_version.name = "Version"
	_version.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_version.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version.visible = BuildInfo.is_dev()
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
	# Zorluk seçimi (bölüm kartındaki çip).
	_difficulty_modal = DifficultyModal.new()
	add_child(_difficulty_modal)
	_difficulty_modal.tier_chosen.connect(func(_tier: int, play: bool) -> void:
		_show_chapter()
		if play:
			play_requested.emit())
	# Kahraman seçimi.
	_hero_screen = HeroSelectScreen.new()
	add_child(_hero_screen)
	_hero_screen.hero_picked.connect(_select_hero)
	_hero_screen.costume_requested.connect(func(hero: int) -> void: _costume_modal.open_for(hero))
	_cover_stage(_hero_screen)

	# Düello: 1v1 ya da 2v2.
	_duel_modal = UiModal.new("Dost Düellosu", 660.0, "duel")
	_duel_modal.name = "DuelModal"
	add_child(_duel_modal)
	var duel_note := Ui.text(
		"Hemen eşleşir ve başlar. Arkadaşlarınla oynamak için \"Arkadaşlarla oyna\"dan oda kur. Kupa ve Sezon Yolu puanı kazandırır.",
		20, Ui.MUTED, false, true)
	duel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_duel_modal.content.add_child(duel_note)
	var sizes := Ui.hbox(16)
	_duel_modal.content.add_child(sizes)
	for team_size in [1, 2]:
		var pick := Ui.button("%dv%d" % [team_size, team_size], ButtonSkin.Role.NEUTRAL, 30)
		pick.name = "Duel%dv%d" % [team_size, team_size]
		pick.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 16)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void:
			_duel_modal.close()
			duel_requested.emit(team_size))
		sizes.add_child(pick)

	# Arkadaşlarla oyna: oda kur (oyun öncesi bekleme odası) ya da koda katıl.
	_join_modal = UiModal.new("Arkadaşlarla oyna", 820.0, "party")
	_join_modal.name = "JoinModal"
	add_child(_join_modal)
	_join_modal.content.add_child(Ui.text("Oda kur", 26, Ui.CREAM, true, true))
	var create_note := Ui.text(
		"Oda açılır ama oyun hemen başlamaz: ekranda bir oda kodu görünür, arkadaşların o kodla katılır. Herkes gelince başlatırsın; gelen olmazsa boş yerleri doldurup başla.",
		20, Ui.MUTED, false, true)
	create_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_join_modal.content.add_child(create_note)
	var modes := Ui.hbox(14)
	_join_modal.content.add_child(modes)
	for entry: Array in [["RoomHunt", "Av", 0], ["RoomDuel1", "Düello 1v1", 1], ["RoomDuel2", "Düello 2v2", 2]]:
		var team_size: int = entry[2]
		var create := Ui.button(entry[1], ButtonSkin.Role.NEUTRAL, 26)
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
	_join_modal.hide_while_typing(join_note)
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
	_settings_modal = UiModal.new("Ayarlar", 980.0, "settings")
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

	_build_account(player_column)
	for setting: StringName in [SettingToggle.SOUND, SettingToggle.MUSIC, SettingToggle.HAPTICS]:
		player_column.add_child(SettingToggle.create_row(setting))

	dev_column.add_child(Ui.text("Oyun", 21, Ui.GOLD))
	# Hesap bölümü sola girince "Efektleri azalt" sağa geçti (pencere taşmasın).
	dev_column.add_child(SettingToggle.create_row(SettingToggle.REDUCE_EFFECTS))
	dev_column.add_child(SettingToggle.create_row(SettingToggle.COMPANION, "Yapay zekâ arkadaş"))
	# Geliştirici araçları oyuncuya görünmez: geliştirme derlemesinde açıktır,
	# telefondaki derlemede sürüm yazısına art arda 5 kez dokununca açılır.
	var dev_box := Ui.vbox(10)
	dev_box.name = "DevTools"
	dev_box.visible = BuildInfo.is_dev()
	dev_column.add_child(dev_box)
	dev_column = dev_box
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
	# Sürüm: hata bildirirken hangi derleme olduğu buradan okunur. Art arda
	# 5 dokunuş geliştirici araçlarını açar.
	var version_note := Button.new()
	version_note.name = "SettingsVersion"
	version_note.text = BuildInfo.label()
	version_note.flat = true
	version_note.focus_mode = Control.FOCUS_NONE
	version_note.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_note.size_flags_horizontal = Control.SIZE_SHRINK_END
	Ui.style_label(version_note, 17, WindowSkin.color("ink_soft"), false, true)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		version_note.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		version_note.add_theme_color_override(state, WindowSkin.color("ink_soft"))
	var taps := [0]
	version_note.pressed.connect(func() -> void:
		taps[0] += 1
		if taps[0] >= 5:
			dev_box.visible = true)
	_settings_modal.content.add_child(version_note)

	_gear_page = GearPage.new()
	add_child(_gear_page)
	_cover_stage(_gear_page)
	_season_page = SeasonPage.new()
	add_child(_season_page)
	_cover_stage(_season_page)
	_kingdom_screen = KingdomScreen.new()
	add_child(_kingdom_screen)
	_costume_modal = CostumeModal.new()
	add_child(_costume_modal)
	_trophy_modal = TrophyModal.new()
	add_child(_trophy_modal)
	_tower_page = TowerPage.new()
	add_child(_tower_page)
	_cover_stage(_tower_page)
	_tower_page.climb_requested.connect(func() -> void: tower_requested.emit(false))
	_tower_page.team_requested.connect(func() -> void: tower_requested.emit(true))
	add_child(_mode_page)
	_cover_stage(_mode_page)
	_daily_page = DailyPage.new()
	add_child(_daily_page)
	_cover_stage(_daily_page)
	_daily_page.solo_requested.connect(func() -> void: daily_requested.emit(false))
	_daily_page.team_requested.connect(func() -> void: daily_requested.emit(true))
	_shop_page = ShopPage.new()
	add_child(_shop_page)
	_cover_stage(_shop_page)
	_calendar_modal = LoginCalendarModal.new()
	add_child(_calendar_modal)
	_bestiary_modal = BestiaryModal.new()
	add_child(_bestiary_modal)

	# Henüz olmayan bölümler.
	_soon_modal = UiModal.new("Yakında", 600.0, "lock")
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
	_season_page.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	# Görevlerdeki "Git": av ya da düello seçimi.
	_season_page.go_requested.connect(func(target: String) -> void:
		if target == "duel":
			_duel_modal.open()
		elif target == "hunt":
			play_requested.emit())
	_trophy_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	_tower_page.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	_daily_page.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	_calendar_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_calendar_modal.close()
		_chest_opening.show_cards(title, chest_id, cards))
	_bestiary_modal.chest_opened.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))
	_shop_page.purchased.connect(func(title: String, chest_id: String, cards: Array) -> void:
		_chest_opening.show_cards(title, chest_id, cards))


## Tam sayfa ekran lobiyi tümüyle örter: açıkken lobinin 3B sahnesi boşuna
## çizilmesin. `page`, `opened` ve `closed` sinyalleri olan bir ekrandır.
func _cover_stage(page: Control) -> void:
	page.connect(&"opened", func() -> void:
		if stage != null:
			stage.visible = false)
	page.connect(&"closed", func() -> void:
		if stage != null:
			stage.visible = true)


# --- Davranış ---

## Kenardaki öğeleri cihazın güvenli alanına göre yerleştirir (bkz. SafeArea).
func apply_safe_area() -> void:
	_profile_button.position = Vector2(SafeArea.left, SafeArea.top_margin(26.0))
	_top_right_box.offset_right = -SafeArea.right
	_top_right_box.offset_top = SafeArea.top_margin(30.0)
	_menu_box.position = Vector2(SafeArea.left, SafeArea.top_margin(146.0))
	_feature_row.offset_left = SafeArea.left
	_feature_row.offset_bottom = -SafeArea.bottom_margin(22.0)
	_side_box.offset_right = -SafeArea.right
	_side_box.offset_top = SafeArea.top_margin(146.0)
	_play_row.offset_right = -SafeArea.right
	_play_row.offset_bottom = -SafeArea.bottom_margin(22.0)
	# Durum mesajı bölüm çubuğunun üstünde çıkar.
	_status_box.offset_bottom = -SafeArea.bottom_margin(150.0)
	_version.offset_top = SafeArea.top_margin(4.0)
	_fit_bottom()
	_hero_screen.apply_safe_area()
	_gear_page.apply_safe_area()
	_tower_page.apply_safe_area()
	_daily_page.apply_safe_area()
	_mode_page.apply_safe_area()
	_shop_page.apply_safe_area()
	_season_page.apply_safe_area()
	if stage != null:
		stage.set_selected(LocalProfile.hero, false)


## Alt sıralar ekrana sığmıyorsa (16:9 gibi dar ekranlar) alt karoları ve
## düğmeleri daraltır; geniş ekranda (iPhone) tam boylarına döner.
func _fit_bottom() -> void:
	if _modes_button == null or size.x <= 0.0:
		return
	var features := 0.0
	for tile in _feature_row.get_children():
		features += _menu_entry(tile.name)["size"].x
	features += _feature_row.get_theme_constant("separation") * (_feature_row.get_child_count() - 1)
	var card := (_play_row.get_child(1) as Control).get_combined_minimum_size().x \
		- _chapter_info.custom_minimum_size.x + CHAPTER_INFO
	var gaps := _play_row.get_theme_constant("separation") * 2.0
	var full := features + MODES_WIDTH + card + PLAY_SIZE.x + gaps
	var room := size.x - SafeArea.left - SafeArea.right - BOTTOM_GAP
	var compact := full > room
	_chapter_info.custom_minimum_size.x = COMPACT_INFO if compact else CHAPTER_INFO
	_modes_button.custom_minimum_size.x = COMPACT_MODES if compact else MODES_WIDTH
	_play_button.custom_minimum_size.x = COMPACT_PLAY if compact else PLAY_SIZE.x
	_season_bar.custom_minimum_size.x = 110.0 if compact else 130.0
	for tile in _feature_row.get_children():
		var wide: float = _menu_entry(tile.name)["size"].x
		if compact:
			wide = COMPACT_SEASON if tile.name == "Season" else COMPACT_KINGDOM
		(tile as Control).custom_minimum_size.x = wide


func _menu_entry(tile_name: String) -> Dictionary:
	for entry in MENU:
		if (entry["id"] as String).capitalize() == tile_name:
			return entry
	return {"size": Vector2.ZERO}


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or stage == null:
		return
	if not _calendar_checked and Engine.get_process_frames() % 20 == 0:
		_auto_open_calendar()
	# Etiket + kostüm düğmesi ve davet yerleri sahnedeki kahramanı izler.
	var hero := LocalProfile.hero
	var head := stage.hero_head(hero)
	var width := _head_tag.size.x + 10.0 + _costume_button.size.x
	var top := head.y - _head_tag.size.y - 6.0
	_head_tag.position = Vector2(head.x - width * 0.5, top)
	_costume_button.position = Vector2(head.x - width * 0.5 + _head_tag.size.x + 10.0,
		top + (_head_tag.size.y - _costume_button.size.y + ButtonSkin.DROP) * 0.5)
	# Döndürme alanı: baş etiketinin altından ayak ucunun biraz altına kadar.
	var feet := stage.hero_anchor(hero)
	var tall := maxf(feet.y - head.y, 120.0)
	var wide := maxf(tall * SPIN_AREA_WIDTH, Ui.TOUCH_MIN)
	_spin_area.position = Vector2(head.x - wide * 0.5, head.y)
	_spin_area.size = Vector2(wide, tall * 1.08)
	for slot in _invites.size():
		var invite := _invites[slot]
		# Elips kahramanın ayak hizasına çekilir (bkz. INVITE_LIFT).
		invite.position = stage.invite_anchor(slot) - Vector2(invite.size.x * 0.5, InviteSpot.RING.y * 0.5 + INVITE_LIFT)


## Lobiye ilk girişte günün giriş ödülü alınmadıysa takvim kendiliğinden açılır
## (oturumda bir kez). Başka pencere açıkken ya da kayıt yokken bekler.
func _auto_open_calendar() -> void:
	if not auto_calendar or not Backend.test_mode():
		_calendar_checked = true
		return
	if Backend.progress.is_empty() or (get_parent() != null and get_parent().get_node_or_null("StudioIntro") != null):
		return
	for child in get_children():
		if child is UiModal and (child as UiModal).is_open():
			return
	_calendar_checked = true
	if LoginCalendarRules.claimable_count(Backend.progress, LootRules.today_utc()) > 0:
		_calendar_modal.open()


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
## Açılışta, logo dururken önceden kurulacak ağır sayfalar (bkz. BootWarmup).
func prewarm_steps() -> Array[Callable]:
	return [_kingdom_screen.prewarm, _hero_screen.prewarm]


func refresh_profile() -> void:
	var hero := LocalProfile.hero
	_profile_portrait.set_texture(Ui.portrait(HeroCatalog.id_of(hero)))
	_profile_name.text = LocalProfile.player_name if LocalProfile.player_name != "" else "Oyuncu"
	_show_level()
	_hero_screen.show_selected(hero)
	if stage != null:
		stage.set_selected(hero)


func _select_hero(hero: int) -> void:
	if hero == LocalProfile.hero:
		return
	LocalProfile.hero = ProfileRules.clean_hero(hero)
	LocalProfile.save()
	refresh_profile()
	hero_selected.emit(LocalProfile.hero)


## Ayarlardaki hesap bölümü: ad ve gizli etiket (Kaan#3447), hesap durumu,
## adı değiştir, hesabı bağla / çıkış yap ve hesabı sil (App Store kuralı).
func _build_account(column: VBoxContainer) -> void:
	var head := Ui.hbox(10)
	head.add_child(Ui.text("Hesabın", 21, Ui.GOLD))
	var name_row := Ui.hbox(10)
	_account_name = Ui.text("", 30, Ui.CREAM, true)
	_account_name.name = "AccountName"
	_account_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_account_name.clip_text = true
	name_row.add_child(_account_name)
	var rename := Ui.button("Adı değiştir", ButtonSkin.Role.NEUTRAL, 21)
	rename.name = "Rename"
	rename.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	rename.pressed.connect(func() -> void: _nickname_modal.open_for(false))
	name_row.add_child(rename)
	_account_status = Ui.text("", 19, Ui.MUTED, false, true)
	_account_status.name = "AccountStatus"
	head.add_child(_account_status)
	column.add_child(head)
	column.add_child(name_row)
	var buttons := Ui.hbox(10)
	_link_button = Ui.button("Hesabı bağla", ButtonSkin.Role.POSITIVE, 21)
	_link_button.name = "LinkAccount"
	_link_button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_link_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link_button.pressed.connect(func() -> void: _login_modal.open_for(true))
	buttons.add_child(_link_button)
	_sign_out_button = Ui.button("Çıkış yap", ButtonSkin.Role.NEUTRAL, 21)
	_sign_out_button.name = "SignOut"
	_sign_out_button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_sign_out_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sign_out_button.pressed.connect(func() -> void:
		_settings_modal.close()
		Account.sign_out())
	buttons.add_child(_sign_out_button)
	var delete := Ui.button("Hesabı sil", ButtonSkin.Role.DANGER, 21)
	delete.name = "DeleteAccount"
	delete.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete.pressed.connect(func() -> void: _delete_modal.open())
	buttons.add_child(delete)
	column.add_child(buttons)

	_nickname_modal = NicknameModal.new()
	_nickname_modal.saved.connect(func() -> void:
		refresh_profile()
		profile_changed.emit())
	add_child(_nickname_modal)
	_login_modal = LoginModal.new()
	add_child(_login_modal)

	_delete_modal = UiModal.new("Hesabı sil?", 640.0)
	_delete_modal.name = "DeleteModal"
	add_child(_delete_modal)
	var warning := Ui.text("Hesabın, kahramanların, eşyaların ve tüm ilerlemen kalıcı olarak silinir. Bu geri alınamaz.",
			22, Ui.CREAM, false, true)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_modal.content.add_child(warning)
	var delete_error := Ui.text("", 20, Ui.RED, false, true)
	delete_error.visible = false
	_delete_modal.content.add_child(delete_error)
	var delete_row := Ui.hbox(12)
	var keep := Ui.button("Vazgeç", ButtonSkin.Role.NEUTRAL, 24)
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	keep.pressed.connect(_delete_modal.close)
	delete_row.add_child(keep)
	var confirm := Ui.button("Kalıcı olarak sil", ButtonSkin.Role.DANGER, 24)
	confirm.name = "ConfirmDelete"
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	confirm.pressed.connect(func() -> void:
		confirm.disabled = true
		var result: Dictionary = await Account.delete_account()
		confirm.disabled = false
		if not result["ok"]:
			delete_error.text = str(result["error"])
			delete_error.visible = true
			return
		_delete_modal.close()
		_settings_modal.close())
	delete_row.add_child(confirm)
	_delete_modal.content.add_child(delete_row)

	Account.changed.connect(_refresh_account)
	_refresh_account()


func _refresh_account() -> void:
	var shown: String = Account.full_name()
	if shown == "" or Account.tag_local:
		shown = LocalProfile.player_name if LocalProfile.player_name != "" else "Oyuncu"
	_account_name.text = shown
	_account_status.text = "· " + Account.status_text()
	_link_button.visible = Account.is_guest
	_sign_out_button.visible = not Account.is_guest and Account.signed_in()
	refresh_profile()


func _submit_join() -> void:
	_join_modal.close()
	join_requested.emit(_join_address.text)


## `origin`: dokunulan yer (ekranın rengi oradan yayılır).
func _open_heroes(origin: Vector2 = Vector2.INF) -> void:
	_hero_screen.open(origin)


func _open_soon(title: String, description: String) -> void:
	_soon_modal.set_title(title)
	_soon_text.text = description
	_soon_modal.open()


## Altın yuvarlak seviye rozeti (profil kartı, kahraman etiketi). İçindeki
## yazı ilk çocuktur.
func _level_medal(side: float, font_size: int) -> PanelContainer:
	var medal := Ui.panel(Ui.box(Ui.GOLD_LIGHT, Ui.INK, side * 0.5, 3.0))
	medal.custom_minimum_size = Vector2(side, side)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := Ui.text("1", font_size, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(label)
	return medal


## Simge + ad yan yana duran geniş düğme (sol menü, sağdaki Düello ve Oda kur).
## Simge 3B görünümlü bir resimdir; düğmenin yüzünden biraz taşar ve basılınca
## gövdeyle birlikte iner.
func _wide_button(label: String, art_name: String, role: ButtonSkin.Role) -> Button:
	var button := Ui.button(label, role, TILE_TEXT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Ui.set_button_margins(button, Vector4(8.0 + TILE_ICON + 5.0, 6, 12, 4))
	var picture := UiArt.picture(ButtonSkin.art(art_name), Vector2(TILE_ICON, TILE_ICON))
	picture.name = "Art"
	if role == ButtonSkin.Role.QUIET:
		picture.modulate = Color(0.72, 0.72, 0.8, 0.85)
	button.add_child(picture)
	var place := func() -> void:
		var down := button.get_draw_mode() == BaseButton.DRAW_PRESSED \
			or button.get_draw_mode() == BaseButton.DRAW_HOVER_PRESSED
		picture.position = Vector2(9.0, (button.size.y - ButtonSkin.DROP - TILE_ICON) * 0.5
			+ (ButtonSkin.SINK if down else 0.0))
	button.resized.connect(place)
	button.button_down.connect(place)
	button.button_up.connect(place)
	place.call()
	return button


## Henüz olmayan bölümün köşesindeki gri kilit rozeti.
func _lock_badge(button: Button) -> void:
	var badge := Ui.panel(Ui.box(Color("b9b0cc"), Ui.INK, 17.0, 3.0))
	badge.custom_minimum_size = Vector2(34, 34)
	badge.size = badge.custom_minimum_size
	var lock := Ui.icon_rect("lock", 18.0, Ui.INK)
	lock.set_anchors_preset(Control.PRESET_CENTER)
	lock.offset_left = -9.0
	lock.offset_right = 9.0
	lock.offset_top = -9.0
	lock.offset_bottom = 9.0
	badge.add_child(lock)
	_pin_corner(button, badge)


## Rozeti düğmenin sağ üst köşesine çiviler: rozetin merkezi köşenin biraz
## içinde kalır, böylece rozet düğmeye yapışık durur ve hiç ayrık görünmez.
## Konum çapayla (anchor) verilir, elle hesaplanmaz: düğme sonradan
## büyüse/küçülse de (ör. iPhone güvenli alanı, metin sığdırma) rozet köşede
## kalır ve sayı uzarsa sola doğru büyür. `z_index` ile yan karoların
## (ör. Sezon Yolu'nun yanındaki Krallık) üstünde çizilir, dokunmayı yutmaz.
func _pin_corner(button: Control, badge: Control) -> void:
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 5
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.0
	badge.anchor_bottom = 0.0
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.grow_vertical = Control.GROW_DIRECTION_END
	badge.offset_right = BADGE_OUT
	badge.offset_left = BADGE_OUT - badge.custom_minimum_size.x
	badge.offset_top = -BADGE_OUT
	badge.offset_bottom = -BADGE_OUT + badge.custom_minimum_size.y
	button.add_child(badge)


## Sol alttaki büyük kare karo (Krallık): üstte simge, altında ad.
func _feature_tile(entry: Dictionary) -> Button:
	var button := Ui.button("", ButtonSkin.Role.NEUTRAL)
	button.name = (entry["id"] as String).capitalize()
	button.custom_minimum_size = entry["size"]
	var column := _tile_column(button)
	column.add_theme_constant_override("separation", -2)
	var picture := UiArt.picture(ButtonSkin.art(entry["icon"]), Vector2(FEATURE_ICON, FEATURE_ICON))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Ui.text(entry["label"], TILE_TEXT, Color.WHITE, true, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(label, ButtonSkin.TEXT_OUTLINE + 3, ButtonSkin.text_outline_color(ButtonSkin.Role.NEUTRAL))
	column.add_child(label)
	return button


## Sezon Yolu karosu: yıldız, ad ve sıradaki kademeye ilerleme çubuğu (sezon
## kaydından; bkz. `_show_level`). Kademe ve kalan gün pencerenin içinde yazar.
func _season_tile(entry: Dictionary) -> Button:
	var button := Ui.button("", ButtonSkin.Role.NEUTRAL)
	button.name = "Season"
	button.custom_minimum_size = entry["size"]
	var row := Ui.hbox(8)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Çerçeve yüzün kenarından içeri girdiği için içerik ondan da içeride durur.
	row.offset_left = 14.0
	row.offset_right = -18.0
	row.offset_top = 8.0
	row.offset_bottom = -ButtonSkin.DROP - 8.0
	button.add_child(row)
	button.button_down.connect(func() -> void: row.position.y = ButtonSkin.SINK)
	button.button_up.connect(func() -> void: row.position.y = 0.0)
	var star := UiArt.picture(ButtonSkin.art(entry["icon"]), Vector2(54.0, 54.0))
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(star)
	var info := Ui.vbox(2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var title := Ui.text(entry["label"], 25, Color.WHITE, true, true)
	Ui.outline(title, ButtonSkin.TEXT_OUTLINE + 3, ButtonSkin.text_outline_color(ButtonSkin.Role.NEUTRAL))
	info.add_child(title)
	_season_bar = UiBar.new(12.0, Color.WHITE)
	_season_bar.name = "SeasonBar"
	_season_bar.back_color = Color(0.0, 0.0, 0.0, 0.3)
	_season_bar.frame = 2.0
	_season_bar.custom_minimum_size.x = 130.0
	info.add_child(_season_bar)
	return button


## Karo içeriği için kap: basılınca gövdeyle birlikte iner.
func _tile_column(button: Button) -> VBoxContainer:
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 6.0
	column.offset_bottom = -ButtonSkin.DROP - 8.0
	button.add_child(column)
	button.button_down.connect(func() -> void: column.position.y = ButtonSkin.SINK)
	button.button_up.connect(func() -> void: column.position.y = 0.0)
	return column
