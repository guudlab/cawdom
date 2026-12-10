class_name FirstLaunch
extends Control
## İlk açılış akışı (Kaan, 2026-12-09; tasarım /mnt/project-files/giris-akisi/):
##   1. Giriş ekranı: "Giriş" (GUUDLAB ID: Apple / Google / e-posta) ya da
##      "Giriş yapmadan oyna" (misafir hesap, o da buluta kaydolur).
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

const HEROES: Array[String] = ["hero_archer_full", "hero_knight_full", "hero_mage_full"]
const LOGO: Texture2D = preload("res://assets/brand/cawdom_logo_on_dark.png")
const BADGE: Texture2D = preload("res://assets/brand/guudlab/guudlab_badge.png")
const MONSTER: Texture2D = preload("res://assets/brand/guudlab/guudlab_monster.png")
const BLUR_SHADER: String = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float radius = 9.0;
uniform vec4 tint : source_color = vec4(0.12, 0.06, 0.28, 0.55);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radius;
	vec3 sum = vec3(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			sum += texture(screen_texture, SCREEN_UV + vec2(float(x), float(y)) * px).rgb;
		}
	}
	vec3 blurred = sum / 25.0;
	// Kenarlara doğru koyulaşan mor kararma: kahramanlar ve düğmeler öne çıkar.
	float edge = smoothstep(0.25, 0.95, length((UV - vec2(0.5, 0.55)) * vec2(1.2, 1.6)));
	vec3 shaded = mix(blurred, tint.rgb, tint.a + edge * 0.3);
	COLOR = vec4(shaded, 1.0);
}
"""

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
		_after_login.call_deferred()


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = BLUR_SHADER
	var blur := ShaderMaterial.new()
	blur.shader = shader
	backdrop.material = blur
	add_child(backdrop)

	var heroes := Control.new()
	heroes.name = "Heroes"
	heroes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heroes)
	for hero_name in HEROES:
		var art := TextureRect.new()
		art.name = hero_name
		art.texture = Ui.portrait(hero_name)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heroes.add_child(art)
	# Ortadaki (şövalye) önde dursun.
	heroes.move_child(heroes.get_child(1), 2)

	var logo := TextureRect.new()
	logo.name = "Logo"
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)

	var chip := PanelContainer.new()
	chip.name = "IdChip"
	chip.add_theme_stylebox_override("panel", Ui.padded(Ui.dark_box(16.0, 0.8), 14, 6, 18, 6))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_row := Ui.hbox(10)
	# Stüdyo rozeti: yeşil kare + yaratık (StudioIntro ile aynı katmanlar).
	var badge := TextureRect.new()
	badge.texture = BADGE
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_SCALE
	badge.custom_minimum_size = Vector2(36, 36)
	var monster := TextureRect.new()
	monster.texture = MONSTER
	monster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monster.stretch_mode = TextureRect.STRETCH_SCALE
	var unit := 36.0 / StudioIntro.BADGE_RECT.size.x
	monster.position = (StudioIntro.MONSTER_RECT.position - StudioIntro.BADGE_RECT.position) * unit
	monster.size = StudioIntro.MONSTER_RECT.size * unit
	badge.add_child(monster)
	chip_row.add_child(badge)
	chip_row.add_child(Ui.text("GUUDLAB ID", 24, Color.WHITE, true))
	chip.add_child(chip_row)
	add_child(chip)

	_login_button = Ui.button("Giriş", ButtonSkin.Role.NEUTRAL, 38)
	_login_button.name = "LoginButton"
	_login_button.pressed.connect(_open_login)
	add_child(_login_button)
	_guest_button = Ui.button("Giriş yapmadan oyna", ButtonSkin.Role.PRIMARY, 34)
	_guest_button.name = "GuestButton"
	_guest_button.pressed.connect(_play_as_guest)
	add_child(_guest_button)

	_error = Ui.text("", 21, Color.WHITE, false, true)
	_error.name = "Error"
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_error, 6, Ui.NIGHT)
	_error.visible = false
	add_child(_error)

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


func _layout() -> void:
	var screen := get_viewport_rect().size
	var left := SafeArea.left
	var bottom := screen.y - SafeArea.bottom_margin(30.0)
	var button_size := Vector2(minf(420.0, (screen.x - 120.0) * 0.5 - 20.0), 96.0)
	var gap := 44.0
	var row_left := (screen.x - button_size.x * 2.0 - gap) * 0.5
	_login_button.position = Vector2(row_left, bottom - button_size.y)
	_login_button.size = button_size
	_guest_button.position = Vector2(row_left + button_size.x + gap, bottom - button_size.y)
	_guest_button.size = button_size

	var chip := get_node("IdChip") as Control
	chip.reset_size()
	chip.position = Vector2((screen.x - chip.size.x) * 0.5, _login_button.position.y - chip.size.y - 18.0)
	_error.position = Vector2(0, chip.position.y - 40.0)
	_error.size = Vector2(screen.x, 34.0)

	var logo := get_node("Logo") as Control
	logo.position = Vector2(left, SafeArea.top_margin(22.0))
	logo.size = Vector2(250, 160)

	# Kahramanlar: ortada, düğmelerin üstünde; şövalye biraz büyük ve önde.
	var heroes_bottom := chip.position.y + 26.0
	var side := clampf(heroes_bottom - 40.0, 300.0, 470.0)
	var center_x := screen.x * 0.5
	var spots := {"hero_archer_full": Vector2(-side * 0.55, 0.92), "hero_knight_full": Vector2(0.0, 1.0),
		"hero_mage_full": Vector2(side * 0.55, 0.92)}
	for hero_name: String in spots:
		var art := get_node("Heroes/" + hero_name) as Control
		var spot: Vector2 = spots[hero_name]
		var art_side := side * spot.y
		art.size = Vector2(art_side, art_side)
		art.position = Vector2(center_x + spot.x - art_side * 0.5, heroes_bottom - art_side)

	var footer := get_node("Footer") as Control
	footer.size = Vector2(400, 24)
	footer.position = Vector2(screen.x - SafeArea.extra().y - 420.0, screen.y - 30.0)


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
	_error.visible = message != ""
