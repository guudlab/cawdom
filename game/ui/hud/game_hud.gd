class_name GameHud
extends Control
## Oyun içi HUD: oyuncu ve takım can kartları, dalga göstergesi, boss can barı,
## altın, menü düğmesi ve ekran ortası bildirimleri.
##
## Yalnızca gösterir: sunucudan eşitlenen durumu okur, hiçbir kuralı değiştirmez.

signal menu_pressed()

const BOSS_WIDTH: float = 650.0
## Üst sıradaki kartların ve bildirimin ekranın üst kenarına uzaklığı.
const TOP_MARGIN: float = 22.0
const BANNER_TOP: float = 104.0

var roster: PlayerRoster
var hunt: HuntDirector

var _local_card: PanelContainer
var _local_portrait: UiPortrait
var _local_name: Label
var _local_health: Label
var _local_bar: UiBar
var _local_color: Color = Color.TRANSPARENT
var _mate_cards: Array[Dictionary] = []

var _wave_pill: PanelContainer
var _wave_title: Label
var _wave_segments: Control
var _wave_left: Label

var _boss_box: HBoxContainer
var _boss_name: Label
var _boss_health: Label
var _boss_bar: UiBar

var _gold_pill: PanelContainer
var _gold_label: Label
var _banner: Label
var _banner_sub: Label

# Kenarlara göre konumlanan kaplar; güvenli alan değişince yeniden yerleşir.
var _cards_box: VBoxContainer
var _top_center_box: CenterContainer
var _top_right_box: HBoxContainer
var _banner_box: VBoxContainer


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

	_local_card = Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.84), Ui.GOLD, 44.0), 7, 7, 22, 7))
	_local_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_local_card)
	var row := Ui.hbox(14)
	_local_card.add_child(row)
	_local_portrait = UiPortrait.new(66.0, Color.TRANSPARENT)
	row.add_child(_local_portrait)
	var info := Ui.vbox(5)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var line := Ui.hbox(18)
	info.add_child(line)
	_local_name = Ui.text("", 21)
	_local_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_local_name)
	_local_health = Ui.text("", 21)
	line.add_child(_local_health)
	_local_bar = UiBar.new(15.0, Ui.GOLD)
	_local_bar.custom_minimum_size.x = 196.0
	info.add_child(_local_bar)

	for i in Session.MAX_PLAYERS - 1:
		var card := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.8), Ui.CYAN, 33.0), 5, 5, 18, 5))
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
		mate_info.add_child(mate_name)
		var bar := UiBar.new(9.0, Ui.CYAN)
		bar.custom_minimum_size.x = 146.0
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

	_wave_pill = Ui.panel(Ui.padded(Ui.dark_box(32.0), 30, 10, 30, 10))
	_wave_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_wave_pill)
	var row := Ui.hbox(22)
	_wave_pill.add_child(row)
	_wave_title = Ui.text("", 30, Ui.CREAM, true, true)
	row.add_child(_wave_title)
	_wave_segments = Control.new()
	_wave_segments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_segments.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_segments.draw.connect(_draw_segments)
	row.add_child(_wave_segments)
	_wave_left = Ui.text("", 22, Color("dff59a"))
	row.add_child(_wave_left)

	# Boss can barı: portre, ad, sayı ve geniş çubuk.
	_boss_box = Ui.hbox(15)
	_boss_box.visible = false
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_boss_box)
	var portrait := UiPortrait.new(86.0, Ui.LIME, 0.3, Color("3b2440"))
	portrait.set_texture(Ui.portrait("boss_bramble_king"))
	_boss_box.add_child(portrait)
	var info := Ui.vbox(4)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.add_child(info)
	var line := Ui.hbox(12)
	info.add_child(line)
	_boss_name = Ui.text("Bramble King", 35, Ui.CREAM, true)
	_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.outline(_boss_name, 9)
	line.add_child(_boss_name)
	_boss_health = Ui.text("", 22)
	_boss_health.size_flags_vertical = Control.SIZE_SHRINK_END
	Ui.outline(_boss_health, 7)
	line.add_child(_boss_health)
	_boss_bar = UiBar.new(26.0, Color("b0418a"))
	_boss_bar.back_color = Ui.NIGHT
	_boss_bar.frame = 4.0
	_boss_bar.custom_minimum_size.x = BOSS_WIDTH - 101.0
	info.add_child(_boss_bar)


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

	var menu := Ui.dark_button("", 20, 41.0)
	menu.name = "MenuButton"
	menu.icon = Ui.icon("pause")
	menu.expand_icon = true
	menu.custom_minimum_size = Vector2(82, 82)
	menu.add_theme_color_override("icon_normal_color", Ui.CREAM)
	menu.add_theme_color_override("icon_hover_color", Ui.CREAM)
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


