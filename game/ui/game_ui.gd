class_name GameUi
extends CanvasLayer
## Arayüzün kökü: lobi, oyun içi HUD, av sonucu ve oyun içi menü arasındaki
## geçişi yönetir; oturumu (Session) lobiden gelen isteklerle başlatır.
##
## Ekranların kendisi ayrı sınıflardadır (LobbyScreen, GameHud, WorldOverlay,
## ResultsScreen). Bu sınıf yalnızca hangisinin görüneceğine karar verir ve
## onlara veri taşır; oyun kuralı içermez.

const STATUS_SECONDS: float = 7.0
## Güvenli alanın yeniden okunma aralığı. Telefon ters yatay konuma dönünce
## pencere boyutu değişmez ama çentik öbür kenara geçer; bunu yakalar.
const SAFE_AREA_CHECK_SECONDS: float = 0.5
## Oda kodu (cihazın Wi-Fi adresi) bu sıklıkla yeniden okunur.
const ROOM_CODE_REFRESH_SECONDS: float = 3.0
## Zaferde sonuç ekranı, boss zafer bandı (BossCallout) görünsün diye bu kadar bekler.
const RESULTS_AFTER_VICTORY_SECONDS: float = 2.4
const STATS_BOTTOM: float = 6.0
## Lobi ile av arasında geçerken ekranın karanlıktan açılma süresi.
const SCREEN_FADE_SECONDS: float = 0.32

@export var metrics: NetMetrics
@export var admission: PlayerAdmission
@export var roster: PlayerRoster
@export var hunt: HuntDirector
@export var rewards: RewardService
@export var summary: HuntSummary
@export var lobby_stage: LobbyStage
@export var arena_camera: Camera3D
@export var arena_light: DirectionalLight3D

@onready var touch_controls: TouchControls = $TouchControls

var _vignette: TextureRect
var _overlay: WorldOverlay
var _coach: TutorialCoach
## İlk açılışın Eğitim Avı bu cihazda sürüyor (bitince akış takma adla sürer).
var _tutorial_running: bool = false
## İlk açılıştaki ilk Kuzgun Kapışı sürüyor (bitince akış takma ada geçer).
var _first_showdown_running: bool = false
## İlk açılışta giriş ekranından oyuna geçiş perdesi (lobi arada görünmez).
var _curtain: ModeCurtain = null
var _hud: GameHud
var _lobby: LobbyScreen
var _results: ResultsScreen
var _room: RoomScreen
var _menu: UiModal
var _menu_info: Label
var _menu_code_box: PanelContainer
var _menu_code: Label
var _confirm: UiModal
var _confirm_info: Label
var _confirm_leave: Button
var _menu_leave: Button
var _server_panel: PanelContainer
var _server_info: Label
var _stats: Label
var _fps := FpsMeter.new()
var _fade: ColorRect
var _fade_tween: Tween
## Açılış (stüdyo logosu) sürerken dolu; bitince kendini siler.
var _intro: StudioIntro
var _watch: CombatWatch
var _feedback: CombatFeedback
var _fx: FxDirector

var _in_game: bool = false
## Isınmanın (RenderWarmup) en son hangi bölüm için yapıldığı; -2 = henüz yapılmadı.
var _warmed_chapter: int = -2
var _status_left: float = 0.0
var _safe_area_check_left: float = 0.0
var _room_codes: PackedStringArray = PackedStringArray()
var _room_codes_left: float = 0.0
## Sonuç ekranı açıkken av durumunun bittiği (zafer/yenilgi) görüldü mü?
## Özet, eşitlenen durumdan bir an önce gelebilir; ekran erken kapanmasın.
var _results_saw_end: bool = false
## Bu av sonunda "Tekrar oyna"ya basıldı mı?
var _again_sent: bool = false
## Bu avın ödülü (bkz. RewardService._reward_for). Ödül bildirimi özetten önce de
## sonra da gelebilir; sonuç ekranı hangisi geç gelirse onunla tamamlanır.
var _reward: Dictionary = {}
## Bu düello sonunda "Tekrar oyna"ya basıldı mı?
var _duel_again_sent: bool = false


