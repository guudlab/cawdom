class_name RoomScreen
extends UiModal
## Bekleme odası ekranı: "Oda oluştur" ile açılan odada oyun başlamadan önce
## (ve oyun bitip odaya dönülünce) görünür.
##
## Solda büyük oda kodu ve mod (oda sahibi Av / 1v1 / 2v2 arasında geçer),
## sağda odadakiler ve boş yerler, altında herkesin kendi kahramanını seçtiği
## sıra; en altta oda sahibi için "Başla" ve "Botlarla başla".
##
## Yalnızca gösterir; kararı sunucudaki RoomGate verir. Karanlık alana ya da
## çarpıya dokunmak pencereyi kapatmaz, "odadan çık" isteği olur.

signal start_pressed(with_bots: bool)
signal leave_pressed()
## Oda sahibi modu seçti: 0 av, 1-2 düello (takım başına oyuncu).
signal mode_pressed(team_size: int)
## Bu cihazın oyuncusu kahramanını seçti.
signal hero_pressed(hero: int)

const LEFT_WIDTH: float = 330.0
const SEAT_WIDTH: float = 250.0
const PORTRAIT_SIZE: float = 60.0
const HERO_BUTTON: float = 70.0
## Takım renkleri (düello).
const TEAM_COLORS: Array[Color] = [Ui.CYAN, Ui.RED]
## Mod düğmeleri: [ad, takım boyu].
const MODES: Array = [["Av", 0], ["1v1", 1], ["2v2", 2]]

var _code: Label
var _code_note: Label
var _mode_buttons: Array[Button] = []
var _mode_text: Label
var _seats: GridContainer
var _hero_buttons: Array[Button] = []
var _hint: Label
var _host_row: HBoxContainer
var _start: Button
var _bots: Button
var _waiting: Label
## Yuva kartlarının son çizildiği durum (her karede yeniden kurulmasın diye).
var _seat_key: String = ""


func _init() -> void:
	super._init("Oda", 1060.0, "party")
	name = "RoomScreen"
	content.add_theme_constant_override(&"separation", 10)

	var body := Ui.hbox(28)
	content.add_child(body)

	# Sol: oda kodu ve mod.
	var left := Ui.vbox(8)
	left.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	body.add_child(left)
	var code_box := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.9), Ui.GOLD, 22.0), 22, 4, 22, 6))
	left.add_child(code_box)
	var code_column := Ui.vbox(-6)
	code_box.add_child(code_column)
	var code_title := Ui.text("ODA KODU", Ui.TEXT_MIN, Ui.MUTED)
	code_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_column.add_child(code_title)
	_code = Ui.text("", 50, Ui.GOLD, true)
	_code.name = "Code"
	_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_code, 10, ButtonSkin.EDGE)
	code_column.add_child(_code)
	_code_note = Ui.text("", 18, Ui.MUTED, false, true)
	_code_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_code_note.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	left.add_child(_code_note)

	left.add_child(Ui.text("Mod", 22, Ui.CREAM, true, true))
	var modes := Ui.hbox(8)
	left.add_child(modes)
	for entry: Array in MODES:
		var team_size: int = entry[1]
		var button := Ui.button(entry[0], ButtonSkin.Role.NEUTRAL, 24)
		button.name = "RoomMode%d" % team_size
		button.custom_minimum_size = Vector2(0, 62)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: mode_pressed.emit(team_size))
		modes.add_child(button)
		_mode_buttons.append(button)
	_mode_text = Ui.text("", 22, Ui.MUTED, false, true)
	left.add_child(_mode_text)

	# Sağ: odadakiler ve kahraman seçimi.
	var right := Ui.vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_seats = GridContainer.new()
	_seats.columns = 2
	_seats.add_theme_constant_override(&"h_separation", 14)
	_seats.add_theme_constant_override(&"v_separation", 8)
	right.add_child(_seats)
	right.add_child(Ui.text("Kahramanın", 22, Ui.CREAM, true, true))
	var heroes := Ui.hbox(12)
	right.add_child(heroes)
	for hero in HeroCatalog.count():
		var button := Ui.button(HeroCatalog.name_of(hero), ButtonSkin.Role.NEUTRAL, 22, &"ui_toggle")
		button.name = "RoomHero%d" % hero
		button.icon = Ui.portrait(HeroCatalog.id_of(hero))
		button.expand_icon = true
		button.add_theme_constant_override(&"icon_max_width", int(HERO_BUTTON - 26))
		button.add_theme_constant_override(&"h_separation", 8)
		button.custom_minimum_size = Vector2(0, HERO_BUTTON)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.set_button_margins(button, Vector4(12, 6, 16, 6))
		button.pressed.connect(func() -> void: hero_pressed.emit(hero))
		heroes.add_child(button)
		_hero_buttons.append(button)

	# Alt: ipucu ve düğmeler.
	_hint = Ui.text("", 20, Ui.MUTED, false, true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_hint)
	_host_row = Ui.hbox(16)
	content.add_child(_host_row)
	_bots = Ui.button("Doldur ve başla", ButtonSkin.Role.NEUTRAL, 26)
	_bots.name = "StartWithBots"
	_bots.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_bots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bots.pressed.connect(func() -> void: start_pressed.emit(true))
	_host_row.add_child(_bots)
	_start = Ui.button("Başla", ButtonSkin.Role.PRIMARY, 30)
	_start.name = "Start"
	_start.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start.pressed.connect(func() -> void: start_pressed.emit(false))
	_host_row.add_child(_start)
	_waiting = Ui.text("Oda sahibi başlatınca oyun başlar", 24, Ui.CREAM, true, true)
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_waiting)


