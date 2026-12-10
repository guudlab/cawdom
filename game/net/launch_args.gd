class_name LaunchArgs
extends RefCounted
## Komut satırı argümanlarını ayrıştırır. Saf fonksiyondur, testlerde doğrudan
## çağrılır.
##
## Kullanım (Godot'da `--` sonrasındaki argümanlar oyuna geçer):
##   godot --headless -- --server --port=24565
##   godot -- --connect=127.0.0.1 --port=24565
##   godot --headless -- --connect=127.0.0.1 --bot --metrics-at=11 --quit-after=13
##   godot -- --solo --touch      (tek başına, dokunmatik kontroller açık)
##   godot -- --backend=http://127.0.0.1:7350 --login
##       (backend'e misafir girişi yapar, bilet alır ve biletteki sunucuya bağlanır)

const DEFAULT_PORT: int = 24565

const MODE_MENU: String = "menu"
const MODE_SERVER: String = "server"
const MODE_CLIENT: String = "client"
## Tek süreçte hem sunucu hem oyuncu (telefonda tek başına deneme).
const MODE_SOLO: String = "solo"


static func defaults() -> Dictionary:
	return {
		"mode": MODE_MENU,
		"host": "127.0.0.1",
		"port": DEFAULT_PORT,
		"bot": false,
		"touch": false,
		"training": false,
		"hunt_bot": false,
		"hunt_once": false,
		"duel": false,
		"duel_seconds": 0.0,
		"duel_size": 1,
		"chapter": 0,
		"tier": 0,
		"tower_floor": 0,
		"tower_fall": 0,
		"tower_quit": 0,
		"daily": false,
		"tutorial_hunt": false,
		"showdown": false,
		"companion": false,
		"daily_seconds": 0.0,
		"start_boons": "",
		"room_start": 0.0,
		"backend": "",
		"login": false,
		"guest_id": "",
		"hero": -1,
		"player_name": "",
		"metrics_at": 0.0,
		"test_down": false,
		"test_reconnect_at": 0.0,
		"test_rejoin_at": 0.0,
		"test_socket_loss_at": 0.0,
		"test_resume_at": 0.0,
		"safe_area": Vector4.ZERO,
		"quit_after": 0.0,
	}


