class_name GameHud
extends Control
## Oyun içi HUD: oyuncu ve takım can kartları, dalga yolu, boss can barı,
## altın, menü düğmesi ve ekran ortası bildirimleri.
##
## Çubuklar ve madalyonlar düğmelerle aynı "Şeker" dilinde çizilir (HudBar,
## HudBadge, WaveTrail): koyu dış çizgi, parlak renkli yüz.
##
## Yalnızca gösterir: sunucudan eşitlenen durumu okur, hiçbir kuralı değiştirmez.

signal menu_pressed()

const BOSS_WIDTH: float = 650.0
## Üst sıradaki kartların ve bildirimin ekranın üst kenarına uzaklığı.
const TOP_MARGIN: float = 22.0
const BANNER_TOP: float = 112.0
const LOCAL_BAR_WIDTH: float = 214.0
## Ortadaki göstergeyle oyuncu kartı arasında en az bu kadar boşluk kalır.
const CARD_GAP: float = 18.0
## Can bu oranın altına inince kalp madalyonu nabız atar.
const HEART_PULSE_BELOW: float = 0.3

var roster: PlayerRoster
var hunt: HuntDirector

var _local_card: PanelContainer
var _local_portrait: UiPortrait
var _local_name: Label
var _local_bar: HudBar
var _local_heart: HudBadge
var _local_color: Color = Color.TRANSPARENT
var _mate_cards: Array[Dictionary] = []

var _wave_pill: PanelContainer
var _wave_title: Label
var _wave_trail: WaveTrail
var _wave_skull: HudBadge
var _wave_left: Label

var _boss_box: HBoxContainer
var _boss_name: Label
var _boss_bar: HudBar

var _gold_pill: PanelContainer
var _gold_label: Label
var _banner: Label
var _banner_sub: Label

# Kenarlara göre konumlanan kaplar; güvenli alan değişince yeniden yerleşir.
var _cards_box: VBoxContainer
var _top_center_box: CenterContainer
var _top_right_box: HBoxContainer
var _banner_box: VBoxContainer
var _top_stack: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_cards()
	_build_top_center()
	_build_top_right()
	_build_banner()
	apply_safe_area()


# --- Kurulum ---

