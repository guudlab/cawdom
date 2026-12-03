class_name GameData
extends RefCounted
## Denge verisi dosyalarını (`res://data/*.json`) okur ve önbellekte tutar.
## Sunucu ve istemci aynı dosyaları kullanır; sayılar kodda değil veridedir.
##
## Faz 4A ile başlayan taşıma: yeni gelişim sayıları (seviye, malzeme, düşüş)
## doğrudan buradan gelir. Eski `Balance` sabitleri adım adım taşınacak.

const DATA_DIR: String = "res://data/"

static var _cache: Dictionary = {}


## `name` dosyasının içeriği (örneğin "loot" -> res://data/loot.json).
## Dosya yoksa ya da bozuksa boş sözlük döner ve hata yazılır.
static func table(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var path := DATA_DIR + name + ".json"
	var data: Dictionary = {}
	var resource := load(path) as JSON
	if resource == null:
		push_error("[data] %s okunamadı" % path)
	elif resource.data is Dictionary:
		data = resource.data
	else:
		push_error("[data] %s bir nesne (sözlük) değil" % path)
	_cache[name] = data
	return data


## Testler için: bir tabloyu geçici olarak değiştirir. `data` boşsa dosyaya döner.
static func override(name: String, data: Dictionary) -> void:
	if data.is_empty():
		_cache.erase(name)
	else:
		_cache[name] = data