static func parse(args: PackedStringArray) -> Dictionary:
	var options := defaults()
	for arg in args:
		var key := arg
		var value := ""
		var eq := arg.find("=")
		if eq >= 0:
			key = arg.substr(0, eq)
			value = arg.substr(eq + 1)
		match key:
			"--server":
				options["mode"] = MODE_SERVER
			"--connect":
				options["mode"] = MODE_CLIENT
				if value != "":
					options["host"] = value
			"--port":
				if value.is_valid_int() and int(value) > 0 and int(value) < 65536:
					options["port"] = int(value)
			"--solo":
				options["mode"] = MODE_SOLO
			"--bot":
				options["bot"] = true
			"--touch":
				options["touch"] = true
			"--training":
				# Sunucu: av yerine eğitim kuklaları (ağ doğrulama testleri).
				options["training"] = true
			"--hunt-bot":
				# İstemci: düşmanlarla savaşan test botu.
				options["bot"] = true
				options["hunt_bot"] = true
			"--hunt-once":
				# Sunucu: ilk zaferden sonra av yeniden başlamaz (testler için).
				options["hunt_once"] = true
			"--duel":
				# Sunucu (ya da tek başına): av yerine Dost Düellosu.
				options["duel"] = true
			"--duel-size":
				# Düelloda takım başına oyuncu: 1 (1v1) ya da 2 (2v2). Boş yuvalara bot gelir.
				if value.is_valid_int():
					options["duel_size"] = clampi(value.to_int(), 1, 2)
			"--chapter":
				# Sunucu (ya da tek başına): av bölümü, 1'den başlar (1: Dikenli Koru).
				if value.is_valid_int() and int(value) >= 1:
					options["chapter"] = int(value) - 1
			"--tier":
				# Sunucu (ya da tek başına): zorluk kademesi, 0 Normal, 1 Zor, 2 Kâbus.
				if value.is_valid_int():
					options["tier"] = clampi(value.to_int(), 0, 2)
			"--tower":
				# Sunucu (ya da tek başına): Karga Kulesi, 1. kattan.
				options["tower_floor"] = maxi(options["tower_floor"], 1)
			"--tower-floor":
				# Test içindir: kule koşusu bu kattan başlar (1'den).
				if value.is_valid_int() and int(value) >= 1:
					options["tower_floor"] = int(value)
			"--tower-fall":
				# Test içindir: kulede bu kat başlarken herkes yere düşer (koşu biter).
				if value.is_valid_int() and int(value) >= 1:
					options["tower_fall"] = int(value)
			"--tower-quit":
				# Test içindir: kulede bu kat başlarken oyuncu koşuyu yarıda bırakır.
				if value.is_valid_int() and int(value) >= 1:
					options["tower_quit"] = int(value)
			"--daily":
				# Sunucu (ya da tek başına): Günün Avı (2 dakikalık boss puanı).
				options["daily"] = true
			"--showdown":
				# Sunucu (ya da tek başına): Kuzgun Kapışı, 10 kişilik tekli kapışma.
				options["showdown"] = true
			"--companion":
				# Test içindir: tek başına avda yapay zekâ takım arkadaşı gelsin
				# (ayar varsayılan olarak kapalıdır).
				options["companion"] = true
			"--tutorial-hunt":
				# Sunucu (ya da tek başına): ilk açılıştaki Eğitim Avı (Bölüm 1'in kısa sürümü).
				options["tutorial_hunt"] = true
			"--daily-seconds":
				# Test içindir: Günün Avı süresi (saniye) veri dosyası yerine bu olur.
				if value.is_valid_float() and float(value) > 0.0:
					options["daily_seconds"] = float(value)
			"--boons":
				# Test içindir: avın başında herkese verilen lütuflar, "id=2;id=1".
				options["start_boons"] = value
			"--duel-seconds":
				# Test içindir: maç süresi (saniye) veri dosyası yerine bu olur.
				if value.is_valid_float() and float(value) > 0.0:
					options["duel_seconds"] = float(value)
			"--room-start":
				# Test içindir: bekleme odası açılır, oda sahibi bu saniyede botlarla başlatır.
				if value.is_valid_float() and float(value) > 0.0:
					options["room_start"] = float(value)
			"--backend":
				options["backend"] = value.trim_suffix("/")
			"--login":
				options["login"] = true
			"--guest-id":
				# Test içindir: aynı makinede birden çok misafir hesabı açabilmek için.
				if value.length() >= 16:
					options["guest_id"] = value
			"--hero":
				# Test içindir: kayıtlı seçim yerine bu kahramanla oyna (0, 1, 2...).
				if value.is_valid_int() and int(value) >= 0:
					options["hero"] = int(value)
			"--name":
				# Test içindir: kayıtlı ad yerine bu adla oyna.
				options["player_name"] = value
			"--test-reconnect-at":
				# Test içindir: istemci bu saniyede bağlantısını koparır ve yeniden bağlanır.
				if value.is_valid_float() and float(value) > 0.0:
					options["test_reconnect_at"] = float(value)
			"--test-rejoin-at":
				# Test içindir: oda sahibi bu saniyede lobiye döner ve yeniden ava çıkar.
				if value.is_valid_float() and float(value) > 0.0:
					options["test_rejoin_at"] = float(value)
			"--test-socket-loss-at":
				# Test içindir: bu saniyede ağ soketi kapanır (telefonda uygulama
				# arka plana alınıp geri gelince işletim sisteminin yaptığı gibi).
				if value.is_valid_float() and float(value) > 0.0:
					options["test_socket_loss_at"] = float(value)
			"--test-resume-at":
				# Test içindir: bu saniyede uygulama arka plandan dönmüş sayılır.
				if value.is_valid_float() and float(value) > 0.0:
					options["test_resume_at"] = float(value)
			"--test-down":
				# Test içindir: sunucu bir dalga arasında ilk oyuncuyu yere düşürür.
				options["test_down"] = true
			"--safe-area":
				# Test içindir: cihazın güvenli alanı yerine bu kenar boşlukları
				# kullanılır (sol,üst,sağ,alt; tasarım tuvali pikseli).
				options["safe_area"] = _parse_margins(value)
			"--metrics-at":
				if value.is_valid_float():
					options["metrics_at"] = maxf(0.0, float(value))
			"--quit-after":
				if value.is_valid_float():
					options["quit_after"] = maxf(0.0, float(value))
	return options


## "sol,üst,sağ,alt" biçimindeki dört sayıyı okur; hatalıysa sıfır döner.
static func _parse_margins(value: String) -> Vector4:
	var parts := value.split(",")
	if parts.size() != 4:
		return Vector4.ZERO
	var margins := Vector4.ZERO
	for i in 4:
		var part := parts[i].strip_edges()
		if not part.is_valid_float() or float(part) < 0.0:
			return Vector4.ZERO
		margins[i] = float(part)
	return margins