func _build_cards() -> void:
	var column := Ui.vbox(9)
	add_child(column)
	_cards_box = column

	_local_card = Ui.panel(_plaque(Ui.GOLD, 44.0, 4.0, Vector4(8, 8, 24, 10)))
	_local_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_local_card)
	var row := Ui.hbox(14)
	_local_card.add_child(row)
	_local_portrait = UiPortrait.new(66.0, Color.TRANSPARENT)
	row.add_child(_local_portrait)
	var info := Ui.vbox(2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_local_name = Ui.text("", 22, Ui.CREAM, true)
	Ui.outline(_local_name, 6, ButtonSkin.EDGE)
	info.add_child(_local_name)
	# Can çubuğu, başında kalp madalyonuyla; kalp çubuğun ucuna biner.
	var heart_size := 40.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(LOCAL_BAR_WIDTH + heart_size * 0.5, heart_size)
	info.add_child(holder)
	_local_bar = HudBar.new(LOCAL_BAR_WIDTH, 30.0, 4, 20)
	_local_bar.position = Vector2(heart_size * 0.5, (heart_size - 30.0) * 0.5 + 1.0)
	_local_bar.size = _local_bar.custom_minimum_size
	# Yazı kalbin üstüne binmesin diye çubuğun kalan kısmında ortalanır.
	_local_bar.label.offset_left = heart_size * 0.5
	holder.add_child(_local_bar)
	_local_heart = HudBadge.new("heart_fill", heart_size, ButtonSkin.Role.DANGER)
	_local_heart.size = Vector2(heart_size, heart_size)
	holder.add_child(_local_heart)

	for i in Session.MAX_PLAYERS - 1:
		var card := Ui.panel(_plaque(Ui.CYAN, 33.0, 3.0, Vector4(6, 6, 18, 7)))
		card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		card.visible = false
		column.add_child(card)
		var mate_row := Ui.hbox(12)
		card.add_child(mate_row)
		var portrait := UiPortrait.new(44.0, Color.TRANSPARENT)
		mate_row.add_child(portrait)
		var mate_info := Ui.vbox(3)
		mate_info.alignment = BoxContainer.ALIGNMENT_CENTER
		mate_row.add_child(mate_info)
		var mate_name := Ui.text("", Ui.TEXT_MIN)
		Ui.outline(mate_name, 5, ButtonSkin.EDGE)
		mate_info.add_child(mate_name)
		var bar := HudBar.new(150.0, 15.0)
		mate_info.add_child(bar)
		_mate_cards.append({"card": card, "portrait": portrait, "name": mate_name, "bar": bar,
			"hero": -1, "color": Color.TRANSPARENT, "downed": false})


func _build_top_center() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_top_center_box = holder
	var stack := Ui.vbox(0)
	holder.add_child(stack)
	_top_stack = stack

	_wave_pill = Ui.panel(_plaque(Ui.GOLD, 34.0, 3.0, Vector4(28, 4, 26, 6)))
	_wave_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_wave_pill)
	var row := Ui.hbox(18)
	_wave_pill.add_child(row)
	_wave_title = Ui.text("", 30, Ui.GOLD_LIGHT, true)
	Ui.outline(_wave_title, 7, ButtonSkin.EDGE)
	row.add_child(_wave_title)
	_wave_trail = WaveTrail.new()
	row.add_child(_wave_trail)
	var left := Ui.hbox(8)
	row.add_child(left)
	_wave_skull = HudBadge.new("skull_fill", 34.0, ButtonSkin.Role.QUIET)
	left.add_child(_wave_skull)
	_wave_left = Ui.text("", 22, Ui.CREAM, true)
	_wave_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.outline(_wave_left, 6, ButtonSkin.EDGE)
	left.add_child(_wave_left)

	# Boss can barı: portre, ad, sayı ve geniş çubuk.
	_boss_box = Ui.hbox(15)
	_boss_box.visible = false
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_boss_box)
	var portrait := UiPortrait.new(86.0, Ui.LIME, 0.3, Color("3b2440"))
	portrait.set_texture(Ui.portrait("boss_bramble_king"))
	_boss_box.add_child(portrait)
	var info := Ui.vbox(0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.add_child(info)
	_boss_name = Ui.text("Bramble King", 35, Ui.CREAM, true)
	Ui.outline(_boss_name, 9, ButtonSkin.EDGE)
	info.add_child(_boss_name)
	_boss_bar = HudBar.new(BOSS_WIDTH - 101.0, 34.0, 10, 21)
	_boss_bar.set_colors(WaveTrail.BOSS_TOP, WaveTrail.BOSS_BOTTOM)
	info.add_child(_boss_bar)


func _build_top_right() -> void:
	var row := Ui.hbox(15)
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.alignment = BoxContainer.ALIGNMENT_END
	add_child(row)
	_top_right_box = row

	_gold_pill = Ui.panel(_plaque(Ui.GOLD, 30.0, 3.0, Vector4(11, 9, 22, 9)))
	_gold_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold_pill.visible = false
	row.add_child(_gold_pill)
	var gold_row := Ui.hbox(12)
	_gold_pill.add_child(gold_row)
	gold_row.add_child(Ui.icon_rect("coin", 38.0))
	_gold_label = Ui.text("", 26)
	gold_row.add_child(_gold_label)

	var menu := Ui.icon_button("pause")
	menu.name = "MenuButton"
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	row.add_child(menu)


func _build_banner() -> void:
	var holder := Ui.vbox(2)
	holder.set_anchors_preset(Control.PRESET_CENTER_TOP)
	holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(holder)
	_banner_box = holder
	_banner = Ui.text("", 54, Ui.GOLD, true)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_banner, 12)
	holder.add_child(_banner)
	_banner_sub = Ui.text("", 26)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_banner_sub, 8)
	holder.add_child(_banner_sub)


# --- Güncelleme ---

## Kenardaki öğeleri cihazın güvenli alanına göre yerleştirir (bkz. SafeArea).
func apply_safe_area() -> void:
	var top := SafeArea.top_margin(TOP_MARGIN)
	_cards_box.position = Vector2(SafeArea.left, top)
	_top_center_box.offset_top = top
	_top_right_box.offset_right = -SafeArea.right
	_top_right_box.offset_top = top
	_banner_box.offset_top = SafeArea.top_margin(BANNER_TOP)


## Dar ekranda (ör. 1280 geniş) ortadaki dalga ya da boss göstergesi oyuncu
## kartının üstüne binmesin diye sağa kaydırılır; geniş ekranda ortada kalır.
func _keep_top_center_clear() -> void:
	var card_right := _cards_box.position.x + _cards_box.size.x + CARD_GAP
	var needed := 2.0 * card_right - size.x + _top_stack.size.x
	_top_center_box.offset_left = maxf(needed, 0.0)


## Hesaptaki altın; bilinmiyorsa (-1) gösterge gizlenir.
func set_gold(gold: int) -> void:
	_gold_pill.visible = gold >= 0
	_gold_label.text = Ui.number(gold)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or roster == null:
		return
	_update_cards()
	_update_hunt()
	_keep_top_center_clear()


