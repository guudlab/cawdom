extends CanvasLayer
## Geliştirme arayüzü: bağlantı menüsü ve ağ göstergeleri.
##
## PLACEHOLDER: Gerçek ana menü, lobi ve oyun içi HUD Faz 5'te tasarlanacak.
## Bu ekran yalnızca prototipi elle denemek içindir.

@export var metrics: NetMetrics

@onready var menu: Control = $Menu
@onready var address: LineEdit = $Menu/Box/Address
@onready var host_button: Button = $Menu/Box/Host
@onready var join_button: Button = $Menu/Box/Join
@onready var status: Label = $Menu/Box/Status
@onready var stats: Label = $Stats


func _ready() -> void:
	address.text = LaunchOptions.host
	host_button.pressed.connect(_on_host)
	join_button.pressed.connect(_on_join)
	Session.failed.connect(func(reason: String) -> void:
		status.text = reason
		menu.visible = true
	)
	NetworkEvents.on_client_stop.connect(func() -> void: menu.visible = true)
	menu.visible = LaunchOptions.mode == LaunchArgs.MODE_MENU


func _on_host() -> void:
	# Elle deneme kolaylığı: aynı bilgisayarda sunucu açar. Bu pencere sunucu
	# olur ve karakteri yoktur; oynamak için ikinci bir pencereden bağlanılır.
	if Session.start_server(LaunchOptions.port) == OK:
		menu.visible = false


func _on_join() -> void:
	var host := address.text.strip_edges()
	if host == "":
		host = "127.0.0.1"
	if Session.start_client(host, LaunchOptions.port) == OK:
		menu.visible = false
		status.text = ""


func _process(_delta: float) -> void:
	if not Session.is_active():
		stats.text = "Bağlı değil"
		return
	if multiplayer.is_server():
		stats.text = "SUNUCU  tick %d  oyuncu %d" % [
			NetworkTime.tick, multiplayer.get_peers().size()
		]
	else:
		stats.text = "tick %d  ping %.0f ms  düzeltme %d (en büyük %.2f m)\nWASD: hareket  Boşluk: saldırı" % [
			NetworkTime.tick, metrics.rtt_ms(), metrics.correction_count, metrics.max_correction
		]
