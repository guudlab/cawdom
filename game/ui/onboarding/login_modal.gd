class_name LoginModal
extends UiModal
## "GUUDLAB ID ile giriş" penceresi: Apple, Google ve e-posta. E-postada şifre
## yoktur; adrese 6 haneli kod gider, oyuncu onu yazar.
##
## Misafir hesap açıkken açılırsa ("Hesabı bağla") e-posta o hesaba bağlanır ve
## ilerleme korunur (bkz. Account.send_email_code).
##
## Apple girişi ücretli Apple geliştirici hesabı ve imzalı uygulama ister;
## Google girişi Google Cloud'da bir OAuth istemcisi ister. İkisi de şimdilik
## kapalı görünür (Faz: giriş 4. parça).

signal signed_in

const WIDTH: float = 640.0

var _pages: Array[Control] = []
var _subtitle: Label
var _email_edit: LineEdit
var _code_edit: LineEdit
var _code_note: Label
var _error: Label
var _send_button: Button
var _verify_button: Button
var _busy: bool = false


func _init() -> void:
	super._init("GUUDLAB ID ile giriş", WIDTH, "shield")
	name = "LoginModal"

	_subtitle = Ui.text("İlerlemen buluta kaydolur, telefon değişse de kaybolmaz.", 21, Ui.MUTED, false, true)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_subtitle)
	hide_while_typing(_subtitle)

	_pages.append(_build_choices())
	_pages.append(_build_email())
	_pages.append(_build_code())
	for page in _pages:
		content.add_child(page)

	_error = Ui.text("", 20, Ui.RED, false, true)
	_error.name = "Error"
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	content.add_child(_error)
	_show_page(0)


## Pencereyi seçeneklerle açar. `linking`: misafir hesaba bağlama metni.
func open_for(linking: bool) -> void:
	set_title("Hesabını bağla" if linking else "GUUDLAB ID ile giriş")
	_subtitle.text = ("Misafir hesabın e-postana bağlanır, ilerlemen aynen kalır." if linking
			else "İlerlemen buluta kaydolur, telefon değişse de kaybolmaz.")
	_show_page(0)
	open()


func _build_choices() -> Control:
	var page := Ui.vbox(14)
	page.name = "Choices"
	var apple := _choice("Apple ile giriş yap", "AppleLogin")
	apple.disabled = true
	page.add_child(apple)
	var google := _choice("Google ile giriş yap", "GoogleLogin")
	google.disabled = true
	page.add_child(google)
	var mail := _choice("E-posta ile giriş yap", "EmailLogin", ButtonSkin.Role.PRIMARY)
	mail.pressed.connect(func() -> void: _show_page(1))
	page.add_child(mail)
	var note := Ui.text("Apple ve Google girişi yakında. E-postada şifre yok: 6 haneli kod gelir.",
			18, Ui.MUTED, false, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(note)
	return page


func _build_email() -> Control:
	var page := Ui.vbox(12)
	page.name = "EmailPage"
	page.add_child(Ui.text("E-posta adresin", 21, Ui.GOLD))
	_email_edit = Ui.line_edit("ornek@eposta.com")
	_email_edit.name = "Email"
	_email_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	_email_edit.text_submitted.connect(func(_text: String) -> void: _send_code())
	page.add_child(_email_edit)
	var row := Ui.hbox(12)
	var back := Ui.button("Geri", ButtonSkin.Role.NEUTRAL, 24)
	back.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	back.pressed.connect(func() -> void: _show_page(0))
	row.add_child(back)
	_send_button = Ui.button("Kod gönder", ButtonSkin.Role.PRIMARY, 26)
	_send_button.name = "SendCode"
	_send_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_send_button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_send_button.pressed.connect(func() -> void: _send_code(_send_button))
	row.add_child(_send_button)
	page.add_child(row)
	return page


func _build_code() -> Control:
	var page := Ui.vbox(12)
	page.name = "CodePage"
	_code_note = Ui.text("", 21, Ui.GOLD)
	_code_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_code_note)
	_code_edit = Ui.line_edit("6 haneli kod")
	_code_edit.name = "Code"
	_code_edit.max_length = 10
	_code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.text_submitted.connect(func(_text: String) -> void: _verify())
	page.add_child(_code_edit)
	var row := Ui.hbox(12)
	var again := Ui.button("Tekrar gönder", ButtonSkin.Role.NEUTRAL, 22)
	again.custom_minimum_size = Vector2(210, Ui.TOUCH_MIN)
	again.pressed.connect(func() -> void: _send_code(again))
	row.add_child(again)
	_verify_button = Ui.button("Giriş yap", ButtonSkin.Role.PRIMARY, 26)
	_verify_button.name = "Verify"
	_verify_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verify_button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_verify_button.pressed.connect(_verify)
	row.add_child(_verify_button)
	page.add_child(row)
	return page


func _choice(label: String, node_name: String, role: ButtonSkin.Role = ButtonSkin.Role.NEUTRAL) -> Button:
	var made := Ui.button(label, role, 26)
	made.name = node_name
	made.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	return made


func _show_page(index: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == index
	_set_error("")
	if index == 1:
		_email_edit.grab_focus.call_deferred()
	elif index == 2:
		_code_edit.text = ""
		_code_edit.grab_focus.call_deferred()


func _send_code(pressed: Button = null) -> void:
	if _busy:
		return
	_set_busy(true)
	ButtonLoader.start(pressed if pressed != null else _send_button)
	var address := _email_edit.text
	var result: Dictionary = await Account.send_email_code(address)
	ButtonLoader.stop(pressed if pressed != null else _send_button)
	_set_busy(false)
	if not result["ok"]:
		_set_error(_message(result))
		return
	_code_note.text = "%s adresine kod gönderdik. Gelen kutunu (ve spam klasörünü) kontrol et." % address.strip_edges()
	_show_page(2)


func _verify() -> void:
	if _busy:
		return
	_set_busy(true)
	ButtonLoader.start(_verify_button)
	var result: Dictionary = await Account.verify_email_code(_email_edit.text, _code_edit.text)
	ButtonLoader.stop(_verify_button)
	_set_busy(false)
	if not result["ok"]:
		_set_error(_message(result))
		return
	close()
	signed_in.emit()


func _set_busy(busy: bool) -> void:
	# Düğmeler devre dışı gibi solmaz: basılanın içinde yükleniyor halkası
	# döner (ButtonLoader), _busy de ikinci basışı engeller.
	_busy = busy
	if busy:
		_set_error("")


func _set_error(message: String) -> void:
	_error.text = message
	_error.visible = message != ""


## Supabase hata kodlarının Türkçe karşılığı.
static func _message(result: Dictionary) -> String:
	match str(result.get("code", "")):
		"otp_expired", "invalid_credentials":
			return "Kod yanlış ya da süresi dolmuş"
		"over_email_send_rate_limit", "over_request_rate_limit":
			return "Çok sık denendi, biraz bekleyip tekrar dene"
		"email_exists", "email_address_not_authorized":
			return "Bu e-posta başka bir hesapta kayıtlı"
		"validation_failed", "email_address_invalid":
			return "E-posta adresi geçersiz görünüyor"
	return str(result.get("error", "Bir şeyler ters gitti"))
