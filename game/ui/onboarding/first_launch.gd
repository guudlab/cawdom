class_name FirstLaunch
extends Control
## İlk açılış akışı (Kaan, 2026-12-09; tasarım /mnt/project-files/giris-akisi/):
##   1. Giriş ekranı: "Hemen oyna" (misafir hesap, o da buluta kaydolur) ya da
##      "Giriş yap" (GUUDLAB ID: Apple / Google / e-posta). Arkasında gece
##      kampı sahnesi (CampStage; Kaan'ın seçimi, 2026-12-10).
##   2. Eğitim Avı: Bölüm 1'in kısa sürümü (iki dalga ve küçük boss), Gak'ın
##      adım adım öğreticisiyle. Bu pencere `tutorial_requested` der ve kapanır;
##      GameUi avı açar, av bitince akışı yeniden açar (Account.tutorial_done).
##   3. İlk Kuzgun Kapışı: 10 kişilik tekli kapışma (rakipler kolay). Bu
##      pencere `showdown_requested` der ve kapanır; maç bitince akış sürer
##      (Account.showdown_done).
##   4. Takma ad (gizli etiketle: Kaan#3447), sonra lobi.
##
## Hesabı olan oyuncu e-postayla girince adı zaten varsa doğrudan lobiye geçer.
## Akış bitince Account.onboarded kaydedilir ve bir daha gösterilmez.
## Açılış animasyonunun (StudioIntro) altında durur; o bitince görünür.

signal finished
## Giriş yapıldı ve Eğitim Avı daha oynanmadı: GameUi avı başlatır.
signal tutorial_requested
## Eğitim Avı bitti, ilk Kuzgun Kapışı daha oynanmadı: GameUi maçı başlatır.
signal showdown_requested

## Ekran görüntüsü aracı ve testler için: hiç gösterme.
static var skip: bool = false

const LOGO: Texture2D = preload("res://assets/brand/cawdom_logo_on_dark.png")
const BADGE: Texture2D = preload("res://assets/brand/guudlab/guudlab_badge.png")
const MONSTER: Texture2D = preload("res://assets/brand/guudlab/guudlab_monster.png")
## Giriş animasyonu (sahne başladıktan sonra, sn): logo ateş tutuşunca belirir,
## düğmeler ardından alttan yükselir.
const LOGO_AT: float = 2.3
const BUTTONS_AT: float = 2.9
const BUTTON_WIDTH: float = 400.0
const BUTTON_GAP: float = 40.0

static func wanted(mode: String, headless: bool) -> bool:
	if skip or headless or mode != LaunchArgs.MODE_MENU:
		return false
	return Account.needs_onboarding()


var _login: LoginModal
var _nickname: NicknameModal
var _guest_button: Button
var _login_button: Button
var _error: Label
var _busy: bool = false
var _camp: CampStage
var _entered: bool = false
## Giriş animasyonunda yükselen parçaların o anki aşağı kayması.
var _lifts: Dictionary = {}


func _init() -> void:
	name = "FirstLaunch"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_build()
	_layout()
	get_viewport().size_changed.connect(_layout)
	# Zaten giriş yapılmış (ör. Eğitim Avı'ndan dönüldü ya da uygulama akışın
	# ortasında kapandı): giriş ekranı atlanır, akış kaldığı yerden sürer.
	if Account.signed_in():
		_enter(true)
		_after_login.call_deferred()


func _process(_delta: float) -> void:
	if _entered:
		return
	# Açılış animasyonu (StudioIntro) üstteyken beklenir; o açılmaya başlayınca
	# ateş tutuşur.
	var intro := get_parent().get_node_or_null("StudioIntro") as Control
	if intro == null or intro.modulate.a < 1.0:
		_enter(false)


