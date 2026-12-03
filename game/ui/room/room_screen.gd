class_name RoomScreen
extends UiModal
## Bekleme odası ekranı: "Oda oluştur" ile açılan odada oyun başlamadan önce
## görünür. Büyük oda kodu, odaya katılanlar ve boş yerler, oda sahibi için
## "Başla" ve "Botlarla başla" düğmeleri.
##
## Yalnızca gösterir; kararı sunucudaki RoomGate verir. Karanlık alana ya da
## çarpıya dokunmak pencereyi kapatmaz, "odadan çık" isteği olur.

signal start_pressed(with_bots: bool)
signal leave_pressed()

const SEAT_WIDTH: float = 150.0
const PORTRAIT_SIZE: float = 78.0
## Takım renkleri (düello): bizim taraf ve karşı taraf.
const TEAM_COLORS: Array[Color] = [Ui.CYAN, Ui.RED]

var _code: Label
var _code_note: Label
var _seats: HBoxContainer
var _hint: Label
var _host_row: HBoxContainer
var _start: Button
var _bots: Button
var _waiting: Label
## Yuva kartlarının son çizildiği durum (her karede yeniden kurulmasın diye).
var _seat_key: String = ""


func _init() -> void:
	super._init("Oda", 900.0)
	name = "RoomScreen"

	content.add_theme_constant_override(&"separation", 10)
	var code_box := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.9), Ui.GOLD, 22.0), 26, 6, 26, 8))
	code_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(code_box)
	var code_column := Ui.vbox(-6)
	code_box.add_child(code_column)
	var code_title := Ui.text("ODA KODU", Ui.TEXT_MIN, Ui.MUTED)
	code_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_column.add_child(code_title)
	_code = Ui.text("", 54, Ui.GOLD, true)
	_code.name = "Code"
	_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_code, 10, ButtonSkin.EDGE)
	code_column.add_child(_code)

	_code_note = Ui.text("", 20, Ui.MUTED, false, true)
	_code_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_code_note)

	_seats = Ui.hbox(14)
	_seats.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_seats)

	_hint = Ui.text("", 20, Ui.MUTED, false, true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_hint)

	_host_row = Ui.hbox(16)
	content.add_child(_host_row)
	_bots = Ui.button("Botlarla başla", ButtonSkin.Role.POSITIVE, 26)
	_bots.name = "StartWithBots"
	_bots.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 6)
	_bots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bots.pressed.connect(func() -> void: start_pressed.emit(true))
	_host_row.add_child(_bots)
	_start = Ui.button("Başla", ButtonSkin.Role.PRIMARY, 30)
	_start.name = "Start"
	_start.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN + 6)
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


## Pencereyi gerçekten kapatır (oyun başladı ya da oda kapandı).
func dismiss() -> void:
	super.close()


## Ekranı günceller. `seats`: her yuva için {"name", "hero", "local", "bot"}
## ya da boş yer için {}. Her karede çağrılabilir.
func show_room(is_host: bool, code: String, duel: bool, team_size: int, seats: Array[Dictionary],
		can_start: bool, bots_would_join: bool) -> void:
	set_title(("Düello Odası  %dv%d" % [team_size, team_size]) if duel else "Av Odası  ·  Dikenli Koru")
	_code.text = code if code != "" else "----"
	if is_host:
		_code_note.text = "Arkadaşın lobide \"Arkadaşlarla oyna\"ya basıp bu kodu yazsın (aynı Wi-Fi'da olmalısınız)." \
				if code != "" else "Oda kodu için Wi-Fi'a bağlan ya da telefonunun kişisel erişim noktasını aç."
	else:
		_code_note.text = "Arkadaşlarını da bu koda çağırabilirsin."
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
		_hint.text = "Düello için bir arkadaş daha gerekir; ya da boş yerlere bot koy."
	elif humans <= 1:
		_hint.text = "Arkadaşını bekle ya da botlarla hemen başla."
	elif bots_would_join:
		_hint.text = "Başla: yalnızca odadakiler oynar.  Botlarla başla: boş yerlere bot gelir."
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
	var card := Ui.vbox(2)
	card.custom_minimum_size = Vector2(SEAT_WIDTH, 0)
	var portrait := UiPortrait.new(PORTRAIT_SIZE, ring if not seat.is_empty() else Color(Ui.MUTED, 0.5),
			0.5, Ui.NAVY if not seat.is_empty() else Color(Ui.NIGHT, 0.5))
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(portrait)
	var label := Ui.text("", 20, Ui.CREAM, true, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(SEAT_WIDTH, 0)
	card.add_child(label)
	if seat.is_empty():
		label.text = "Boş"
		label.add_theme_color_override(&"font_color", Color(Ui.MUTED, 0.7))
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
	if tag_text != "":
		var tag := Ui.text(tag_text, 16, ring)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(tag)
	return card
