class_name GameHud
extends Control
## Oyun içi HUD: oyuncu ve takım can kartları, dalga yolu, boss can barı,
## altın, menü düğmesi ve ekran ortası bildirimleri.
##
## Çubuklar ve madalyonlar düğmelerle aynı "Şeker" dilinde çizilir: oyuncu
## kartı MedalCard (yuvarlak portre madalyonu), dalga göstergesi WaveBanner
## (krem kart ve boss çubuğu); ikisi de HudBar, HudBadge ve WaveTrail kullanır.
##
## Yalnızca gösterir: sunucudan eşitlenen durumu okur, hiçbir kuralı değiştirmez.

signal menu_pressed()
## Düello bitti: "Tekrar oyna" ya da "Lobiye dön".
signal duel_again_pressed()
signal duel_leave_pressed()

const BOSS_WIDTH: float = 650.0
## Üst sıradaki kartların ve bildirimin ekranın üst kenarına uzaklığı.
const TOP_MARGIN: float = 22.0
const BANNER_TOP: float = 112.0
## Ortadaki göstergeyle oyuncu kartı arasında en az bu kadar boşluk kalır.
const CARD_GAP: float = 18.0
## Can bu oranın altına inince kalp madalyonu nabız atar.
const HEART_PULSE_BELOW: float = 0.3
## Lütuf çipinin çapı.
const BOON_CHIP: float = 46.0

var roster: PlayerRoster
var hunt: HuntDirector

var _local_card: MedalCard
var _local_portrait: UiPortrait
var _local_bar: HudBar
var _local_heart: HudBadge
## Yerel oyuncunun etkin güçlendirmeleri (renkli çip, simge ve kalan saniye).
var _buff_row: HBoxContainer
var _buff_chips: Array[Dictionary] = []
var _mate_cards: Array[Dictionary] = []
## Bu avda seçilen Savaş Lütufları: kartların altında küçük ikonlar.
var _boon_row: HBoxContainer
var _boon_key: String = ""

var _wave_pill: WaveBanner
var _wave_trail: WaveTrail
var _wave_left: Label

var _boss_box: HBoxContainer
var _callout: BossCallout
## Av başlarken 3-2-1 geri sayımı ve "BAŞLA!".
var _countdown: StartCountdown
## Son gösterilen boss anı ("intro", "win"); aynı an iki kez gösterilmez.
var _callout_key: String = ""
var _boss_name: Label
var _boss_portrait: UiPortrait
var _shown_boss_portrait: String = "boss_bramble_king"
var _boss_bar: HudBar

# Düello skor tahtası: kendi takımın, süre, rakip takım.
var _duel_board: PanelContainer
var _duel_mine: Label
var _duel_clock: Label
var _duel_rival: Label
var _duel_actions: HBoxContainer
var _duel_again: Button

var _room_pill: PanelContainer
var _room_label: Label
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
var _showdown: ShowdownHud
## Bölüm kuralının hedef kartı (sol orta; bkz. ChapterRuleDirector).
var _objective: ObjectiveCard
## Hedef kartının ekran yüksekliğine oranla en üst yeri (kartlar uzunsa altlarına iner).
const OBJECTIVE_TOP: float = 0.42


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_cards()
	_build_top_center()
	_build_top_right()
	_build_banner()
	add_child(TreasureToast.new())
	_build_duel_actions()
	_callout = BossCallout.new()
	add_child(_callout)
	_countdown = StartCountdown.new()
	add_child(_countdown)
	# Hikâye: Gak'ın av başı ve boss öncesi kartı (bkz. StoryCard).
	add_child(StoryCard.new(true))
	_objective = ObjectiveCard.new()
	add_child(_objective)
	# Kuzgun Kapışı'nın kendi arayüzü (yalnızca o modda görünür).
	_showdown = ShowdownHud.new()
	_showdown.again_pressed.connect(func() -> void: duel_again_pressed.emit())
	_showdown.leave_pressed.connect(func() -> void: duel_leave_pressed.emit())
	add_child(_showdown)
	apply_safe_area()


# --- Kurulum ---