## Hesaptaki altın; bilinmiyorsa (-1) gösterge gizlenir.
func set_gold(gold: int) -> void:
	_gold_pill.visible = gold >= 0
	_gold_label.text = Ui.number(gold)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or roster == null:
		return
	_update_cards()
	_update_hunt()


func _update_cards() -> void:
	var local := roster.local_avatar()
	_local_card.visible = local != null
	if local != null:
		_local_portrait.set_texture(Ui.portrait(HeroCatalog.id_of(local.hero)))
		_local_portrait.set_gray(local.is_downed())
		_local_name.text = local.shown_name()
		_local_health.text = "%d / %d" % [local.health, Balance.PLAYER_MAX_HEALTH]
		_local_bar.ratio = float(local.health) / float(Balance.PLAYER_MAX_HEALTH)
		var color := Ui.player_color(local.slot)
		_local_bar.fill_color = color
		if color != _local_color:
			_local_color = color
			_local_card.add_theme_stylebox_override("panel",
				Ui.padded(Ui.box(Color(Ui.NIGHT, 0.84), color, 44.0), 7, 7, 22, 7))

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
			card.add_theme_stylebox_override("panel",
				Ui.padded(Ui.box(Color(Ui.NIGHT, 0.8), Color(color, 0.85), 33.0), 5, 5, 18, 5))
		if entry["downed"] != downed:
			entry["downed"] = downed
			(entry["portrait"] as UiPortrait).set_gray(downed)
		(entry["name"] as Label).text = avatar.shown_name() + ("  ·  yerde" if downed else "")
		var bar := entry["bar"] as UiBar
		bar.fill_color = Ui.player_color(avatar.slot)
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
		if fighting:
			_wave_left.text = "%d düşman kaldı" % left
		else:
			_wave_left.text = "Boss geliyor" if hunt.is_boss_wave() else "Hazırlan"
		_wave_segments.custom_minimum_size = Vector2(hunt.wave_count() * 40.0 - 7.0, 12.0)
		_wave_segments.queue_redraw()
	if boss != null:
		_boss_name.text = boss.display_name()
		_boss_health.text = "%s / %s" % [Ui.number(boss.health), Ui.number(boss.max_health())]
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


## Dalga ilerlemesi: biten dalgalar altın, sıradakiler soluk, boss dalgası mor.
func _draw_segments() -> void:
	var count := hunt.wave_count()
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(6)
	style.anti_aliasing = true
	for i in count:
		var rect := Rect2(i * 40.0, 0.0, 33.0, 12.0)
		var is_boss := (Balance.HUNT_WAVES[i][2] as int) > 0
		var done := i < hunt.wave
		var current := i == hunt.wave
		style.set_border_width_all(0)
		if done:
			style.bg_color = Ui.GOLD
		elif is_boss:
			style.bg_color = Ui.BERRY
			style.border_color = Ui.LIME
			style.set_border_width_all(2)
		else:
			style.bg_color = Color(Ui.CREAM, 0.25)
		_wave_segments.draw_style_box(style, rect)
		if current and not is_boss:
			# Süren dalga: yarısı dolu.
			style.bg_color = Ui.GOLD
			_wave_segments.draw_style_box(style, Rect2(rect.position, Vector2(rect.size.x * 0.5, rect.size.y)))
