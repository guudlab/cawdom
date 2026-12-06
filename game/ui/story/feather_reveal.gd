class_name FeatherReveal
extends Control
## Taç Tüyü ödülü (sonuç ekranı): bir bölümün bossu ilk kez yenildiğinde
## ekran kararır, yeni tüy taç göstergesindeki yerine oturur ve Gak'ın (son
## bölümde Kuzgun'un) zafer kartı çıkar. Dokununca kapanır.
##
## Tüyün geldiğini sunucu bildirir (ödüldeki "feather"; bkz. RewardService).

signal closed()

const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")

var _meter: CrownMeter
var _title: Label
var _feather_name: Label
var _speaker: Label
var _body: Label
## Gösterilen bölüm (testler için; -1 kapalı).
var chapter: int = -1


func _init() -> void:
	name = "FeatherReveal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Ui.NIGHT, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			close())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame := Ui.panel(Ui.padded(Ui.dark_box(32.0, 0.96), 36, 24, 36, 24))
	frame.name = "Frame"
	center.add_child(frame)
	var column := Ui.vbox(16)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(column)

	_title = Ui.text("Taç Tüyü kazandın!", 50, Ui.GOLD_LIGHT, true)
	Ui.drop_shadow(_title)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_feather_name = Ui.text("", 28, Ui.CREAM, true)
	_feather_name.name = "FeatherName"
	_feather_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_feather_name)
	var meter_row := CenterContainer.new()
	meter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(meter_row)
	_meter = CrownMeter.new()
	_meter.feather_size = Vector2(18, 44)
	_meter.gap = 12.0
	meter_row.add_child(_meter)

	var card := Ui.panel(Ui.padded(Ui.cream_card(24.0), 18, 12, 24, 14))
	card.custom_minimum_size = Vector2(720, 0)
	column.add_child(card)
	var row := Ui.hbox(16)
	card.add_child(row)
	var crow := TextureRect.new()
	crow.texture = CROW
	crow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crow.custom_minimum_size = Vector2(110, 110)
	crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(crow)
	var text_column := Ui.vbox(0)
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text_column)
	_speaker = Ui.text("Gak", 24, Color("6a4fd8"), true)
	text_column.add_child(_speaker)
	_body = Ui.text("", 22, Ui.INK)
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(540, 0)
	text_column.add_child(_body)

	var hint := Ui.text("Devam etmek için dokun · Masal Defteri'nde yeni sayfa açıldı", 18, Ui.MUTED, false, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


## `chapter` bölümünün tüyünü gösterir; toplam tüy sayısı chapter + 1 olur.
func reveal(chapter_index: int) -> void:
	chapter = chapter_index
	_feather_name.text = "%s  ·  %s" % [StoryRules.feather_name(chapter_index),
		HuntChapters.display_name(chapter_index)]
	_feather_name.add_theme_color_override("font_color", StoryRules.feather_color(chapter_index).lightened(0.25))
	_meter.set_count(chapter_index + 1, chapter_index)
	var line := StoryRules.card(chapter_index, StoryRules.VICTORY)
	_speaker.text = str(line.get("speaker", "Gak"))
	_body.text = str(line.get("text", ""))
	StorySeen.mark(StoryRules.card_key(chapter_index, StoryRules.VICTORY))
	visible = true
	modulate.a = 1.0
	_meter.play_settle(0.7)
	Sfx.play(&"coin")


func close() -> void:
	if not visible:
		return
	visible = false
	chapter = -1
	closed.emit()
