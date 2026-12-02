extends CanvasLayer
## Geliştirme arayüzü: bağlantı menüsü ve ağ göstergeleri.
##
## PLACEHOLDER: Gerçek ana menü, lobi ve oyun içi HUD Faz 5'te tasarlanacak.
## Bu ekran yalnızca prototipi elle denemek içindir.

@export var metrics: NetMetrics

@onready var menu: Control = $Menu
@onready var address: LineEdit = $Menu/Box/Address
@onready var host_button: Button = $Menu/Box/Host
@onready var solo_button: Button = $Menu/Box/Solo
@onready var leave_button: Button = $Leave
@onready var join_button: Button = $Menu/Box/Join
@onready var status: Label = $Menu/Box/Status
@onready var stats: Label = $Stats


func _ready() -> void:
	address.text = LaunchOptions.host
	host_button.pressed.connect(_on_host)
	solo_button.pressed.connect(_on_solo)
	leave_button.pressed.connect(_on_leave)
	join_button.pressed.connect(_on_join)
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


func _process(_delta: float) -> void:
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
