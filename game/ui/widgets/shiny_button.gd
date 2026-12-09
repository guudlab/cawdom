class_name ShinyButton
extends BaseButton
## Ekranın ana eylem düğmesi ("AVA ÇIK" gibi): büyük başlık ve altında küçük
## açıklama taşır. Gövdesi diğer düğmelerle aynı malzemeden çizilir (bkz.
## ButtonSkin); basılınca alt kenarına doğru çöker.

const ROLE: ButtonSkin.Role = ButtonSkin.Role.PRIMARY
## İçeriğin yan kenarlardan ve alttan (çerçeveden) uzak durduğu pay.
const EDGE_INSET: float = 12.0
const BOTTOM_INSET: float = 9.0

var title: String = "":
	set(value):
		title = value
		if _title != null:
			_title.text = value
			update_minimum_size()

var subtitle: String = "":
	set(value):
		subtitle = value
		if _subtitle != null:
			_subtitle.text = value
			_subtitle.visible = value != ""
			update_minimum_size()

## Başlığın solunda duran 3B simge (ör. "AVA ÇIK"ta kılıç); boşsa simge yoktur.
var art: Texture2D = null:
	set(value):
		art = value
		if _art == null and value != null:
			_art = TextureRect.new()
			_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_art)
			move_child(_art, _content.get_index())
		if _art != null:
			_art.texture = value
			_art.visible = value != null
		_layout()

var _content: VBoxContainer
var _art: TextureRect
var _title: Label
var _subtitle: Label


func _init(text: String = "", sub: String = "", title_size: int = 46) -> void:
	focus_mode = Control.FOCUS_NONE
	ButtonFace.attach(self, ROLE)

	_content = Ui.vbox(-13)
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


## En küçük boy, başlığın ve açıklamanın sığacağı kadardır; böylece kutular
## düğmeyi yazısından dar yapamaz ve yazı düğmenin dışına taşmaz.
func _get_minimum_size() -> Vector2:
	if _content == null:
		return Vector2.ZERO
	var art_room := 0.0
	if _art != null and _art.visible:
		art_room = maxf(size.y - ButtonSkin.DROP, 0.0) * 1.02 * 0.62
	return Vector2(_content.get_combined_minimum_size().x + art_room + 2.0 * EDGE_INSET, 0.0)


func _layout() -> void:
	var mode := get_draw_mode()
	var down := mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED
	var sunk := ButtonSkin.SINK if down else 0.0
	var face_height := size.y - ButtonSkin.DROP
	# Simge varsa sola yaslanır ve biraz taşar; başlık kalan yere ortalanır.
	var art_room := 0.0
	if _art != null and _art.visible:
		var side := face_height * 1.02
		_art.size = Vector2(side, side)
		_art.position = Vector2(6.0, (face_height - side) * 0.5 + sunk)
		_art.modulate.a = 0.7 if disabled else 1.0
		art_room = side * 0.62
	# Metal çerçeve yüzün altından ve yanlarından yer aldığı için içerik biraz
	# yukarıda ve içeride durur; açıklama satırı çerçeveye değmez.
	_content.position = Vector2(art_room + EDGE_INSET, sunk)
	_content.size = Vector2(size.x - art_room - 2.0 * EDGE_INSET, face_height - BOTTOM_INSET)
	_content.modulate.a = 0.7 if disabled else 1.0
