class_name TutorialCoach
extends Control
## İlk av öğreticisi: Gak beş adımda yürümeyi, saldırmayı, atılmayı, yeteneği
## ve düşen arkadaşı kaldırmayı anlatır. Her adım oyuncu o şeyi yapınca geçer
## (yerel oyuncunun eşitlenen durumuna bakılır: konum, son saldırı, atılma ve
## yetenek tick'i). Avı bekletmez ve sunucuya hiçbir şey göndermez.
##
## Yalnızca ilk bölümde, Normal kademede, kulede ve düelloda değilken ve daha
## önce bitirilmediyse çıkar; "Atla" ya da son adım bir daha göstermez
## (LocalProfile.tutorial_done). `--tutorial` argümanı her seferinde gösterir
## (ekran görüntüsü ve deneme için).

## Adımlar: Gak'ın sözü, ipucu, vurgulanan düğme.
const STEPS: Array[Dictionary] = [
	{"id": "move", "title": "Gak! Önce yürümeyi öğrenelim, varis.",
		"hint": "Sol alttaki çubuğu sürükle ve biraz yürü.", "target": "stick"},
	{"id": "attack", "title": "Şimdi vur! Dikenler beklemez.",
		"hint": "SALDIR'a dokun: en yakın düşmana kendiliğinden nişan alır. Sürüklersen yönü sen seçersin.",
		"target": "attack"},
	{"id": "dash", "title": "Sıkışırsan atıl, gak!",
		"hint": "ATIL düğmesi seni bir anda ileri fırlatır ve vuruşlardan kaçırır.", "target": "dash"},
	{"id": "skill", "title": "Yeteneğin hazır: göster kendini!",
		"hint": "Üstteki yetenek düğmesine dokun. Kullanınca bir süre dolması gerekir.", "target": "skill"},
	{"id": "revive", "title": "Bir arkadaşın düşerse onu bırakma.",
		"hint": "Yanına git ve bekle: halka dolunca ayağa kalkar. Hadi, Dikenli Koru seni bekliyor!",
		"target": ""},
]
const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")
## Yürüme adımı bu kadar metre yürüyünce biter.
const MOVE_METERS: float = 3.0
## Son (bilgi) adımı bu kadar saniye sonra kendiliğinden kapanır.
const LAST_SECONDS: float = 8.0
const CARD_WIDTH: float = 560.0

var touch_controls: TouchControls

var _step: int = -1
var _finished: bool = false
var _start_position: Vector3 = Vector3.ZERO
var _marks: Dictionary = {}
var _time: float = 0.0
var _step_time: float = 0.0
var _card: PanelContainer
var _head: Label
var _title: Label
var _hint: Label
var _dots: Array[ColorRect] = []
var _ring: Control