## Çarpı ya da karanlık alan: pencere kapanmaz, odadan çıkma istenir.
func close() -> void:
	if is_open():
		leave_pressed.emit()


## Odanın bölümü: odaya katılan istemci sunucudan eşitlenen değeri okur.
func _chapter_name() -> String:
	var hunt := HuntDirector.current
	var name_text := HuntChapters.display_name(hunt.chapter if hunt != null else Session.chapter)
	var tier := hunt.tier if hunt != null else Session.tier
	return name_text + ("  ·  " + DifficultyRules.display_name(tier) if tier > 0 else "")


## Pencereyi gerçekten kapatır (oyun başladı ya da oda kapandı).
func dismiss() -> void:
	super.close()


## Ekranı günceller. `seats`: her yuva için {"name", "hero", "local", "bot"}
## ya da boş yer için {}. `modes_allowed`: Av, 1v1, 2v2 seçilebilir mi.
## Her karede çağrılabilir.
func show_room(is_host: bool, code: String, duel: bool, team_size: int, seats: Array[Dictionary],
		can_start: bool, bots_would_join: bool, modes_allowed: Array[bool], my_hero: int) -> void:
	var hunt := HuntDirector.current
	if duel:
		set_title("Düello Odası  %dv%d" % [team_size, team_size])
	elif hunt != null and hunt.daily:
		set_title("Günün Avı Odası  ·  %s" % hunt.boss_name())
	elif hunt != null and hunt.tower:
		set_title("Kule Odası  ·  %s" % TowerRules.from_floor(hunt.tower_start))
	else:
		set_title("Av Odası  ·  %s" % _chapter_name())
	_code.text = code if code != "" else "----"
	if is_host:
		_code_note.text = "Arkadaşın lobide \"Arkadaşlarla oyna\"ya basıp bu kodu yazsın. Aynı Wi-Fi'da olmalısınız." \
				if code != "" else "Oda kodu için Wi-Fi'a bağlan ya da telefonunun kişisel erişim noktasını aç."
	else:
		_code_note.text = "Arkadaşlarını da bu koda çağırabilirsin."

	var current := team_size if duel else 0
	for i in _mode_buttons.size():
		var button := _mode_buttons[i]
		button.visible = is_host
		var chosen: bool = MODES[i][1] == current
		Ui.set_button_role(button, ButtonSkin.Role.PRIMARY if chosen else ButtonSkin.Role.QUIET)
		button.disabled = not chosen and not modes_allowed[i]
	_mode_text.visible = not is_host
	_mode_text.text = ("Dost Düellosu %dv%d" % [team_size, team_size]) if duel else "Av: 4 dalga, sonunda boss"

	for i in _hero_buttons.size():
		Ui.set_button_role(_hero_buttons[i], ButtonSkin.Role.PRIMARY if i == my_hero else ButtonSkin.Role.QUIET)
		# Kilitli kahraman odada seçilemez (Mavi Tüy ile Kahramanlar'dan açılır).
		_hero_buttons[i].disabled = not HeroUnlockRules.is_unlocked(Backend.progress, i)

	_draw_seats(duel, seats)

	var humans := 0
	for seat in seats:
		if not seat.is_empty() and not seat.get("bot", false):
			humans += 1
	_host_row.visible = is_host
	_waiting.visible = not is_host
	_start.disabled = not can_start
	_bots.disabled = not bots_would_join
	if not is_host:
		_hint.text = ""
	elif duel and not can_start:
		_hint.text = "Düello için bir arkadaş daha gerekir; ya da boş yerleri doldurup başla."
	elif humans <= 1:
		_hint.text = "Arkadaşını bekle ya da boş yerleri doldurup hemen başla."
	elif bots_would_join:
		_hint.text = "Başla: yalnızca odadakiler oynar.  Doldur ve başla: boş yerler dolar."
	else:
		_hint.text = "Herkes hazırsa başlat."
	_hint.visible = _hint.text != ""