func _build_cards() -> void:
	var column := Ui.vbox(9)
	add_child(column)
	_cards_box = column

	_local_card = MedalCard.new()
	_local_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_local_card)
	_local_portrait = _local_card.portrait
	_local_bar = _local_card.bar
	_local_heart = _local_card.heart
	_buff_row = Ui.hbox(8)
	_buff_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_buff_row)
	for kind in PowerupRules.count():
		var chip := Ui.panel(_plaque(PowerupRules.COLORS[kind], 22.0, 3.0, Vector4(4, 3, 14, 3)))
		chip.visible = false
		_buff_row.add_child(chip)
		var buff_row := Ui.hbox(6)
		chip.add_child(buff_row)
		var badge := TextureRect.new()
		badge.texture = PickupMarker.badge(kind)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.custom_minimum_size = Vector2(34, 34)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		buff_row.add_child(badge)
		var label := Ui.text("", Ui.TEXT_MIN, Color.WHITE, true)
		Ui.outline(label, 5, ButtonSkin.EDGE)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buff_row.add_child(label)
		_buff_chips.append({"chip": chip, "label": label})

	# Lütuflar oyuncu kartının hemen altında (takım arkadaşlarının üstünde).
	_boon_row = Ui.hbox(10)
	_boon_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_boon_row)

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

	_wave_pill = WaveBanner.new()
	_wave_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_wave_pill)
	_wave_trail = _wave_pill.trail
	_wave_left = _wave_pill.left_label

	# Düello: SEN 2  ·  02:41  ·  1 RAKİP
	_duel_board = Ui.panel(_plaque(Ui.GOLD, 30.0, 3.0, Vector4(26, 8, 26, 8)))
	_duel_board.name = "DuelBoard"
	_duel_board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_duel_board.visible = false
	stack.add_child(_duel_board)
	var duel_row := Ui.hbox(22)
	_duel_board.add_child(duel_row)
	_duel_mine = Ui.text("", 34, Ui.CYAN, true)
	Ui.outline(_duel_mine, 8)
	duel_row.add_child(_duel_mine)
	_duel_clock = Ui.text("", 34, Ui.CREAM, true)
	Ui.outline(_duel_clock, 8)
	duel_row.add_child(_duel_clock)
	_duel_rival = Ui.text("", 34, Ui.RED, true)
	Ui.outline(_duel_rival, 8)
	duel_row.add_child(_duel_rival)

	# Boss can barı: portre, ad, sayı ve geniş çubuk.
	_boss_box = Ui.hbox(15)
	_boss_box.visible = false
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_boss_box)
	_boss_portrait = UiPortrait.new(86.0, Ui.LIME, 0.3, Color("3b2440"))
	_boss_portrait.set_texture(Ui.portrait("boss_bramble_king"))
	_boss_box.add_child(_boss_portrait)
	var info := Ui.vbox(0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.add_child(info)
	_boss_name = Ui.text("Diken Kral", 35, Ui.CREAM, true)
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

	# Oda sahibinde: arkadaşların yazacağı yerel ağ oda kodu.
	_room_pill = Ui.panel(_plaque(Ui.CYAN, 30.0, 3.0, Vector4(18, 9, 18, 9)))
	_room_pill.name = "RoomCode"
	_room_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_room_pill.visible = false
	row.add_child(_room_pill)
	var room_row := Ui.hbox(10)
	_room_pill.add_child(room_row)
	room_row.add_child(Ui.text("ODA", 20, Ui.MUTED))
	_room_label = Ui.text("", 28, Ui.CREAM, true)
	room_row.add_child(_room_label)

	_gold_pill = Ui.panel(Ui.padded(Ui.dark_box(28.0, 0.9), 8, 6, 18, 6))
	_gold_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold_pill.visible = false
	row.add_child(_gold_pill)
	var gold_row := Ui.hbox(12)
	_gold_pill.add_child(gold_row)
	gold_row.add_child(Ui.icon_rect("coin", 36.0))
	_gold_label = Ui.text("", 25, Color.WHITE, true)
	gold_row.add_child(_gold_label)

	var menu := Ui.icon_button("pause", ButtonSkin.Role.NEUTRAL, 64.0, 28.0)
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


## Düello bitince bildirimin altında beliren iki düğme.
func _build_duel_actions() -> void:
	_duel_actions = Ui.hbox(18)
	_duel_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_duel_actions.visible = false
	_banner_box.add_child(_duel_actions)
	_duel_again = Ui.button("Tekrar oyna", ButtonSkin.Role.PRIMARY, 26)
	_duel_again.name = "DuelAgainButton"
	_duel_again.custom_minimum_size = Vector2(250, Ui.TOUCH_MIN)
	_duel_again.pressed.connect(func() -> void: duel_again_pressed.emit())
	_duel_actions.add_child(_duel_again)
	var leave := Ui.button("Lobiye dön", ButtonSkin.Role.NEUTRAL, 26)
	leave.name = "DuelLeaveButton"
	leave.custom_minimum_size = Vector2(230, Ui.TOUCH_MIN)
	leave.pressed.connect(func() -> void: duel_leave_pressed.emit())
	_duel_actions.add_child(leave)


## Tekrar oyna düğmesinin yazısı (kaç kişi hazır, bu oyuncu bastı mı).
func set_duel_ready(ready: int, total: int, sent: bool) -> void:
	_showdown.set_ready(sent)
	_duel_again.text = "Hazır  %d/%d" % [ready, total] if sent \
			else ("Odaya dön" if RoomGate.is_room() else "Tekrar oyna")
	_duel_again.disabled = sent


# --- Güncelleme ---

## Kenardaki öğeleri cihazın güvenli alanına göre yerleştirir (bkz. SafeArea).
func apply_safe_area() -> void:
	var top := SafeArea.top_margin(TOP_MARGIN)
	_cards_box.position = Vector2(SafeArea.left, top)
	_top_center_box.offset_top = top
	_top_right_box.offset_right = -SafeArea.right
	_top_right_box.offset_top = top
	_banner_box.offset_top = SafeArea.top_margin(BANNER_TOP)
	if _showdown != null:
		_showdown.apply_safe_area()


## Dar ekranda (ör. 1280 geniş) ortadaki dalga ya da boss göstergesi oyuncu
## kartının üstüne binmesin diye sağa kaydırılır; geniş ekranda ortada kalır.
func _keep_top_center_clear() -> void:
	var card_right := _cards_box.position.x + _cards_box.size.x + CARD_GAP
	var needed := 2.0 * card_right - size.x + _top_stack.size.x
	_top_center_box.offset_left = maxf(needed, 0.0)


## Oda sahibinin oda kodu. Şeker 2.0'dan beri savaş ekranında durmaz (her
## zaman görünen bilgi değil); duraklatma menüsünde büyük yazılır. Kod
## değişmeden tutulur ki menü ve testler okuyabilsin.
func set_room_code(code: String) -> void:
	_room_pill.visible = false
	_room_label.text = code


## Hesaptaki altın; bilinmiyorsa (-1) gösterge gizlenir.
func set_gold(gold: int) -> void:
	_gold_pill.visible = gold >= 0
	_gold_label.text = Ui.number(gold)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or roster == null:
		return
	_showdown.roster = roster
	_update_cards()
	_update_objective()
	if ShowdownDirector.is_on():
		# Kapışmanın göstergeleri ShowdownHud'da; düello ve av göstergeleri gizli.
		_countdown.hide_now()
		_duel_board.visible = false
		_duel_actions.visible = false
		_wave_pill.visible = false
		_boss_box.visible = false
		_banner.text = ""
		_banner_sub.visible = false
	elif DuelDirector.is_on():
		_countdown.hide_now()
		_update_duel()
	else:
		_duel_board.visible = false
		_duel_actions.visible = false
		_update_hunt()
	_keep_top_center_clear()


func _update_cards() -> void:
	var local := roster.local_avatar()
	_local_card.visible = local != null
	if local != null:
		_local_portrait.set_texture(Ui.portrait(HeroCatalog.id_of(local.hero)))
		_local_portrait.set_gray(local.is_downed())
		_local_card.set_player_name("%s · Sv %d" % [local.shown_name(), local.level])
		_local_bar.set_text("%d / %d" % [local.health, local.max_health()])
		_local_bar.ratio = float(local.health) / float(local.max_health())
		var low := _local_bar.ratio < HEART_PULSE_BELOW and not local.is_downed()
		_local_heart.pulse = 1.0 + 0.09 * absf(sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.4)) if low else 1.0
		_local_card.ring_color = Ui.player_color(local.slot)
	_update_buffs(local)

	var index := 0
	for avatar in roster.slots:
		# Kapışmada takım kartı yoktur: herkes rakip, canları başlarının üstünde.
		if avatar.peer_id == 0 or avatar == local or ShowdownDirector.is_on():
			continue
		if index >= _mate_cards.size():
			break
		var entry := _mate_cards[index]
		index += 1
		var card := entry["card"] as PanelContainer
		card.visible = true
		var downed := avatar.is_downed()
		var rival := local != null and DuelDirector.are_rivals(local, avatar)
		var color := Ui.MINT if downed else (Ui.RED if rival else Ui.player_color(avatar.slot))
		if entry["hero"] != avatar.hero:
			entry["hero"] = avatar.hero
			(entry["portrait"] as UiPortrait).set_texture(Ui.portrait(HeroCatalog.id_of(avatar.hero)))
		if entry["color"] != color:
			entry["color"] = color
			card.add_theme_stylebox_override("panel", _plaque(color, 33.0, 3.0, Vector4(6, 6, 18, 7)))
		if entry["downed"] != downed:
			entry["downed"] = downed
			(entry["portrait"] as UiPortrait).set_gray(downed)
		var tag := "  ·  yerde" if downed else ("  ·  rakip" if rival else "")
		(entry["name"] as Label).text = avatar.shown_name() + tag
		var bar := entry["bar"] as HudBar
		bar.ratio = float(avatar.health) / float(avatar.max_health())
	for i in range(index, _mate_cards.size()):
		(_mate_cards[i]["card"] as PanelContainer).visible = false
	_update_boons(local)