func _init() -> void:
	name = "TutorialCoach"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_ring = Control.new()
	_ring.name = "Highlight"
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)

	_card = Ui.panel(Ui.padded(Ui.cream_card(24.0), 16, 12, 22, 14))
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var row := Ui.hbox(14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	var crow := TextureRect.new()
	crow.texture = CROW
	crow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crow.custom_minimum_size = Vector2(84, 84)
	crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(crow)
	var column := Ui.vbox(2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	_head = Ui.text("", 17, Ui.GOLD_DARK, true)
	column.add_child(_head)
	_title = Ui.text("", 24, Ui.INK, true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_hint = Ui.text("", 17, Color("6e6590"), false, true)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_hint)
	var foot := Ui.hbox(6)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(foot)
	for i in STEPS.size():
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(34, 7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(dot)
		_dots.append(dot)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(gap)
	var skip := Button.new()
	skip.name = "TutorialSkip"
	skip.text = "Atla ›"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	Ui.style_label(skip, 18, Color("6e6590"), true)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		skip.add_theme_color_override(color_name, Color("6e6590"))
	skip.pressed.connect(finish)
	foot.add_child(skip)


## Bu av için öğretici gösterilmeli mi?
static func wanted(hunt: HuntDirector) -> bool:
	if hunt == null or hunt.tower or DuelDirector.is_on():
		return false
	if OS.get_cmdline_user_args().has("--tutorial"):
		return true
	return not LocalProfile.tutorial_done and hunt.chapter == 0 and hunt.tier == DifficultyRules.NORMAL


## Her kare GameUi çağırır. `story_busy`: Gak'ın hikâye kartı ya da lütuf
## seçimi açık (öğretici o sırada gizlenir, sonra kaldığı adımdan sürer).
func update(delta: float, local: Player, hunt: HuntDirector, playing: bool, story_busy: bool) -> void:
	if _finished or local == null or not playing or not wanted(hunt):
		visible = false
		return
	if story_busy:
		visible = false
		return
	if _step < 0:
		_begin(0, local)
	visible = true
	_time += delta
	_step_time += delta
	if _done(STEPS[_step]["id"], local):
		Sfx.play(&"ui_tap")
		if _step + 1 >= STEPS.size():
			finish()
			return
		_begin(_step + 1, local)
	_layout()
	_ring.queue_redraw()


## Öğreticiyi kapatır ve bir daha göstermez.
func finish() -> void:
	_finished = true
	visible = false
	if not LocalProfile.tutorial_done:
		LocalProfile.tutorial_done = true
		LocalProfile.save()


## Şu anki adımın kimliği (testler için; "" bitti ya da başlamadı).
func current_step() -> String:
	return "" if _step < 0 or _finished else str(STEPS[_step]["id"])


func _begin(index: int, local: Player) -> void:
	_step = index
	_step_time = 0.0
	_start_position = local.position
	_marks = {"attack": local.last_attack_tick, "dash": local.dodge_tick, "skill": local.last_skill_tick}
	var step: Dictionary = STEPS[index]
	_head.text = "GAK  ·  %d / %d" % [index + 1, STEPS.size()]
	_title.text = str(step["title"])
	_hint.text = str(step["hint"])
	for i in _dots.size():
		_dots[i].color = Ui.GOLD if i <= index else Color("e2d2a8")


func _done(id: String, local: Player) -> bool:
	match id:
		"move":
			var moved := local.position - _start_position
			return Vector2(moved.x, moved.z).length() >= MOVE_METERS
		"attack":
			return local.last_attack_tick != int(_marks["attack"])
		"dash":
			return local.dodge_tick != int(_marks["dash"])
		"skill":
			return local.last_skill_tick != int(_marks["skill"])
		"revive":
			return _step_time >= LAST_SECONDS
	return true


func _layout() -> void:
	var width := minf(CARD_WIDTH, size.x * 0.46)
	_card.custom_minimum_size = Vector2(width, 0)
	_card.reset_size()
	_card.position = Vector2(size.x * 0.47 - _card.size.x * 0.5,
			size.y - SafeArea.bottom_margin(22.0) - _card.size.y)


## Vurgulanan düğmenin çevresinde nabız gibi atan altın halka.
func _draw_ring() -> void:
	if _step < 0 or touch_controls == null or not touch_controls.visible:
		return
	var target := str(STEPS[_step]["target"])
	var center := Vector2.ZERO
	var radius := 0.0
	match target:
		"stick":
			center = touch_controls.stick_rest()
			radius = TouchControls.JOYSTICK_RADIUS
		"attack":
			center = touch_controls.attack_center()
			radius = TouchControls.ATTACK_RADIUS
		"dash":
			center = touch_controls.dodge_center()
			radius = TouchControls.DODGE_RADIUS
		"skill":
			center = touch_controls.skill_center()
			radius = TouchControls.SKILL_RADIUS
		_:
			return
	center = touch_controls.get_global_transform() * center - get_global_transform().origin
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var grow := 10.0 + 8.0 * pulse
	_ring.draw_arc(center, radius + grow, 0.0, TAU, 64, Color(Ui.GOLD_LIGHT, 0.95), 7.0, true)
	_ring.draw_arc(center, radius + grow + 10.0, 0.0, TAU, 64, Color(Ui.GOLD_LIGHT, 0.35 * (1.0 - pulse)), 5.0, true)
