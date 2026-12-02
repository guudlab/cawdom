extends CanvasLayer
## Geliştirme arayüzü: bağlantı menüsü ve ağ göstergeleri.
##
## PLACEHOLDER: Gerçek ana menü, lobi ve oyun içi HUD Faz 5'te tasarlanacak.
## Bu ekran yalnızca prototipi elle denemek içindir.

@export var metrics: NetMetrics
@export var admission: PlayerAdmission
@export var roster: PlayerRoster
@export var hunt: HuntDirector
@export var rewards: RewardService

@onready var menu: Control = $Menu
@onready var address: LineEdit = $Menu/Box/Address
@onready var host_button: Button = $Menu/Box/Host
@onready var solo_button: Button = $Menu/Box/Solo
@onready var leave_button: Button = $Leave
@onready var join_button: Button = $Menu/Box/Join
@onready var backend_address: LineEdit = $Menu/Box/BackendAddress
@onready var guest_button: Button = $Menu/Box/Guest
@onready var status: Label = $Menu/Box/Status
@onready var stats: Label = $Stats
@onready var health_bar: ProgressBar = $Health
@onready var hunt_label: Label = $Hunt
@onready var reward_label: Label = $Reward
@onready var gold_label: Label = $Gold

var _reward_time_left: float = 0.0


func _ready() -> void:
	address.text = LaunchOptions.host
	host_button.pressed.connect(_on_host)
	solo_button.pressed.connect(_on_solo)
	leave_button.pressed.connect(_on_leave)
	join_button.pressed.connect(_on_join)
	backend_address.text = LaunchOptions.backend
	guest_button.pressed.connect(_on_guest)
	rewards.reward_received.connect(_on_reward)
	Backend.gold_changed.connect(func(gold: int) -> void: gold_label.text = "Altın: %d" % gold)
	reward_label.text = ""
	gold_label.text = ""
	Backend.status_changed.connect(func(text: String) -> void: status.text = text)
	admission.rejected.connect(func(reason: String) -> void:
		status.text = "Sunucu reddetti: " + reason
	)
	Session.failed.connect(func(reason: String) -> void:
		status.text = reason
		menu.visible = true
	)
	NetworkEvents.on_client_stop.connect(func() -> void: menu.visible = true)
	menu.visible = LaunchOptions.mode == LaunchArgs.MODE_MENU


func _on_solo() -> void:
	# Bu cihaz sunucu olur ve oyuncu da oynar. Aynı Wi-Fi'daki başka cihazlar
	# ekranda görünen adrese bağlanarak katılabilir.
	if Session.start_host_and_play(LaunchOptions.port) == OK:
		menu.visible = false
		status.text = ""


func _on_host() -> void:
	# Yalnızca sunucu: bu pencerenin karakteri olmaz (masaüstünde deneme için).
	if Session.start_server(LaunchOptions.port) == OK:
		menu.visible = false
		status.text = ""


func _on_leave() -> void:
	Session.stop()
	menu.visible = true


func _on_join() -> void:
	var host := address.text.strip_edges()
	if host == "":
		host = "127.0.0.1"
	if Session.start_client(host, LaunchOptions.port) == OK:
		menu.visible = false
		status.text = ""


func _on_guest() -> void:
	# Backend'e misafir olarak girer, bilet alır ve oyun sunucusuna bağlanır.
	if backend_address.text.strip_edges() == "":
		status.text = "Önce backend adresini yaz"
		return
	Backend.set_url(backend_address.text)
	guest_button.disabled = true
	var connected := await Backend.play_as_guest()
	guest_button.disabled = false
	if connected:
		menu.visible = false


func _on_reward(gold: int, persisted: bool) -> void:
	if persisted:
		reward_label.text = "Ödül: %d altın" % gold
		Backend.refresh_gold()
	else:
		# Geliştirme modu ya da backend'e ulaşılamadı: ödül hesaba yazılmadı.
		reward_label.text = "Ödül: %d altın (kaydedilmedi)" % gold
	_reward_time_left = 6.0


func _hunt_text() -> String:
	if not Session.is_active() or menu.visible:
		return ""
	var avatar := roster.local_avatar()
	if avatar != null and avatar.is_downed() and hunt.phase == HuntRules.Phase.FIGHT:
		return "Yere düştün! Takım arkadaşın yanına gelip seni kaldırabilir"
	match hunt.phase:
		HuntRules.Phase.INTERMISSION:
			if hunt.is_boss_wave():
				return "Boss geliyor: Bramble King"
			return "Dalga %d / %d geliyor" % [hunt.wave + 1, hunt.wave_count()]
		HuntRules.Phase.FIGHT:
			if hunt.is_boss_wave():
				return "Boss: Bramble King"
			return "Dalga %d / %d" % [hunt.wave + 1, hunt.wave_count()]
		HuntRules.Phase.VICTORY:
			return "Av tamamlandı!"
		HuntRules.Phase.DEFEAT:
			return "Av başarısız. Yeniden başlıyor..."
	return ""


func _process(delta: float) -> void:
	if _reward_time_left > 0.0:
		_reward_time_left -= delta
		if _reward_time_left <= 0.0:
			reward_label.text = ""
	var local := roster.local_avatar() if Session.is_active() else null
	health_bar.visible = local != null
	if local != null:
		health_bar.max_value = Balance.PLAYER_MAX_HEALTH
		health_bar.value = local.health
	hunt_label.text = _hunt_text()
	leave_button.visible = Session.is_active() and LaunchOptions.mode == LaunchArgs.MODE_MENU
	if not Session.is_active():
		stats.text = "Bağlı değil"
		return
	if multiplayer.is_server():
		stats.text = "%s  tick %d  bağlı oyuncu %d  %d FPS\nAdres: %s  port %d" % [
			"ODA SAHİBİ" if Session.host_plays else "SUNUCU",
			NetworkTime.tick,
			multiplayer.get_peers().size(),
			Engine.get_frames_per_second(),
			", ".join(Session.local_addresses()),
			LaunchOptions.port,
		]
	else:
		stats.text = "tick %d  ping %.0f ms  düzeltme %d (en büyük %.2f m)  %d FPS" % [
			NetworkTime.tick,
			metrics.rtt_ms(),
			metrics.correction_count,
			metrics.max_correction,
			Engine.get_frames_per_second(),
		]