func _ready() -> void:
	LocalProfile.load_once(LaunchOptions.hero, LaunchOptions.player_name)
	SafeArea.refresh(get_viewport(), LaunchOptions.safe_area)
	_build()
	get_viewport().size_changed.connect(_refresh_safe_area)

	rewards.reward_received.connect(_on_reward)
	summary.summary_received.connect(_on_summary)
	admission.rejected.connect(func(reason: String) -> void: _show_status("Sunucu reddetti: " + reason))
	Session.failed.connect(_show_status)
	Session.reconnecting.connect(func(attempt: int, attempts: int) -> void:
		_show_status("Bağlantı koptu, yeniden bağlanılıyor (%d/%d)..." % [attempt, attempts]))
	Backend.status_changed.connect(_show_status)
	# Çıkış yapınca ya da hesap silinince ilk açılış ekranına dön.
	Account.changed.connect(func() -> void:
		if not _in_game and get_node_or_null("FirstLaunch") == null \
				and FirstLaunch.wanted(LaunchOptions.mode, DisplayServer.get_name() == "headless"):
			_show_first_launch())
	Backend.gold_changed.connect(_set_gold)
	multiplayer.server_disconnected.connect(func() -> void:
		# Sunucu az önce bir neden bildirdiyse (ör. bilet reddi) onu ezme.
		if _status_left <= 0.0:
			_show_status("Oda kapandı ya da bağlantı koptu"))
	_set_gold(Backend.gold)

	_in_game = Session.is_active()
	_apply_screen()
	if not _in_game and FirstLaunch.wanted(LaunchOptions.mode, DisplayServer.get_name() == "headless"):
		# İlk açılış: giriş ve takma ad. Açılış animasyonunun altında durur.
		_show_first_launch()
	if not _in_game and StudioIntro.wanted(LaunchOptions.mode, DisplayServer.get_name() == "headless"):
		# En üstte durur; bitince kendini siler ve lobi görünür.
		_intro = StudioIntro.new()
		# Logo dururken ilk kullanımda donma yapan işler önceden yapılır.
		_intro.warmup = BootWarmup.start(self, _lobby.prewarm_steps())
		add_child(_intro)


## İlk açılış akışını (giriş, takma ad) lobinin üstünde açar; bitince lobi görünür.
func _show_first_launch() -> void:
	var first := FirstLaunch.new()
	_lobby.visible = false
	# Giriş ekranının kendi 3B sahnesi var; lobininki arkada boşuna çizilmesin.
	lobby_stage.visible = false
	first.finished.connect(func() -> void:
		lobby_stage.visible = not _in_game
		_lobby.visible = not _in_game
		_lobby.refresh_profile())
	first.tutorial_requested.connect(func() -> void:
		_show_curtain(TUTORIAL_CURTAIN)
		_on_tutorial())
	first.showdown_requested.connect(func() -> void:
		_show_curtain(SHOWDOWN_CURTAIN)
		_on_showdown(true))
	add_child(first)


const TUTORIAL_CURTAIN: Array[String] = ["Eğitim Avı", "Bölüm 1 · Kısa tur",
	"Önce yürümeyi, sonra saldırmayı ve ultini öğreneceksin."]
const SHOWDOWN_CURTAIN: Array[String] = ["Kuzgun Kapışı", "10 oyuncu · Tek kişilik",
	"Sandık kır, Güç Tüyü topla, zehirden uzak dur."]


## Geçiş perdesini açar; oyun hazır olunca _process açar (bkz. ModeCurtain).
func _show_curtain(texts: Array[String], instant: bool = false) -> void:
	if _curtain != null and is_instance_valid(_curtain):
		_curtain.queue_free()
	_curtain = ModeCurtain.new(texts[0], texts[1], texts[2], instant)
	add_child(_curtain)
	Session.curtain_up = true


## İlk açılışın Eğitim Avı: Bölüm 1'in kısa sürümü, tek başına (Yoldaş katılır).
## Bitince ya da bırakılınca ilk açılış akışı takma adla sürer (bkz. _process).
func _on_tutorial() -> void:
	Session.tower = false
	Session.daily = false
	Session.duel = false
	Session.room_wait = false
	Session.chapter = 0
	Session.tier = DifficultyRules.NORMAL
	Session.tutorial = true
	Session.showdown = false
	_tutorial_running = true
	Session.start_host_and_play(LaunchOptions.port)


# --- Kurulum ---