func _draw_seats(duel: bool, seats: Array[Dictionary]) -> void:
	var key := "%s|%s" % [duel, str(seats)]
	if key == _seat_key:
		return
	_seat_key = key
	for child in _seats.get_children():
		child.queue_free()
	for i in seats.size():
		_seats.add_child(_seat_card(i, duel, seats[i]))


func _seat_card(slot: int, duel: bool, seat: Dictionary) -> Control:
	var ring := TEAM_COLORS[DuelRules.team_of_slot(slot)] if duel else Ui.player_color(slot)
	var card := Ui.hbox(10)
	card.custom_minimum_size = Vector2(SEAT_WIDTH, 0)
	var portrait := UiPortrait.new(PORTRAIT_SIZE, ring, 0.5, Ui.NAVY)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if seat.is_empty():
		card.add_child(_empty_seat())
	else:
		card.add_child(portrait)
	var words := Ui.vbox(-4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(words)
	var label := Ui.text("", 21, Ui.CREAM, true, true)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(SEAT_WIDTH - PORTRAIT_SIZE - 10, 0)
	words.add_child(label)
	if seat.is_empty():
		label.text = "Bekleniyor..."
		label.add_theme_color_override(&"font_color", Color(Ui.MUTED, 0.8))
	else:
		portrait.set_texture(Ui.portrait(HeroCatalog.id_of(int(seat["hero"]))))
		var seat_name := str(seat["name"])
		if seat_name == "":
			seat_name = "Oyuncu %d" % (slot + 1)
		label.text = seat_name + (" (sen)" if seat.get("local", false) else "")
	var tag_text := ""
	if duel:
		tag_text = "TAKIM %d" % (DuelRules.team_of_slot(slot) + 1)
	elif slot == 0:
		tag_text = "ODA SAHİBİ"
	if not seat.is_empty():
		var hero_name := HeroCatalog.name_of(int(seat["hero"]))
		tag_text = hero_name + ("  ·  " + tag_text if tag_text != "" else "")
	if tag_text != "":
		var tag := Ui.text(tag_text, 16, ring)
		words.add_child(tag)
	return card


## Boş koltuk: kesik çizgili halka ve ortasında artı (lobideki davet yeri gibi).
func _empty_seat() -> Control:
	var spot := Control.new()
	spot.custom_minimum_size = Vector2.ONE * PORTRAIT_SIZE
	spot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := WindowSkin.color("ink_soft")
	spot.draw.connect(func() -> void:
		var center := spot.size * 0.5
		var radius := PORTRAIT_SIZE * 0.5 - 3.0
		spot.draw_circle(center, radius, Color(ink, 0.08))
		for i in 16:
			var from := TAU * float(i) / 16.0
			spot.draw_arc(center, radius, from, from + TAU / 16.0 * 0.55, 6, Color(ink, 0.55), 3.0, true)
		spot.draw_line(center - Vector2(9, 0), center + Vector2(9, 0), Color(ink, 0.6), 3.5, true)
		spot.draw_line(center - Vector2(0, 9), center + Vector2(0, 9), Color(ink, 0.6), 3.5, true))
	return spot
