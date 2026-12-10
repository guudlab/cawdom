class_name LocalProfile
extends RefCounted
## Bu cihazdaki oyuncunun tercihleri: ad, seçili kahraman ve son kullanılan
## adresler. `user://` altında saklanır; hesaba bağlı değildir.
##
## PLACEHOLDER: Ad ve kahraman ileride hesapla birlikte backend'de tutulacak.

const PATH: String = "user://profile.cfg"
const SECTION: String = "profile"

static var hero: int = 0
static var player_name: String = ""
static var join_address: String = ""
static var backend_address: String = ""
## Ağ göstergeleri (tick, ping, FPS) ekranda görünsün mü?
static var show_stats: bool = false
## Ses efektleri çalsın mı?
static var sound: bool = true
## Arka plan müziği çalsın mı?
static var music: bool = true
## Telefon titreşsin mi (dokunsal geri bildirim)?
static var haptics: bool = true
## Hareketli efektler (düğme yaylanması, pencere ve ekran geçişleri) kısılsın mı?
## Hareketten rahatsız olan oyuncular içindir.
static var reduce_effects: bool = false
## Tek başına oynarken yanına yapay zekâ takım arkadaşı gelsin mi? Kaan'ın
## isteğiyle kapalı başlar (ayarlardan açılabilir).
static var companion: bool = false
## İlk av öğreticisi bitti ya da atlandı mı (bkz. TutorialCoach)?
static var tutorial_done: bool = false
## Lobideki "Sezon Yolu'na dokun" eli bir kez gösterilir; Sezon Yolu açılınca biter.
static var season_hint_seen: bool = false

static var _loaded: bool = false


## Kayıtlı tercihleri okur. Komut satırından verilen değerler (test için)
## kayıtlı olanların önüne geçer ve kaydedilmez.
static func load_once(hero_override: int = -1, name_override: String = "") -> void:
	if _loaded:
		return
	_loaded = true
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		hero = ProfileRules.clean_hero(int(config.get_value(SECTION, "hero", 0)))
		player_name = ProfileRules.clean_name(str(config.get_value(SECTION, "name", "")))
		join_address = str(config.get_value(SECTION, "join_address", ""))
		backend_address = str(config.get_value(SECTION, "backend_address", ""))
		show_stats = bool(config.get_value(SECTION, "show_stats", false))
		sound = bool(config.get_value(SECTION, "sound", true))
		music = bool(config.get_value(SECTION, "music", true))
		haptics = bool(config.get_value(SECTION, "haptics", true))
		reduce_effects = bool(config.get_value(SECTION, "reduce_effects", false))
		companion = bool(config.get_value(SECTION, "companion_on", false))
		tutorial_done = bool(config.get_value(SECTION, "tutorial_done", false))
		season_hint_seen = bool(config.get_value(SECTION, "season_hint_seen", false))
	if hero_override >= 0:
		hero = ProfileRules.clean_hero(hero_override)
	if name_override != "":
		player_name = ProfileRules.clean_name(name_override)


static func save() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "hero", hero)
	config.set_value(SECTION, "name", player_name)
	config.set_value(SECTION, "join_address", join_address)
	config.set_value(SECTION, "backend_address", backend_address)
	config.set_value(SECTION, "show_stats", show_stats)
	config.set_value(SECTION, "sound", sound)
	config.set_value(SECTION, "music", music)
	config.set_value(SECTION, "haptics", haptics)
	config.set_value(SECTION, "reduce_effects", reduce_effects)
	config.set_value(SECTION, "companion_on", companion)
	config.set_value(SECTION, "tutorial_done", tutorial_done)
	config.set_value(SECTION, "season_hint_seen", season_hint_seen)
	config.save(PATH)