func _build() -> void:
	_vignette = _make_vignette()
	add_child(_vignette)
	_overlay = WorldOverlay.new()
	_overlay.roster = roster
	add_child(_overlay)
	# Dövüş olayları tek yerden izlenir; hasar sayıları, ses ve titreşim dinler.
	_watch = CombatWatch.new()
	_watch.name = "CombatWatch"
	add_child(_watch)
	_overlay.listen(_watch)
	_feedback = CombatFeedback.new()
	_feedback.name = "CombatFeedback"
	_feedback.roster = roster
	_feedback.hunt = hunt
	add_child(_feedback)
	_feedback.listen(_watch)
	# Vuruş kıvılcımları, durum efektleri ve kamera sarsıntısı 3B dünyadadır.
	_fx = FxDirector.new()
	_fx.name = "CombatFx"
	arena_camera.get_parent().add_child.call_deferred(_fx)
	_fx.listen(_watch)
	# Karga Yoldaşlar ve yerdeki altın da 3B dünyadadır.
	var pets := PetDirector.new()
	pets.name = "Pets"
	pets.roster = roster
	arena_camera.get_parent().add_child.call_deferred(pets)
	# İfade balonları ve yer işaretleri ad/can katmanının üstünde.
	var emote_layer := EmoteLayer.new()
	emote_layer.name = "Emotes"
	emote_layer.roster = roster
	add_child(emote_layer)
	# Sahnede hazır duran dokunmatik kontroller bu ikisinin üstünde kalır.
	move_child(_vignette, 0)
	move_child(_overlay, 1)
	move_child(emote_layer, 2)

	_hud = GameHud.new()
	_hud.name = "Hud"
	_hud.roster = roster
	_hud.hunt = hunt
	_hud.menu_pressed.connect(_open_menu)
	_hud.duel_again_pressed.connect(_on_duel_again)
	_hud.duel_leave_pressed.connect(func() -> void: _request_leave(false))
	add_child(_hud)

	# İfade tekerleği aksiyon düğmelerinin üstünde. Şimdilik kapalı (bkz.
	# EmoteWheel.ENABLED): düğme de çark da oyuncuya gösterilmez.
	if EmoteWheel.ENABLED:
		var wheel := EmoteWheel.new()
		wheel.name = "EmoteWheel"
		wheel.roster = roster
		wheel.touch_controls = touch_controls
		add_child(wheel)

	# İlk av öğreticisi (Gak): dokunmatik kontrollerin üstünde, dokunuşları geçirir.
	_coach = TutorialCoach.new()
	_coach.touch_controls = touch_controls
	add_child(_coach)

	# Savaş Lütfu seçimi HUD'un ve dokunmatik kontrollerin üstünde açılır.
	var picker := BoonPicker.new()
	picker.name = "BoonPicker"
	picker.roster = roster
	add_child(picker)

	_build_server_panel()

	_lobby = LobbyScreen.new()
	_lobby.name = "Lobby"
	_lobby.stage = lobby_stage
	_lobby.play_requested.connect(_on_play)
	_lobby.duel_requested.connect(_on_duel)
	_lobby.showdown_requested.connect(func() -> void: _on_showdown(false))
	_lobby.room_requested.connect(_on_room)
	_lobby.tower_requested.connect(_on_tower)
	_lobby.daily_requested.connect(_on_daily)
	_lobby.join_requested.connect(_on_join)
	_lobby.guest_requested.connect(_on_guest)
	_lobby.host_only_requested.connect(_on_host_only)
	add_child(_lobby)
	lobby_stage.set_selected(LocalProfile.hero, false)

	_results = ResultsScreen.new()
	_results.name = "Results"
	_results.lobby_pressed.connect(_request_leave.bind(false))
	_results.again_pressed.connect(_on_again_pressed)
	_results.next_pressed.connect(_on_next_pressed)
	add_child(_results)

	# Bekleme odası, menü ve onay penceresinin altında kalır (çıkış onayı üstte görünsün).
	_room = RoomScreen.new()
	_room.start_pressed.connect(func(with_bots: bool) -> void:
		if RoomGate.current != null:
			RoomGate.current.request_start(with_bots))
	_room.leave_pressed.connect(func() -> void: _request_leave(false))
	_room.mode_pressed.connect(func(team_size: int) -> void:
		if RoomGate.current != null:
			RoomGate.current.request_mode(team_size))
	_room.hero_pressed.connect(_on_room_hero)
	add_child(_room)

	_build_menu()
	_build_confirm()

	_stats = Ui.text("", Ui.TEXT_MIN, Ui.MUTED)
	_stats.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_stats.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_stats.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_stats.offset_bottom = -SafeArea.bottom_margin(STATS_BOTTOM)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_stats, 5)
	add_child(_stats)

	# Ekran geçişlerinde her şeyin üstünde kısa süre görünen karartma.
	_fade = ColorRect.new()
	_fade.color = Ui.NIGHT
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	add_child(_fade)


