class_name NicknameModal
extends UiModal
## Takma ad penceresi: "Sana ne diyelim, varis?". Ad herkese görünür ve
## benzersiz değildir; sunucu her oyuncuya gizli bir etiket verir (Kaan#3447),
## etiket yalnızca profilde görünür. Zar düğmesi rastgele bir ad yazar.
##
## İlk açılışta kapatılamaz ve "Krallığa gir" der; ayarlardan açılınca ("Adı
## değiştir") kapatılabilir ve "Kaydet" der. İlk değişiklik ücretsizdir.

signal saved

const WIDTH: float = 660.0
const CROW: Texture2D = preload("res://assets/ui/pets/crow_kara.png")

var _edit: LineEdit
var _hint: Label
var _error: Label
var _confirm: Button
var _busy: bool = false


func _init() -> void:
	super._init("Takma ad", WIDTH, "heroes")
	name = "NicknameModal"

	var crow := TextureRect.new()
	crow.texture = CROW
	crow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crow.custom_minimum_size = Vector2(0, 86)
	content.add_child(crow)
	hide_while_typing(crow)

	var title := Ui.text("Sana ne diyelim, varis?", 36, Ui.CREAM, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var note := Ui.text("Bu ad oyunda herkese görünür. Başkası da aynı adı alabilir.", 20, Ui.MUTED, false, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(note)
	hide_while_typing(note)

	var row := Ui.hbox(12)
	_edit = Ui.line_edit("Adını yaz")
	_edit.name = "Nickname"
	_edit.max_length = NicknameRules.MAX_LENGTH
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.add_theme_font_size_override("font_size", 32)
	_edit.text_changed.connect(func(_text: String) -> void: _refresh_hint())
	_edit.text_submitted.connect(func(_text: String) -> void: _submit())
	row.add_child(_edit)
	var dice := Ui.icon_button("spin", ButtonSkin.Role.NEUTRAL)
	dice.name = "Dice"
	dice.tooltip_text = "Rastgele ad"
	dice.pressed.connect(func() -> void:
		_edit.text = NicknameRules.random_name()
		_refresh_hint())
	row.add_child(dice)
	content.add_child(row)

	_hint = Ui.text("", 20, Ui.GOLD, false, true)
	_hint.name = "TagHint"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_hint)
	hide_while_typing(_hint)

	_error = Ui.text("", 20, Ui.RED, false, true)
	_error.name = "Error"
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	content.add_child(_error)

	_confirm = Ui.button("Krallığa gir", ButtonSkin.Role.PRIMARY, 32)
	_confirm.name = "SaveName"
	_confirm.custom_minimum_size = Vector2(360, 92)
	_confirm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm.pressed.connect(_submit)
	content.add_child(_confirm)


## `first_time`: ilk açılış (kapatılamaz). Değilse ayarlardan ad değiştirme.
func open_for(first_time: bool) -> void:
	set_dismissable(not first_time)
	set_title("Takma ad" if first_time else "Adı değiştir")
	_confirm.text = "Krallığa gir" if first_time else "Kaydet"
	_confirm.name = "ConfirmName" if first_time else "SaveName"
	var current: String = Account.nickname if Account.nickname != "" else LocalProfile.player_name
	_edit.text = current if current != "" else (NicknameRules.random_name() if first_time else "")
	_set_error("")
	_refresh_hint()
	open()


func _refresh_hint() -> void:
	var name_now := NicknameRules.clean(_edit.text)
	if Account.tag > 0 and not Account.tag_local and name_now != "":
		_hint.text = "Profilinde %s#%d yazar. Etiket yalnızca profilinde görünür; arkadaşın seni bununla bulur." % [name_now, Account.tag]
	else:
		_hint.text = "Sana bir de gizli etiket veririz (ör. #3447). Yalnızca profilinde görünür; arkadaşın seni bununla bulur."


func _submit() -> void:
	if _busy:
		return
	_busy = true
	ButtonLoader.start(_confirm)
	_set_error("")
	var result: Dictionary = await Account.set_nickname(_edit.text)
	_busy = false
	ButtonLoader.stop(_confirm)
	if not result["ok"]:
		_set_error(str(result["error"]))
		return
	close()
	saved.emit()


func _set_error(message: String) -> void:
	_error.text = message
	_error.visible = message != ""