func _update_cards() -> void:
	var local := roster.local_avatar()
	_local_card.visible = local != null
	if local != null:
		_local_portrait.set_texture(Ui.portrait(HeroCatalog.id_of(local.hero)))
		_local_portrait.set_gray(local.is_downed())
		_local_name.text = local.shown_name()
		_local_bar.set_text("%d / %d" % [local.health, Balance.PLAYER_MAX_HEALTH])
		_local_bar.ratio = float(local.health) / float(Balance.PLAYER_MAX_HEALTH)
		var low := _local_bar.ratio < HEART_PULSE_BELOW and not local.is_downed()
		_local_heart.pulse = 1.0 + 0.09 * absf(sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.4)) if low else 1.0
		var color := Ui.player_color(local.slot)
		if color != _local_color:
			_local_color = color
			_local_card.add_theme_stylebox_override("panel", _plaque(color, 44.0, 4.0, Vector4(8, 8, 24, 10)))

	var index := 0
	for avatar in roster.slots:
		if avatar.peer_id == 0 or avatar == local:
			continue
		if index >= _mate_cards.size():
			break
		var entry := _mate_cards[index]
		index += 1
		var card := entry["card"] as PanelContainer
		card.visible = true
		var downed := avatar.is_downed()
		var color := Ui.MINT if downed else Ui.player_color(avatar.slot)
		if entry["hero"] != avatar.hero:
			entry["hero"] = avatar.hero
			(entry["portrait"] as UiPortrait).set_texture(Ui.portrait(HeroCatalog.id_of(avatar.hero)))
		if entry["color"] != color:
			entry["color"] = color
			card.add_theme_stylebox_override("panel", _plaque(color, 33.0, 3.0, Vector4(6, 6, 18, 7)))
		if entry["downed"] != downed:
			entry["downed"] = downed
			(entry["portrait"] as UiPortrait).set_gray(downed)
		(entry["name"] as Label).text = avatar.shown_name() + ("  ·  yerde" if downed else "")
		var bar := entry["bar"] as HudBar
		bar.ratio = float(avatar.health) / float(Balance.PLAYER_MAX_HEALTH)
	for i in range(index, _mate_cards.size()):
		(_mate_cards[i]["card"] as PanelContainer).visible = false


func _update_hunt() -> void:
	var local := roster.local_avatar()
	var fighting := hunt.phase == HuntRules.Phase.FIGHT
	var boss := _active_boss()
	var hunting := hunt.phase == HuntRules.Phase.FIGHT or hunt.phase == HuntRules.Phase.INTERMISSION

	_boss_box.visible = boss != null and fighting
	_wave_pill.visible = hunting and not _boss_box.visible and not LaunchOptions.training
	if _wave_pill.visible:
		_wave_title.text = "Dalga %d / %d" % [hunt.wave + 1, hunt.wave_count()]
		var left := _enemies_left()
		_wave_skull.visible = fighting
		if fighting:
			_wave_left.text = "%d düşman kaldı" % left
		else:
			_wave_left.text = "Boss geliyor" if hunt.is_boss_wave() else "Hazırlan"
		_wave_trail.set_progress(hunt.wave_count(), hunt.wave, _boss_waves())
	if boss != null:
		_boss_name.text = boss.display_name()
		_boss_bar.set_text("%s / %s" % [Ui.number(boss.health), Ui.number(boss.max_health())])
		_boss_bar.ratio = float(boss.health) / float(maxi(boss.max_health(), 1))

	# Ekran ortası bildirimi: en önemli tek durum gösterilir.
	var title := ""
	var sub := ""
	var color := Ui.GOLD
	if local == null:
		title = "Bağlanılıyor..."
		color = Ui.CREAM
	elif LaunchOptions.training:
		pass
	elif local.is_downed() and fighting:
		title = "Yere düştün!"
		sub = "Takım arkadaşın yanına gelip seni kaldırabilir"
		color = Ui.RED
	elif hunt.phase == HuntRules.Phase.INTERMISSION:
		if hunt.is_boss_wave():
			title = "Boss geliyor"
			sub = "Bramble King"
			color = Ui.RED
		elif hunt.wave == 0:
			title = "Av başlıyor"
			sub = "Dikenli Koru"
		else:
			title = "Dalga %d" % (hunt.wave + 1)
	elif hunt.phase == HuntRules.Phase.VICTORY:
		title = "Av tamamlandı!"
		sub = "Yeni av birazdan başlıyor"
	elif hunt.phase == HuntRules.Phase.DEFEAT:
		title = "Av başarısız"
		sub = "Yeni av birazdan başlıyor"
		color = Ui.RED
	_banner.text = title
	_banner.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""


func _active_boss() -> BossEnemy:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var boss := node as BossEnemy
		if boss != null and boss.is_targetable():
			return boss
	return null


func _enemies_left() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as AiEnemy
		if enemy != null and enemy.is_targetable():
			count += 1
	return count


## Boss'un çıktığı dalgaların sırası.
func _boss_waves() -> Array[int]:
	var found: Array[int] = []
	for i in Balance.HUNT_WAVES.size():
		if (Balance.HUNT_WAVES[i][2] as int) > 0:
			found.append(i)
	return found


## HUD kartlarının zemini: koyu yarı saydam plaka, renkli kenar ve altında
## düğmelerdeki gibi kısa gölge.
static func _plaque(trim: Color, radius: float, border: float, margins: Vector4) -> StyleBoxFlat:
	var style := Ui.padded(Ui.box(Color(Ui.NIGHT, 0.86), trim, radius, border),
		margins.x, margins.y, margins.z, margins.w)
	style.shadow_color = Color(ButtonSkin.EDGE, 0.55)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 5.0)
	return style