## Ekran kenarlarını hafifçe karartan katman; boss dövüşünde mora döner.
func _make_vignette() -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.0))
	gradient.set_color(1, Color(1, 1, 1, 0.62))
	gradient.add_point(0.55, Color(1, 1, 1, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.08, 1.08)
	texture.width = 128
	texture.height = 128
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = Ui.NIGHT
	return rect


## Oyun içi menü. Oyun arkada sürer (çok oyunculu olduğu için duraklatılamaz).
func _build_menu() -> void:
	_menu = UiModal.new("Menü", 760.0, "pause")
	_menu.name = "Menu"
	add_child(_menu)
	# Oda sahibinde büyük oda kodu (savaş ekranında durmaz, burada okunur).
	_menu_code_box = Ui.panel(Ui.padded(WindowSkin.card_box(18.0), 18, 8, 18, 10))
	_menu_code_box.name = "MenuRoomCode"
	_menu_code_box.visible = false
	_menu.content.add_child(_menu_code_box)
	var code_row := Ui.hbox(14)
	_menu_code_box.add_child(code_row)
	code_row.add_child(Ui.icon_rect("party", 34.0, WindowSkin.color("ink_soft")))
	code_row.add_child(Ui.text("ODA KODU", 20, Ui.MUTED))
	_menu_code = Ui.text("", 38, Ui.CREAM, true)
	_menu_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	code_row.add_child(_menu_code)
	_menu_info = Ui.text("", 21, Ui.CREAM, false, true)
	_menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.content.add_child(_menu_info)
	var toggles := GridContainer.new()
	toggles.columns = 2
	toggles.add_theme_constant_override("h_separation", 12)
	toggles.add_theme_constant_override("v_separation", 10)
	toggles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.content.add_child(toggles)
	toggles.add_child(SettingToggle.create_row(SettingToggle.SOUND))
	toggles.add_child(SettingToggle.create_row(SettingToggle.MUSIC))
	toggles.add_child(SettingToggle.create_row(SettingToggle.HAPTICS))
	toggles.add_child(SettingToggle.create_row(SettingToggle.STATS, "Ağ ve FPS"))
	var row := Ui.hbox(14)
	_menu.content.add_child(row)
	var leave := Ui.button("Avdan ayrıl", ButtonSkin.Role.DANGER, 26)
	leave.name = "Leave"
	leave.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(_request_leave.bind(true))
	row.add_child(leave)
	_menu_leave = leave
	var resume := Ui.button("Devam et", ButtonSkin.Role.PRIMARY, 26)
	resume.name = "Resume"
	resume.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume.pressed.connect(_menu.close)
	row.add_child(resume)


## "Ayrılmak istediğine emin misin?" penceresi. Yanlışlıkla dokunulan bir
## düğme avı (oda sahibiyse bütün takımın avını) bitirmesin diye sorulur.
func _build_confirm() -> void:
	_confirm = UiModal.new("Avdan ayrıl?", 640.0)
	_confirm.name = "LeaveConfirm"
	add_child(_confirm)
	_confirm_info = Ui.text("", 22, Ui.CREAM, false, true)
	_confirm_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm.content.add_child(_confirm_info)
	var row := Ui.hbox(14)
	_confirm.content.add_child(row)
	var stay := Ui.button("Vazgeç", ButtonSkin.Role.NEUTRAL, 26)
	stay.name = "Stay"
	stay.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay.pressed.connect(_confirm.close)
	row.add_child(stay)
	var leave := Ui.button("Ayrıl", ButtonSkin.Role.DANGER, 26)
	leave.name = "ConfirmLeave"
	leave.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.pressed.connect(_leave)
	row.add_child(leave)
	_confirm_leave = leave


## Yalnızca sunucu olarak açılan pencere (bu cihazın karakteri yok).
func _build_server_panel() -> void:
	_server_panel = Ui.panel(Ui.padded(Ui.dark_box(30.0, 0.92), 34, 24, 34, 28))
	_server_panel.set_anchors_preset(Control.PRESET_CENTER)
	_server_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_server_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_server_panel.visible = false
	add_child(_server_panel)
	var column := Ui.vbox(14)
	_server_panel.add_child(column)
	column.add_child(Ui.text("Sunucu çalışıyor", 38, Ui.GOLD, true))
	_server_info = Ui.text("", 22, Ui.CREAM, false, true)
	column.add_child(_server_info)
	var close := Ui.button("Sunucuyu kapat", ButtonSkin.Role.DANGER, 26)
	close.name = "CloseServer"
	close.custom_minimum_size = Vector2(380, Ui.TOUCH_MIN)
	close.pressed.connect(_request_leave.bind(false))
	column.add_child(close)


# --- Ekran geçişleri ---

func _process(delta: float) -> void:
	var active := Session.is_active()
	if active != _in_game:
		_in_game = active
		_apply_screen()
		_fade_in_screen()
		_warmed_chapter = -2
		if not active and _tutorial_running:
			# Eğitim Avı bitti: ilk açılış akışı takma adla sürer.
			_tutorial_running = false
			Session.tutorial = false
			HuntChapters.tutorial = false
			Account.finish_tutorial()
			if Account.needs_onboarding() and Account.signed_in() and not Account.showdown_done:
				# Sıradaki ilk kapışma: lobi ve giriş ekranı arada görünmez.
				_show_curtain(SHOWDOWN_CURTAIN, true)
				_on_showdown(true)
			elif Account.needs_onboarding():
				_show_first_launch()
		elif not active and _first_showdown_running:
			# İlk kapışma bitti: ilk açılış akışı takma adla sürer.
			_first_showdown_running = false
			Session.showdown = false
			Session.showdown_first = false
			Account.finish_showdown()
			if Account.needs_onboarding():
				_show_first_launch()
	if _in_game and hunt.chapter != _warmed_chapter and arena_camera != null:
		# Düşman ve efekt gölgelendiricileri ilk dalgada değil, girişte derlensin.
		_warmed_chapter = hunt.chapter
		# --no-warmup: karşılaştırma ölçümü için ısınmayı kapatır.
		if not OS.get_cmdline_user_args().has("--no-warmup"):
			RenderWarmup.run(arena_camera.get_parent(), arena_camera)

	# Geçiş perdesi: oyun ekranı kurulup ısındıktan sonra açılır. Oda hiç
	# açılamadıysa (ör. bağlantı hatası) perde lobinin üstünde kalmasın.
	if _curtain != null:
		if not is_instance_valid(_curtain):
			_curtain = null
			Session.curtain_up = false
		elif _curtain.ready_to_reveal():
			_curtain.reveal()
			_curtain = null
			Session.curtain_up = false

	if _status_left > 0.0:
		_status_left -= delta
		if _status_left <= 0.0:
			_lobby.set_status("")

	_room_codes_left -= delta
	_safe_area_check_left -= delta
	if _safe_area_check_left <= 0.0:
		_safe_area_check_left = SAFE_AREA_CHECK_SECONDS
		_refresh_safe_area()

	if is_instance_valid(_intro) and _intro.is_playing():
		# Lobi müziği açılış bitince başlar; stüdyo tınısı temiz duyulsun.
		Music.play(MusicCatalog.NONE)
	else:
		Music.play(MusicCatalog.track_for(_in_game, hunt.phase, hunt.is_boss_wave(), _results.visible,
				hunt.map_name()))

	if not _in_game:
		return
	var local := roster.local_avatar()
	var server_only := multiplayer.is_server() and not Session.host_plays
	var ended := hunt.phase == HuntRules.Phase.VICTORY or hunt.phase == HuntRules.Phase.DEFEAT

	if _results.visible:
		if ended:
			_results_saw_end = true
			var left := maxi(hunt.restart_deadline_tick - NetworkTime.tick, 0)
			_results.set_next_chapter(
				HuntChapters.display_name(hunt.next_chapter) if hunt.next_chapter >= 0 else "")
			_results.set_ready_state(hunt.ready_count, roster.avatars.size(),
				ceili(float(left) / float(Balance.TICKRATE)), _again_sent)
		elif _results_saw_end:
			# Yeni av başladı.
			_results.visible = false
	if not ended and hunt.phase != HuntRules.Phase.FIGHT:
		_reward.clear()

	var story := _hud.find_child("StoryCard", true, false) as StoryCard
	var picker := find_child("BoonPicker", false, false) as Control
	_coach.update(delta, local, hunt, not ended and not _results.visible and not server_only,
			(story != null and story.is_showing()) or (picker != null and picker.visible))

	var duel := DuelDirector.current
	if duel != null and duel.enabled:
		if duel.phase == DuelRules.Phase.FINISHED:
			_hud.set_duel_ready(duel.ready_count, roster.avatars.size(), _duel_again_sent)
		else:
			_duel_again_sent = false
	_hud.set_room_code(_room_code_text() if Session.host_plays and multiplayer.is_server() else "")
	var gathering := _update_room(server_only)
	_hud.visible = not server_only and not _results.visible and not gathering
	_overlay.visible = not _results.visible
	_server_panel.visible = server_only
	touch_controls.visible = LaunchOptions.wants_touch_controls() and local != null \
			and not _menu.visible and not _confirm.visible and not _results.visible and not gathering \
			and not _picking_boon()
	_vignette.modulate = _vignette.modulate.lerp(
		Color("3a0f2e") if _boss_fight() else Ui.NIGHT, clampf(delta * 3.0, 0.0, 1.0))

	if server_only:
		_server_info.text = "Adres: %s\nBağlı oyuncu: %d / %d" % [
			_address_text(), multiplayer.get_peers().size(), Session.MAX_PLAYERS]
	_stats.visible = LocalProfile.show_stats
	if _fps.frame(delta) and _in_game:
		# Telefondaki kayda düşer: donmanın hangi anda olduğunu bulmak için.
		print("[takılma] %d ms  durum=%s dalga=%d bölüm=%d" % [roundi(delta * 1000.0),
			HuntRules.Phase.keys()[hunt.phase], hunt.wave + 1, hunt.chapter + 1])
	if _stats.visible:
		_stats.text = _stats_text()


func _apply_screen() -> void:
	_watch.reset()
	_fps.reset()
	_watch.set_process(_in_game)
	_feedback.reset()
	_fx.reset()
	_lobby.visible = not _in_game
	lobby_stage.set_active(not _in_game)
	arena_light.visible = _in_game
	if _in_game:
		arena_camera.make_current()
		_lobby.set_status("")
		_status_left = 0.0
	else:
		_menu.close()
		_confirm.close()
		_reward.clear()
		_results.visible = false
		_room.dismiss()
		_hud.visible = false
		_overlay.visible = false
		_server_panel.visible = false
		_stats.visible = false
		touch_controls.visible = false
		_coach.visible = false
		touch_controls.allowed = ""
		_lobby.set_busy(false)
		_lobby.refresh_profile()
		# Lobi kaldığın bölümü göstersin diye ilerleme yeniden okunur.
		if Backend.test_mode() or Backend.client.is_logged_in():
			Backend.refresh_progress()
	_vignette.visible = _in_game


## Lobi ile av arasındaki geçişi yumuşatır: ekran bir an kararır ve açılır.
func _fade_in_screen() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if LocalProfile.reduce_effects:
		_fade.visible = false
		return
	_fade.visible = true
	_fade.modulate.a = 1.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "modulate:a", 0.0, SCREEN_FADE_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_tween.tween_callback(func() -> void: _fade.visible = false)


func _boss_fight() -> bool:
	return hunt.phase == HuntRules.Phase.FIGHT and hunt.is_boss_wave()


## Cihazın güvenli alanını yeniden okur; değiştiyse ekranları yeniden yerleştirir.
func _refresh_safe_area() -> void:
	if not SafeArea.refresh(get_viewport(), LaunchOptions.safe_area):
		return
	_hud.apply_safe_area()
	_lobby.apply_safe_area()
	_results.apply_safe_area()
	_stats.offset_bottom = -SafeArea.bottom_margin(STATS_BOTTOM)
	touch_controls.queue_redraw()


# --- Lobi istekleri ---

## Bu cihaz oda kurar ve oynar. Aynı Wi-Fi'daki arkadaşlar adresle katılabilir.
func _on_play() -> void:
	Session.tutorial = false
	Session.showdown = false
	Session.tower = false
	Session.daily = false
	Session.duel = false
	Session.room_wait = false
	Session.start_host_and_play(LaunchOptions.port)


## Dost Düellosu odası kurar (1v1 ya da 2v2): boş yerlere bot gelir, aynı
## Wi-Fi'daki arkadaşın oda koduyla katılırsa bir bot ona yer açar.
func _on_duel(team_size: int) -> void:
	Session.tutorial = false
	Session.showdown = false
	Session.tower = false
	Session.daily = false
	Session.duel = true
	Session.duel_size = clampi(team_size, 1, 2)
	Session.room_wait = false
	Session.start_host_and_play(LaunchOptions.port)


## Bekleme odası kurar: oyun hemen başlamaz, oda kodu ekranda görünür ve
## arkadaşlar katılır. Oda sahibi "Başla" ya da "Botlarla başla" der.
## `team_size` 0 ise av, 1-2 ise düello.
func _on_room(team_size: int) -> void:
	Session.tutorial = false
	Session.showdown = false
	Session.tower = false
	Session.daily = false
	Session.duel = team_size > 0
	Session.duel_size = clampi(team_size, 1, 2)
	Session.room_wait = true
	Session.room_bots = false
	Session.start_host_and_play(LaunchOptions.port)


## Karga Kulesi: başlangıç katı (Session.tower_start) kule penceresinde ayarlandı.
## Tek başına hemen başlar (Yoldaş katılır); takımla kule odası kurulur.
func _on_tower(team: bool) -> void:
	Session.tutorial = false
	Session.showdown = false
	Session.duel = false
	Session.room_wait = team
	Session.room_bots = false
	Session.tower = true
	Session.daily = false
	Session.start_host_and_play(LaunchOptions.port)


## Günün Avı: tek başına ya da oda kurarak (hak lobide düşülmüştür).
func _on_daily(team: bool) -> void:
	Session.tutorial = false
	Session.showdown = false
	Session.duel = false
	Session.room_wait = team
	Session.room_bots = false
	Session.tower = false
	Session.daily = true
	Session.start_host_and_play(LaunchOptions.port)


## Kuzgun Kapışı: 10 kişilik tekli kapışma, hemen başlar (rakipler yapay zekâ,
## gerçek oyuncu gibi görünür). `first`: ilk açılıştaki ilk maç (kolay).
func _on_showdown(first: bool = false) -> void:
	Session.tutorial = false
	Session.tower = false
	Session.daily = false
	Session.duel = false
	Session.room_wait = false
	Session.room_bots = false
	Session.showdown = true
	Session.showdown_first = first
	_first_showdown_running = first
	Session.start_host_and_play(LaunchOptions.port)


func _on_duel_again() -> void:
	if _duel_again_sent or DuelDirector.current == null:
		return
	_duel_again_sent = true
	DuelDirector.current.request_play_again()


func _on_join(text: String) -> void:
	var typed := text.strip_edges()
	if typed == "":
		_show_status("Önce arkadaşının oda kodunu yaz")
		return
	var host := RoomCode.resolve(typed)
	if host == "":
		_show_status("Oda kodu anlaşılamadı: %s" % typed)
		return
	LocalProfile.join_address = typed
	LocalProfile.save()
	Session.start_client(host, LaunchOptions.port)


## Backend'e misafir olarak girer, bilet alır ve oyun sunucusuna bağlanır.
func _on_guest(backend_address: String) -> void:
	var url := backend_address.strip_edges()
	if url == "":
		_show_status("Önce backend adresini yaz")
		return
	LocalProfile.backend_address = url
	LocalProfile.save()
	Backend.set_url(url)
	_lobby.set_busy(true)
	await Backend.play_as_guest()
	_lobby.set_busy(false)


## Yalnızca sunucu: bu pencerenin karakteri olmaz (masaüstünde deneme için).
func _on_host_only() -> void:
	Session.start_server(LaunchOptions.port)


## Ayrılmadan önce sorar. `always` false ise yalnızca ayrılmak başkalarını da
## etkiliyorsa (oda bu cihazda ve bağlı oyuncu var) sorar; av zaten bittiyse
## tek başına lobiye dönmek için onay gerekmez.
func _request_leave(always: bool) -> void:
	_confirm_leave.text = "Ayrıl"
	if _tower_run_active():
		# Kule koşusu ayrılınca kaybolmaz: koşu biter, sonuç ekranı ve ödül gelir.
		_confirm_info.text = "Koşuyu bitirirsen geçtiğin katlar rekorun olur ve koşunun " \
				+ "ödülünü alırsın. Kat sandıkları Kule sayfasında seni bekler."
		_confirm_leave.text = "Koşuyu bitir"
		_menu.close()
		_confirm.open()
		return
	var closes_room := multiplayer.is_server() and not multiplayer.get_peers().is_empty()
	if not always and not closes_room:
		_leave()
		return
	if closes_room:
		_confirm_info.text = "Oda senin cihazında açık. Ayrılırsan oda kapanır ve " \
				+ "takım arkadaşların da avdan düşer."
	elif multiplayer.is_server():
		_confirm_info.text = "Ayrılırsan av biter ve lobiye dönersin."
	else:
		_confirm_info.text = "Lobiye dönersin; takımın ava sensiz devam eder."
	_menu.close()
	_confirm.open()


func _leave() -> void:
	_confirm.close()
	if _tower_run_active() and hunt.end_tower_run():
		return
	Session.stop()


## Bu cihaz sunucu ve kule koşusu sürüyor (yarıda bırakılınca kayıt ve ödül verilir).
func _tower_run_active() -> bool:
	return multiplayer.is_server() and hunt.tower \
			and (hunt.phase == HuntRules.Phase.FIGHT or hunt.phase == HuntRules.Phase.INTERMISSION)


# --- Oyun içi ---

func _open_menu() -> void:
	_refresh_menu()
	_menu.open()


func _refresh_menu() -> void:
	_menu_leave.text = "Koşuyu bitir" if _tower_run_active() else "Avdan ayrıl"
	var code := _room_code_text() if multiplayer.is_server() and Session.host_plays else ""
	_menu_code_box.visible = code != ""
	_menu_code.text = code
	if multiplayer.is_server():
		_menu_info.text = "Aynı Wi-Fi'daki arkadaşların lobide \"Arkadaşlarla oyna\"dan bu kodu yazarak " \
				+ "katılabilir. Sen ayrılırsan oda kapanır."
	else:
		_menu_info.text = "Oyun arkada devam eder. Ayrılırsan lobiye dönersin; takımın ava devam eder."


func _on_summary(data: Dictionary) -> void:
	Music.play(MusicCatalog.track_for(_in_game, hunt.phase, hunt.is_boss_wave(), _results.visible,
			hunt.map_name()))

	if not _in_game:
		return
	if data.get("victory", false) and not LaunchOptions.bot:
		# Önce boss zafer bandı görünsün, sonuç ekranı ardından gelsin.
		await get_tree().create_timer(RESULTS_AFTER_VICTORY_SECONDS).timeout
		if not _in_game or hunt.phase != HuntRules.Phase.VICTORY:
			return
	var local := roster.local_avatar()
	_menu.close()
	_confirm.close()
	_results_saw_end = false
	_again_sent = false
	_results.show_summary(data, local.slot if local != null else -1)
	_results.set_tutorial(HuntChapters.tutorial, bool(data.get("victory", false)))
	if not _reward.is_empty():
		_results.set_reward(_reward)
		Sfx.play(&"coin")


func _on_next_pressed() -> void:
	if _again_sent:
		return
	_again_sent = true
	hunt.request_next_chapter()


func _on_again_pressed() -> void:
	if _again_sent:
		return
	_again_sent = true
	# Günün Avı: yeni deneme bir hak ister (oda sahibinin test kaydından düşer).
	if hunt.daily and not RoomGate.is_room() and TestSave.enabled():
		var started: Dictionary = await Backend.season("daily_start")
		if str(started.get("error", "")) != "":
			_again_sent = false
			_show_status(str(started["error"]))
			return
	hunt.request_play_again()


func _on_reward(reward: Dictionary) -> void:
	_reward = reward
	if _results.visible:
		_results.set_reward(reward)
		Sfx.play(&"coin")
	if reward.get("persisted", false):
		Backend.refresh_gold()


func _set_gold(gold: int) -> void:
	_hud.set_gold(gold)
	_lobby.set_gold(gold)


func _show_status(message: String) -> void:
	_lobby.set_status(message)
	_status_left = STATUS_SECONDS if message != "" else 0.0


func _address_text() -> String:
	var addresses := Session.local_addresses()
	var codes := PackedStringArray()
	for code in Session.room_codes():
		codes.append(RoomCode.pretty(code))
	var text := "bulunamadı (Wi-Fi'a bağlı mısın?)"
	if not codes.is_empty():
		text = "%s  (adres: %s)" % [", ".join(codes), ", ".join(addresses)]
	if LaunchOptions.port != LaunchArgs.DEFAULT_PORT:
		text += "  (port %d)" % LaunchOptions.port
	return text


## Oda oyuncu topluyorsa bekleme odası ekranını gösterir ve günceller.
## Oda topluyor mu döner.
func _update_room(server_only: bool) -> bool:
	var gathering := RoomGate.is_gathering() and not server_only
	if not gathering:
		if _room.is_open():
			_room.dismiss()
		return false
	var duel := DuelDirector.is_on()
	var team_size := DuelDirector.current.team_size if duel else 1
	var seats: Array[Dictionary] = []
	for i in RoomRules.seat_count(duel, team_size):
		var avatar := roster.slots[i]
		if avatar.peer_id == 0:
			seats.append({})
		else:
			seats.append({"name": avatar.display_name, "hero": avatar.hero,
				"local": avatar.is_local(), "bot": CompanionRules.is_companion(avatar.peer_id)})
	var is_host := multiplayer.is_server()
	var code := _room_code_text() if is_host else RoomCode.pretty(RoomCode.encode(Session.joined_host()))
	var gate := RoomGate.current
	var modes_allowed: Array[bool] = [gate.can_switch_mode(0), gate.can_switch_mode(1), gate.can_switch_mode(2)]
	_room.show_room(is_host, code, duel, team_size, seats, gate.can_start(), gate.bots_would_join(),
		modes_allowed, LocalProfile.hero)
	if not _room.is_open() and not _confirm.visible:
		_room.open()
	return true


## Bekleme odasında kahraman seçildi: kaydedilir ve sunucuya bildirilir.
func _on_room_hero(hero: int) -> void:
	var clean := ProfileRules.clean_hero(hero)
	if clean == LocalProfile.hero or not HeroUnlockRules.is_unlocked(Backend.progress, clean):
		return
	LocalProfile.hero = clean
	LocalProfile.save()
	lobby_stage.set_selected(clean, false)
	_lobby.refresh_profile()
	roster.refresh_local_profile()


## HUD'daki oda kodu: ilk adresin kodu (birden çoksa menüde hepsi yazar).
func _room_code_text() -> String:
	if _room_codes_left <= 0.0:
		_room_codes = Session.room_codes()
		_room_codes_left = ROOM_CODE_REFRESH_SECONDS
	return RoomCode.pretty(_room_codes[0]) if not _room_codes.is_empty() else ""


func _stats_text() -> String:
	if multiplayer.is_server():
		return "%s  tick %d  bağlı oyuncu %d  %d FPS" % [
			"ODA SAHİBİ" if Session.host_plays else "SUNUCU",
			NetworkTime.tick,
			multiplayer.get_peers().size(),
			Engine.get_frames_per_second(),
		] + _fps_text()
	return "tick %d  ping %.0f ms  düzeltme %d (en büyük %.2f m)  %d FPS" % [
		NetworkTime.tick,
		metrics.rtt_ms(),
		metrics.correction_count,
		metrics.max_correction,
		Engine.get_frames_per_second(),
	] + _fps_text()


## Son 10 saniyenin ortalama ve en düşük kare hızı (telefonda 30 FPS ölçümü için).
func _fps_text() -> String:
	if not _fps.has_data():
		return ""
	return "\nson %d sn: ort. %.0f FPS, en düşük %.0f FPS\ntakılma: %d (en uzun %d ms)" % [
		FpsMeter.WINDOW_SECONDS, _fps.average(), _fps.lowest(), _fps.hitches, _fps.worst_hitch_ms]


## Lütuf kartları ekrandayken (seçim ya da seçim animasyonu) joystick ve
## düğmeler gizlenir: kartlara dokunmak karakteri yürütmez, saldırtmaz.
func _picking_boon() -> bool:
	var picker := find_child("BoonPicker", false, false) as BoonPicker
	return picker != null and picker.covers_screen()