func _build() -> void:
	# Arkada gece kampı: ateş, üç kahraman, kargalar (bkz. CampStage).
	_camp = CampStage.new()
	add_child(_camp)

	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	var chip := PanelContainer.new()
	chip.name = "IdChip"
	chip.add_theme_stylebox_override("panel", Ui.padded(Ui.dark_box(14.0, 0.8), 10, 5, 14, 5))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_row := Ui.hbox(8)
	# Stüdyo rozeti: yeşil kare + yaratık (StudioIntro ile aynı katmanlar).
	var badge := TextureRect.new()
	badge.texture = BADGE
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_SCALE
	badge.custom_minimum_size = Vector2(26, 26)
	var monster := TextureRect.new()
	monster.texture = MONSTER
	monster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monster.stretch_mode = TextureRect.STRETCH_SCALE
	var unit := 26.0 / StudioIntro.BADGE_RECT.size.x
	monster.position = (StudioIntro.MONSTER_RECT.position - StudioIntro.BADGE_RECT.position) * unit
	monster.size = StudioIntro.MONSTER_RECT.size * unit
	badge.add_child(monster)
	chip_row.add_child(badge)
	chip_row.add_child(Ui.text("GUUDLAB ID", 19, Color.WHITE, true))
	chip.add_child(chip_row)
	add_child(chip)

	# Tek parlak düğme: misafir olarak hemen oyna. Giriş ikincildir (beyaz).
	_login_button = Ui.button("Giriş yap", ButtonSkin.Role.LIGHT, 30)
	_login_button.name = "LoginButton"
	_login_button.pressed.connect(_open_login)
	add_child(_login_button)
	_guest_button = Ui.button("Hemen oyna", ButtonSkin.Role.PRIMARY, 38)
	_guest_button.name = "GuestButton"
	_guest_button.pressed.connect(_play_as_guest)
	add_child(_guest_button)

	var error_box := PanelContainer.new()
	error_box.name = "ErrorBox"
	error_box.add_theme_stylebox_override("panel", Ui.padded(Ui.dark_box(14.0, 0.8), 16, 6, 16, 6))
	error_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	error_box.visible = false
	_error = Ui.text("", 21, Color.WHITE, false, true)
	_error.name = "Error"
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_box.add_child(_error)
	add_child(error_box)

	var footer := Ui.text(BuildInfo.label(), 17, Color(Color.WHITE, 0.6), false, true)
	footer.name = "Footer"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(footer)

	_login = LoginModal.new()
	_login.signed_in.connect(_after_login)
	add_child(_login)
	_nickname = NicknameModal.new()
	_nickname.saved.connect(_finish)
	add_child(_nickname)

	# Giriş animasyonu başlayana kadar logo ve düğmeler görünmez.
	for node in _front():
		node.modulate.a = 0.0


## Sahnenin önündeki parçalar: logo, iki düğme, çip.
func _front() -> Array[Control]:
	return [get_node("Logo") as Control, _login_button, _guest_button, get_node("IdChip") as Control]


func _layout() -> void:
	var screen := get_viewport_rect().size
	var bottom := screen.y - SafeArea.bottom_margin(30.0)
	var width := minf(BUTTON_WIDTH, (screen.x - SafeArea.left - SafeArea.right - BUTTON_GAP) * 0.5 - 20.0)
	var row_left := (screen.x - width * 2.0 - BUTTON_GAP) * 0.5
	_set_rect(_login_button, Rect2(row_left, bottom - 90.0, width, 84.0))
	_set_rect(_guest_button, Rect2(row_left + width + BUTTON_GAP, bottom - 96.0, width, 96.0))

	var chip := get_node("IdChip") as Control
	chip.reset_size()
	chip.position = Vector2(row_left + (width - chip.size.x) * 0.5, _login_button.position.y - chip.size.y - 6.0)
	var error_box := get_node("ErrorBox") as Control
	error_box.reset_size()
	error_box.position = Vector2((screen.x - error_box.size.x) * 0.5, chip.position.y - error_box.size.y - 10.0)

	var logo_size := Vector2(400.0, 190.0)
	_set_rect(get_node("Logo") as Control, Rect2(Vector2((screen.x - logo_size.x) * 0.5, SafeArea.top_margin(14.0)), logo_size))

	for node: Control in _lifts:
		node.position.y += float(_lifts[node])

	var footer := get_node("Footer") as Control
	footer.size = Vector2(400, 24)
	footer.position = Vector2(screen.x - SafeArea.extra().y - 420.0, screen.y - 30.0)