## Seçilen lütuflar: renkli ikon, köşesinde seviye. Yalnızca av modunda.
func _update_boons(local: Player) -> void:
	var boons := BoonServer.current
	var text := ""
	if boons != null and local != null and not DuelDirector.is_on():
		text = boons.slot_boons[local.slot]
	if text == _boon_key:
		return
	_boon_key = text
	for child in _boon_row.get_children():
		child.queue_free()
	var levels := BoonRules.decode(text)
	for id: String in BoonRules.all_ids():
		if not levels.has(id):
			continue
		_boon_row.add_child(_boon_chip(id, int(levels[id])))
		# Lütuf Evrimi alındı: bu cihazın Lütuf Defteri'ne yazılır.
		if BoonRules.is_evolution(id) and BoonBook.record(id):
			print("[boon] Lütuf Defteri: yeni evrim %s" % id)
	# Açılan aile güçleri: ailenin renginde, simgeli çip.
	for family in BoonRules.active_families(levels):
		_boon_row.add_child(_family_chip(family))


## Açılmış aile gücü: ailenin renginde yuvarlak çip, içinde ailenin simgesi.
func _family_chip(family: String) -> Control:
	var info := BoonRules.family(family)
	var chip := Ui.panel(Ui.box(BoonPicker.family_color(family), Ui.GOLD_LIGHT, BOON_CHIP * 0.5, 3.0))
	chip.name = "Family_" + family
	chip.custom_minimum_size = Vector2.ONE * BOON_CHIP
	chip.tooltip_text = "%s gücü: %s" % [str(info.get("name", "")), str(info.get("text", ""))]
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := Ui.icon_rect(str(info.get("icon", "")), BOON_CHIP * 0.5, Color.WHITE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.add_child(icon)
	return chip


## Seçilen lütuf: krem yuvarlak çip (kenarı nadirlik renginde), içinde
## eşyanın resmi; birden çok alındıysa sağ altında altın "xN" rozeti.
func _boon_chip(id: String, level: int) -> Control:
	var rarity: Color = BoonPicker.RARITY_TOP.get(BoonRules.rarity(id), Ui.GOLD)
	var holder := Control.new()
	holder.name = "Boon_" + id
	holder.custom_minimum_size = Vector2.ONE * BOON_CHIP
	holder.tooltip_text = BoonRules.display_name(id)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := Panel.new()
	var style := Ui.box(Color("fff8ea"), Ui.INK, BOON_CHIP * 0.5, 3.0)
	chip.add_theme_stylebox_override("panel", style)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size = Vector2.ONE * BOON_CHIP
	holder.add_child(chip)
	var ring := Panel.new()
	var ring_style := Ui.box(Color.TRANSPARENT, rarity, BOON_CHIP * 0.5 - 3.0, 3.0)
	ring_style.draw_center = false
	ring.add_theme_stylebox_override("panel", ring_style)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = Vector2.ONE * 3.0
	ring.size = Vector2.ONE * (BOON_CHIP - 6.0)
	holder.add_child(ring)
	var icon := TextureRect.new()
	icon.texture = ItemIcons.named(BoonRules.icon(id))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2.ONE * 8.0
	icon.size = Vector2.ONE * (BOON_CHIP - 16.0)
	holder.add_child(icon)
	if level > 1:
		var badge := Ui.panel(Ui.padded(Ui.box(Ui.GOLD_LIGHT, Ui.INK, 8.0, 2.0), 4, 0, 4, 0))
		badge.add_child(Ui.text("x%d" % level, 15, Ui.INK, true))
		holder.add_child(badge)
		badge.reset_size()
		badge.position = Vector2(BOON_CHIP - badge.size.x + 8.0, BOON_CHIP - badge.size.y + 6.0)
	return holder


func _update_buffs(local: Player) -> void:
	var tick := NetworkTime.tick
	for kind in _buff_chips.size():
		var left := PowerupRules.remaining(local.buffs, kind, tick) if local != null else 0
		var chip := _buff_chips[kind]["chip"] as PanelContainer
		chip.visible = left > 0
		if left > 0:
			(_buff_chips[kind]["label"] as Label).text = "%s  %d" % [
				PowerupRules.NAMES[kind], ceili(float(left) / 30.0)]


func _update_hunt() -> void:
	var local := roster.local_avatar()
	var fighting := hunt.phase == HuntRules.Phase.FIGHT
	var boss := _active_boss()
	var hunting := hunt.phase == HuntRules.Phase.FIGHT or hunt.phase == HuntRules.Phase.INTERMISSION

	_boss_box.visible = boss != null and fighting
	_wave_pill.visible = hunting and not _boss_box.visible and not LaunchOptions.training
	if _wave_pill.visible:
		var boss_next := not fighting and hunt.is_boss_wave() and not hunt.needs_advance()
		var left := _enemies_left()
		if hunt.tower:
			_wave_pill.set_number(hunt.floor_number(), "KAT")
		else:
			_wave_pill.set_number(hunt.wave + 1, "DALGA")
		_wave_pill.set_boss_portrait(HuntChapters.text(hunt.boss_chapter(), "boss_portrait", "boss_bramble_king"))
		_wave_pill.set_hot(boss_next)
		var rule_left := ChapterRuleDirector.current.extra_alive() if ChapterRuleDirector.current != null else 0
		if fighting and rule_left > 0 and left == 0:
			_wave_left.text = "Yuvayı kır"
		elif fighting:
			_wave_left.text = "%d düşman kaldı" % (left + rule_left)
		else:
			var rule_wait := ChapterRuleDirector.current != null and ChapterRuleDirector.current.waiting_on_rule()
			_wave_left.text = "Fenerleri yak" if rule_wait else ("İlerle" if hunt.needs_advance() \
				else ("BOSS GELİYOR" if hunt.is_boss_wave() else "Hazırlan"))
		# Kulede kat numarası dalgayı tanıtır (aynı kat iki kez gelmez).
		var fill := _wave_pill.wave_fill(hunt.floor_number() if hunt.tower else hunt.wave, left, fighting)
		if hunt.tower:
			# Kulede çubuk beş katlık bloğu gösterir; son dilim boss katı.
			var block := TowerRules.boss_every()
			var bosses: Array[int] = [block - 1]
			_wave_trail.set_progress(block, (hunt.floor_number() - 1) % block, bosses, fill)
		else:
			_wave_trail.set_progress(hunt.wave_count(), hunt.wave, _boss_waves(), fill)
	if boss != null:
		var portrait := HuntChapters.text(hunt.boss_chapter(), "boss_portrait", "boss_bramble_king")
		if portrait != _shown_boss_portrait:
			_shown_boss_portrait = portrait
			_boss_portrait.set_texture(Ui.portrait(portrait))
		var enraged := boss.is_enraged()
		_boss_name.text = boss.display_name() + ("  ·  ÖFKELİ" if enraged else "")
		_boss_name.add_theme_color_override("font_color", Color("ff8a5c") if enraged else Ui.CREAM)
		if hunt.daily:
			# Günün Avı: boss ölmez; çubuk kalan süreyi, yazı takımın puanını gösterir.
			var left := maxi(hunt.daily_end_tick - NetworkTime.tick, 0)
			_boss_name.text = "%s  ·  %s" % [boss.display_name(), Ui.clock(left)]
			_boss_bar.set_text("PUAN  %s" % DailyRules.format_score(hunt.daily_score))
			_boss_bar.ratio = float(left) / float(maxi(DailyRules.fight_ticks(LaunchOptions.daily_seconds), 1))
		else:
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
		if ChapterRuleDirector.current != null and ChapterRuleDirector.current.waiting_on_rule():
			title = "Fenerleri yak!"
			sub = "Bütün fenerler yanınca boss gelir"
		elif hunt.needs_advance():
			title = "İlerle!"
			sub = "Oku takip et, işaretli alana yürü"
		elif hunt.is_boss_wave():
			title = "Boss geliyor"
			sub = hunt.boss_name()
			color = Ui.RED
		elif hunt.daily:
			title = "Günün Avı"
			sub = "2 dakikada verebildiğin kadar hasar ver"
		elif hunt.tower:
			title = "Kat %d" % hunt.floor_number()
			sub = "Karga Kulesi" if hunt.wave == 0 else "Bir üst kata çıktın"
		elif hunt.wave == 0:
			title = "Av başlıyor"
			sub = hunt.chapter_name()
		else:
			title = "Dalga %d" % (hunt.wave + 1)
	elif hunt.daily and (hunt.phase == HuntRules.Phase.VICTORY or hunt.phase == HuntRules.Phase.DEFEAT):
		title = "Süre doldu!" if hunt.phase == HuntRules.Phase.VICTORY else "Takım düştü"
		sub = "Puanın: %s" % DailyRules.format_score(hunt.daily_score)
	elif hunt.phase == HuntRules.Phase.VICTORY:
		title = "Av tamamlandı!"
		sub = "Yeni av birazdan başlıyor"
	elif hunt.phase == HuntRules.Phase.DEFEAT and hunt.tower:
		title = "Kule koşusu bitti"
		sub = "%s ulaştın" % TowerRules.to_floor(hunt.last_floor)
		color = Ui.RED
	elif hunt.phase == HuntRules.Phase.DEFEAT:
		title = "Av başarısız"
		sub = "Yeni av birazdan başlıyor"
		if ChapterRuleDirector.current != null and ChapterRuleDirector.current.lost():
			title = "Totem yıkıldı"
		color = Ui.RED
	var counting := _update_countdown(local)
	if not counting:
		_update_callout()
	if counting or _callout.visible or (BoonServer.current != null and BoonServer.current.is_open()):
		# Boss anı bandı ya da lütuf seçimi gösterilirken ortadaki bildirim onunla yarışmasın.
		title = ""
		sub = ""
	_banner.text = title
	_banner.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""


## Bölüm kuralının hedef kartı: avda (dalga ya da dalga arası) ve kural
## varken sol ortada; takım kartları uzunsa onların altında durur.
func _update_objective() -> void:
	var rules := ChapterRuleDirector.current
	var hunting := hunt != null and (hunt.phase == HuntRules.Phase.FIGHT or hunt.phase == HuntRules.Phase.INTERMISSION)
	var data: Dictionary = rules.objective() if rules != null and hunting and not LaunchOptions.training \
			and not DuelDirector.is_on() else {}
	_objective.show_objective(data)
	if _objective.visible:
		var below := _cards_box.position.y + _cards_box.size.y + CARD_GAP
		_objective.position = Vector2(_cards_box.position.x, maxf(size.y * OBJECTIVE_TOP, below))


## Av başlangıcının 3-2-1 geri sayımı. Sayımı sunucu yürütür: kalan süre
## eşitlenen `start_tick`ten hesaplanır, böylece odadaki herkes aynı anda
## "BAŞLA!" görür. Döner: sayım sürüyor (ortadaki bildirim gizlenir).
func _update_countdown(local: Player) -> bool:
	var left := hunt.start_tick - NetworkTime.tick
	var counting := local != null and not LaunchOptions.training \
			and hunt.phase == HuntRules.Phase.INTERMISSION and left > 0
	if counting:
		_countdown.show_number(ceili(float(left) / float(Balance.TICKRATE)))
	elif _countdown.shown > 0:
		if hunt.phase == HuntRules.Phase.INTERMISSION or hunt.phase == HuntRules.Phase.FIGHT:
			_countdown.show_go()
		else:
			_countdown.hide_now()
	return counting


## Geri sayımın göstergesi (araçlar ve testler için).
func countdown() -> StartCountdown:
	return _countdown


## Boss dalgası başlarken giriş, boss yenilince zafer bandı.
func _update_callout() -> void:
	var key := ""
	if LaunchOptions.training:
		key = ""
	elif hunt.phase == HuntRules.Phase.INTERMISSION and hunt.is_boss_wave() and not hunt.needs_advance():
		key = "intro"
	elif hunt.phase == HuntRules.Phase.VICTORY and not hunt.daily:
		key = "win"
	if key == _callout_key:
		return
	_callout_key = key
	if key == "intro":
		_callout.show_intro(hunt.boss_name(), HuntChapters.text(hunt.boss_chapter(), "boss_intro"),
			HuntChapters.text(hunt.boss_chapter(), "boss_portrait", "boss_bramble_king"))
	elif key == "win":
		_callout.show_defeat(hunt.boss_name(), HuntChapters.text(hunt.chapter, "saved_text"),
			HuntChapters.text(hunt.chapter, "boss_portrait", "boss_bramble_king"))


## Düello: skor tahtası ve ekran ortası bildirimi.
func _update_duel() -> void:
	var duel := DuelDirector.current
	var local := roster.local_avatar()
	_wave_pill.visible = false
	_boss_box.visible = false
	var my_team := DuelDirector.team_of(local) if local != null else 0
	_duel_board.visible = duel.phase != DuelRules.Phase.WAITING
	_duel_mine.text = "%s  %d" % ["SEN" if duel.team_size <= 1 else "BİZ", duel.score_of(my_team)]
	_duel_rival.text = "%d  RAKİP" % duel.score_of(1 - my_team)
	_duel_clock.text = Ui.clock(duel.seconds_left * Balance.TICKRATE)
	_duel_clock.add_theme_color_override("font_color",
		Ui.RED if duel.phase == DuelRules.Phase.FIGHT and duel.seconds_left <= 10 else Ui.CREAM)

	var title := ""
	var sub := ""
	var color := Ui.GOLD
	var finished := duel.phase == DuelRules.Phase.FINISHED
	if local == null:
		title = "Bağlanılıyor..."
		color = Ui.CREAM
	elif duel.phase == DuelRules.Phase.WAITING:
		title = "Rakip bekleniyor"
		sub = "Aynı Wi-Fi'daki arkadaşın sağ üstteki oda koduyla katılabilir"
		color = Ui.CREAM
	elif duel.phase == DuelRules.Phase.COUNTDOWN:
		title = str(maxi(duel.countdown_left, 1))
		sub = "Dost Düellosu %dv%d  ·  rakibi en çok yere düşüren kazanır" % [duel.team_size, duel.team_size]
	elif local.is_downed():
		title = "Yere düştün!"
		sub = "Birazdan kendi tarafında yeniden doğacaksın"
		color = Ui.RED
	elif finished:
		if duel.winner == DuelRules.DRAW:
			title = "Berabere"
			color = Ui.CREAM
		elif duel.winner == my_team:
			title = "Kazandın!"
		else:
			title = "Kaybettin"
			color = Ui.RED
		sub = "Skor  %d - %d" % [duel.score_of(my_team), duel.score_of(1 - my_team)]
		if duel.local_reward_shown:
			# PLACEHOLDER (TEST MODU): kupa ve YP cihazdaki test kaydına yazıldı.
			sub += "  ·  kupa %+d  ·  +%d YP" % [duel.local_trophy_delta, duel.local_pass_points]
	_banner.text = title
	_banner.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_duel_actions.visible = finished and local != null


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
	return HuntChapters.boss_waves(hunt.chapter)


## HUD kartlarının zemini: koyu yarı saydam plaka, renkli kenar ve altında
## düğmelerdeki gibi kısa gölge.
static func _plaque(trim: Color, radius: float, border: float, margins: Vector4) -> StyleBoxFlat:
	var style := Ui.padded(Ui.box(Color(Ui.NIGHT, 0.86), trim, radius, border),
		margins.x, margins.y, margins.z, margins.w)
	style.shadow_color = Color(ButtonSkin.EDGE, 0.55)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 5.0)
	return style
