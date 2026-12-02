extends Node
## Autoload: bu sürecin nasıl başlatıldığını tutar (sunucu, istemci, menü).

var mode: String = LaunchArgs.MODE_MENU
var host: String = "127.0.0.1"
var port: int = LaunchArgs.DEFAULT_PORT
var bot: bool = false
var metrics_at: float = 0.0
var quit_after: float = 0.0


func _enter_tree() -> void:
	var options := LaunchArgs.parse(OS.get_cmdline_user_args())
	mode = options["mode"]
	host = options["host"]
	port = options["port"]
	bot = options["bot"]
	metrics_at = options["metrics_at"]
	quit_after = options["quit_after"]

	# Dedicated server olarak dışa aktarılan build argüman olmadan da sunucudur.
	if mode == LaunchArgs.MODE_MENU and OS.has_feature("dedicated_server"):
		mode = LaunchArgs.MODE_SERVER


func is_server() -> bool:
	return mode == LaunchArgs.MODE_SERVER
