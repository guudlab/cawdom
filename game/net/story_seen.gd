class_name StorySeen
extends RefCounted
## Bu cihazda görülmüş hikâye kartları (bkz. StoryRules.card_key). Görülen kart
## bir daha kendiliğinden çıkmaz; Masal Defteri'nden her zaman okunabilir.
## Yalnızca arayüz tercihidir: kurallara ve hesaba bağlı değildir.

const PATH: String = "user://story_seen.cfg"
const SECTION: String = "seen"

static var _seen: Dictionary = {}
static var _loaded: bool = false
## Testler ve ekran görüntüleri için: true ise diske yazılmaz.
static var memory_only: bool = false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if memory_only:
		return
	var config := ConfigFile.new()
	if config.load(PATH) == OK and config.has_section(SECTION):
		for key in config.get_section_keys(SECTION):
			_seen[key] = true


static func has(key: String) -> bool:
	_load()
	return _seen.has(key)


static func mark(key: String) -> void:
	_load()
	if _seen.has(key):
		return
	_seen[key] = true
	if memory_only:
		return
	var config := ConfigFile.new()
	for k in _seen:
		config.set_value(SECTION, k, true)
	config.save(PATH)


## Testler için: belleği boşaltır, diske dokunmaz.
static func reset_for_tests() -> void:
	_seen = {}
	_loaded = true
	memory_only = true
