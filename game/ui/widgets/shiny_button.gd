class_name ShinyButton
extends BaseButton
## Ekranın ana eylem düğmesi ("AVA ÇIK" gibi): büyük başlık ve altında küçük
## açıklama taşır. Gövdesi diğer düğmelerle aynı malzemeden çizilir (bkz.
## ButtonSkin); basılınca alt kenarına doğru çöker.

const ROLE: ButtonSkin.Role = ButtonSkin.Role.PRIMARY

var title: String = "":
	set(value):
		title = value
		if _title != null:
			_title.text = value

var subtitle: String = "":
	set(value):
		subtitle = value
		if _subtitle != null:
			_subtitle.text = value
			_subtitle.visible = value != ""

var _content: VBoxContainer
var _title: Label
var _subtitle: Label


func _init(text: String = "", sub: String = "", title_size: int = 46) -> void:
	focus_mode = Control.FOCUS_NONE
	ButtonFace.attach(self, ROLE)

	_content = Ui.vbox(-8)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_content)
	_title = Ui.text(text, title_size, ButtonSkin.text_color(ROLE), true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_title, ButtonSkin.TEXT_OUTLINE + 3, ButtonSkin.text_outline_color(ROLE))
	_content.add_child(_title)
	# Açıklama, açık renkli yüzün üstünde okunsun diye koyu tonda yazılır.
	_subtitle = Ui.text(sub, Ui.TEXT_MIN, ButtonSkin.text_outline_color(ROLE))
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_subtitle)
	title = text
	subtitle = sub
	resized.connect(_layout)
	draw.connect(_layout)
	button_down.connect(_layout)
	button_up.connect(_layout)
	# Zaten alt kenarına doğru çöktüğü için ölçeği az oynar.
	PressFeel.attach(self, &"ui_confirm", 0.97)
	_layout()


func _layout() -> void:
	var mode := get_draw_mode()
	var down := mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED
	_content.position = Vector2(0.0, ButtonSkin.SINK if down else 0.0)
	_content.size = Vector2(size.x, size.y - ButtonSkin.DROP)
	_content.modulate.a = 0.7 if disabled else 1.0
