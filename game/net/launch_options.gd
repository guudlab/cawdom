extends Node
## Autoload: bu sürecin nasıl başlatıldığını tutar (sunucu, istemci, menü).

var mode: String = LaunchArgs.MODE_MENU
var host: String = "127.0.0.1"
var port: int = LaunchArgs.DEFAULT_PORT
var bot: bool = false
var touch: bool = false
var training: bool = false
var hunt_bot: bool = false
var hunt_once: bool = false
## Sunucu: av yerine Dost Düellosu (bkz. DuelDirector). Lobiden de seçilebilir.
var duel: bool = false
## Düelloda takım başına oyuncu (1: 1v1, 2: 2v2).
var duel_size: int = 1
## Av bölümü (0: ilk bölüm). Lobiden de seçilebilir.
var chapter: int = 0
## Av zorluk kademesi (0: Normal, 1: Zor, 2: Kâbus). `--tier=N`; lobiden de seçilir.
var tier: int = 0
## Karga Kulesi koşusunun başladığı kat (0: kule değil). `--tower`, `--tower-floor=N`.
var tower_floor: int = 0
## Yalnızca test: kulede bu kat başlarken sunucu herkesi yere düşürür (0: kapalı).
var tower_fall: int = 0
## Yalnızca test: kulede bu kat başlarken koşu yarıda bırakılır ("Koşuyu bitir").
var tower_quit: int = 0
## Sunucu: av yerine Günün Avı (bkz. DailyRules). `--daily`; lobiden de seçilir.
var daily: bool = false
## Sunucu: ilk açılıştaki Eğitim Avı. `--tutorial-hunt`; ilk açılış akışı da açar.
var tutorial_hunt: bool = false
## Sunucu: Kuzgun Kapışı (10 kişilik tekli kapışma). `--showdown`.
var showdown: bool = false
## Test: tek başına avda yapay zekâ takım arkadaşı gelsin. `--companion`.
var companion: bool = false
## Yalnızca test: Günün Avı süresi (saniye; 0: veri dosyasındaki).
var daily_seconds: float = 0.0
## Yalnızca test: avın başında herkese verilen lütuflar ("id=2;id=1"; bkz. BoonRules.decode).
var start_boons: String = ""
## Yalnızca test: düello maç süresi (saniye; 0: veri dosyasındaki).
var duel_seconds: float = 0.0
## Yalnızca test: oda bekleme odası olarak açılır ve oda sahibi bu saniyede
## "Botlarla başla" der (0: kapalı; bkz. RoomGate).
var room_start: float = 0.0
var metrics_at: float = 0.0
## Yalnızca test: sunucu bir dalga arasında ilk oyuncuyu yere düşürür (kaldırma testi).
var test_down: bool = false
## Yalnızca test: istemci bu saniyede bağlantısını koparıp yeniden bağlanır (0: kapalı).
var test_reconnect_at: float = 0.0
## Yalnızca test: oda sahibi bu saniyede avdan ayrılır ve yeniden ava çıkar (0: kapalı).
var test_rejoin_at: float = 0.0
## Yalnızca test: bu saniyede ağ soketi sessizce kapanır (0: kapalı).
var test_socket_loss_at: float = 0.0
## Yalnızca test: bu saniyede uygulama arka plandan dönmüş sayılır (0: kapalı).
var test_resume_at: float = 0.0
## Backend (Nakama) adresi, ör. http://127.0.0.1:7350. Boşsa backend kullanılmaz.
var backend: String = ""
## Açılışta misafir girişi yapıp biletle bağlan.
var login: bool = false
var guest_id: String = ""
## Yalnızca test: kayıtlı tercih yerine kullanılacak kahraman (-1: yok) ve ad.
var hero: int = -1
var player_name: String = ""
## Yalnızca sunucu: bilet imza anahtarı. Ortam değişkeninden okunur, hiçbir
## zaman istemci build'ine ya da komut satırına yazılmaz.
var ticket_secret: String = ""
## Yalnızca sunucu: ödül yazmak için backend adresi ve sunucu anahtarı. Ortam
## değişkenlerinden okunur (CROWZI_BACKEND_URL, CROWZI_BACKEND_HTTP_KEY).
var server_backend_url: String = ""
var server_backend_key: String = ""
## Yalnızca test: cihazın güvenli alanı yerine kullanılacak kenar boşlukları
## (sol, üst, sağ, alt; sıfır: cihazınki kullanılır).
var safe_area: Vector4 = Vector4.ZERO
var quit_after: float = 0.0


func _enter_tree() -> void:
	var options := LaunchArgs.parse(OS.get_cmdline_user_args())
	mode = options["mode"]
	host = options["host"]
	port = options["port"]
	bot = options["bot"]
	touch = options["touch"]
	training = options["training"]
	hunt_bot = options["hunt_bot"]
	hunt_once = options["hunt_once"]
	duel = options["duel"]
	duel_seconds = options["duel_seconds"]
	duel_size = options["duel_size"]
	chapter = options["chapter"]
	tier = options["tier"]
	tower_floor = options["tower_floor"]
	tower_fall = options["tower_fall"]
	tower_quit = options["tower_quit"]
	daily = options["daily"]
	tutorial_hunt = options["tutorial_hunt"]
	showdown = options["showdown"]
	companion = options["companion"]
	daily_seconds = options["daily_seconds"]
	start_boons = options["start_boons"]
	room_start = options["room_start"]
	backend = options["backend"]
	login = options["login"]
	guest_id = options["guest_id"]
	hero = options["hero"]
	player_name = options["player_name"]
	ticket_secret = OS.get_environment("CROWZI_TICKET_SECRET")
	server_backend_url = OS.get_environment("CROWZI_BACKEND_URL").trim_suffix("/")
	server_backend_key = OS.get_environment("CROWZI_BACKEND_HTTP_KEY")
	metrics_at = options["metrics_at"]
	test_down = options["test_down"]
	test_reconnect_at = options["test_reconnect_at"]
	test_rejoin_at = options["test_rejoin_at"]
	test_socket_loss_at = options["test_socket_loss_at"]
	test_resume_at = options["test_resume_at"]
	safe_area = options["safe_area"]
	quit_after = options["quit_after"]

	# Dedicated server olarak dışa aktarılan build argüman olmadan da sunucudur.
	if mode == LaunchArgs.MODE_MENU and OS.has_feature("dedicated_server"):
		mode = LaunchArgs.MODE_SERVER


func is_server() -> bool:
	return mode == LaunchArgs.MODE_SERVER


## Dokunmatik kontroller gösterilsin mi?
func wants_touch_controls() -> bool:
	return touch or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
