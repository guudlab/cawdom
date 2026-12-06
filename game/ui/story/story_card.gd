class_name StoryCard
extends Control
## Gak'ın konuşma kartı: ekranın altında karga resmi, konuşanın adı ve iki üç
## satırlık metin. Dokununca ya da birkaç saniye sonra kapanır. Oyunu
## bekletmez; dokunmatik kontroller kartın altında çalışmaya devam eder.
##
## `follow_hunt` açıksa (av HUD'u) kart kendini avın durumuna göre gösterir:
## av başında bölümün "intro", boss gelirken "boss" kartı. Görülen kart bir
## daha çıkmaz (StorySeen). Zafer kartı sonuç ekranında, Taç Tüyü ile çıkar.

signal dismissed()

const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")
## Kart bu kadar saniye sonra kendiliğinden kapanır.
const SHOW_SECONDS: float = 9.0
const MAX_WIDTH: float = 680.0
## Kartın ortası ekran genişliğinin bu oranında: joystick ile sağdaki
## düğmelerin arasında kalsın.
const CENTER_X: float = 0.47
const BOTTOM_GAP: float = 28.0

var follow_hunt: bool = false

var _panel: PanelContainer
var _speaker: Label
var _body: Label
var _hint: Label
var _left: float = 0.0
var _queue: Array[Dictionary] = []
## Bu avda gösterilmiş anlar (aynı av içinde tekrar sorulmasın).
var _asked: Dictionary = {}
## Son gösterilen kartın anahtarı (testler için).
var last_key: String = ""


func _init(follow: bool = false) -> void:
	name = "StoryCard"
	follow_hunt = follow
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = Ui.panel(Ui.padded(Ui.cream_card(24.0), 18, 12, 24, 14))
	_panel.name = "Card"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
				or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			dismiss())
	add_child(_panel)
	var row := Ui.hbox(16)
	_panel.add_child(row)
	var crow := TextureRect.new()
	crow.texture = CROW
	crow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crow.custom_minimum_size = Vector2(92, 92)
	crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(crow)
	var column := Ui.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_speaker = Ui.text("Gak", 24, Color("6a4fd8"), true)
	_speaker.name = "Speaker"
	column.add_child(_speaker)
	_body = Ui.text("", 22, Ui.INK, false)
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(360, 0)
	column.add_child(_body)
	_hint = Ui.text("Dokun: geç", 16, Color("8a7aa8"), false, true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint)
	_panel.visible = false
	resized.connect(_layout)


## Kartı gösterir (sıradaki kart varsa arkasına eklenir).
func show_line(speaker: String, text: String, key: String = "") -> void:
	if text == "":
		return
	_queue.append({"speaker": speaker, "text": text, "key": key})
	if not _panel.visible:
		_next()


## Bölümün `moment` kartını, daha önce görülmediyse gösterir. Gösterdiyse true.
func show_moment(chapter: int, moment: String) -> bool:
	var key := StoryRules.card_key(chapter, moment)
	if StorySeen.has(key):
		return false
	var line := StoryRules.card(chapter, moment)
	if line.is_empty():
		return false
	StorySeen.mark(key)
	show_line(str(line.get("speaker", "Gak")), str(line.get("text", "")), key)
	return true


func is_showing() -> bool:
	return _panel.visible


func shown_text() -> String:
	return _body.text if _panel.visible else ""


func dismiss() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	dismissed.emit()
	_next()


func _next() -> void:
	if _queue.is_empty():
		return
	var line: Dictionary = _queue.pop_front()
	_speaker.text = str(line["speaker"])
	_body.text = str(line["text"])
	last_key = str(line["key"])
	_left = SHOW_SECONDS
	_panel.visible = true
	_layout()
	if not LocalProfile.reduce_effects:
		_panel.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(_panel, "modulate:a", 1.0, 0.18)


func _layout() -> void:
	var width := minf(MAX_WIDTH, size.x * 0.46)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel.size = Vector2(width, 0)
	_panel.reset_size()
	var bottom := SafeArea.bottom_margin(BOTTOM_GAP) if size.y > 0.0 else BOTTOM_GAP
	_panel.position = Vector2(size.x * CENTER_X - _panel.size.x * 0.5, size.y - _panel.size.y - bottom)


func _process(delta: float) -> void:
	if _panel.visible:
		_left -= delta
		if _left <= 0.0:
			dismiss()
	if follow_hunt:
		_follow_hunt()


## Av anlarını izler: av başı ve boss gelirken (kule, düello ve eğitimde yok).
func _follow_hunt() -> void:
	var hunt := HuntDirector.current
	if hunt == null or hunt.tower or LaunchOptions.training or DuelDirector.is_on():
		return
	if hunt.phase != HuntRules.Phase.INTERMISSION:
		if hunt.phase != HuntRules.Phase.FIGHT:
			# Av bitti ya da bekliyor: bir sonraki av yeni sayılır.
			_asked.clear()
		return
	var moment := ""
	if hunt.is_boss_wave() and not hunt.needs_advance():
		moment = StoryRules.BOSS
	elif hunt.wave == 0:
		moment = StoryRules.INTRO
	if moment == "":
		return
	var key := StoryRules.card_key(hunt.chapter, moment)
	if _asked.has(key):
		return
	_asked[key] = true
	show_moment(hunt.chapter, moment)