func _set_rect(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	node.pivot_offset = rect.size * 0.5


## Sahneyi başlatır. `quick`: giriş animasyonu olmadan (akışın ortasından dönüldü).
func _enter(quick: bool) -> void:
	_entered = true
	_camp.start(quick)
	var front := _front()
	if quick or LocalProfile.reduce_effects:
		for node in front:
			node.modulate.a = 1.0
		return
	var logo := front[0]
	logo.scale = Vector2.ONE * 0.7
	var pop := create_tween()
	pop.tween_interval(LOGO_AT)
	pop.tween_property(logo, "modulate:a", 1.0, 0.12)
	pop.parallel().tween_property(logo, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for index in range(1, front.size()):
		var node := front[index]
		var rise := create_tween()
		rise.tween_interval(BUTTONS_AT + (index - 1) * 0.1)
		rise.tween_property(node, "modulate:a", 1.0, 0.18)
		# Konum yerleşimindir; yükselme çizim kaymasıyla yapılır (ekran dönerse bozulmaz).
		rise.parallel().tween_method(_lift.bind(node), 70.0, 0.0, 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Ana düğme dikkat çeker: yavaş, küçük nefes.
	var breathe := create_tween()
	breathe.tween_interval(BUTTONS_AT + 0.8)
	breathe.tween_callback(func() -> void:
		var loop := create_tween().set_loops()
		loop.tween_property(_guest_button, "scale", Vector2.ONE * 1.035, 0.8).set_trans(Tween.TRANS_SINE)
		loop.tween_property(_guest_button, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE))


func _lift(offset: float, node: Control) -> void:
	_lifts[node] = offset
	_layout()


func _open_login() -> void:
	if _busy:
		return
	_login.open_for(false)


func _play_as_guest() -> void:
	if _busy:
		return
	_set_busy(true)
	ButtonLoader.start(_guest_button)
	var result: Dictionary = await Account.play_as_guest()
	ButtonLoader.stop(_guest_button)
	_set_busy(false)
	if not result["ok"]:
		_show_error(str(result["error"]))
		return
	_after_login()


func _after_login() -> void:
	# Adı olan (eski) hesap: doğrudan lobi.
	if Account.nickname != "" and not Account.tag_local:
		_finish()
		return
	# Yeni hesap: önce Eğitim Avı, sonra ilk Kuzgun Kapışı, sonra takma ad.
	if not Account.tutorial_done:
		tutorial_requested.emit()
		_leave()
		return
	if not Account.showdown_done:
		showdown_requested.emit()
		_leave()
		return
	_nickname.open_for(true)


## Oyuna geçerken: geçiş perdesi (ModeCurtain) üstte belirene kadar kalır,
## sonra silinir; böylece arada lobi görünmez.
func _leave() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().create_timer(ModeCurtain.FADE_IN + 0.1).timeout.connect(queue_free)


func _finish() -> void:
	Account.finish_onboarding()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.0 if LocalProfile.reduce_effects else 0.35)
	tween.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _set_busy(busy: bool) -> void:
	_busy = busy
	# Basılan düğme yükleniyor halkası gösterir; öbürü beklerken soluklaşır.
	_login_button.disabled = busy
	if busy:
		_show_error("")


func _show_error(message: String) -> void:
	_error.text = message
	(get_node("ErrorBox") as Control).visible = message != ""
	_layout()
