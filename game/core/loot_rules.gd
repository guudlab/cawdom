class_name LootRules
extends RefCounted
## Av sonu düşüş (loot) kuralları. Yalnızca oyun sunucusu çağırır; sonuç
## Nakama'ya sunucu yazar, istemci yalnızca görüntüler. Tablolar
## `res://data/loot.json`, malzeme listesi `res://data/materials.json`.
##
## Her oyuncu kendi düşüşünü ayrı atar: paylaşma ya da kapma yarışı yok.
## Günün ilk `daily_boss_chests` boss sandığı tam ödüllüdür, sonrası
## `after_daily_factor` ile azalır (ekonomi şişmesin, oyun yine oynanabilsin).


static func _loot() -> Dictionary:
	return GameData.table("loot")


static func daily_boss_chests() -> int:
	return int(_loot().get("daily_boss_chests", 3))


## Geçerli malzeme kimlikleri.
static func material_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in GameData.table("materials").get("materials", []):
		ids.append(str(entry.get("id", "")))
	return ids


## Malzemenin görünen adı. Bilinmeyen kimlik olduğu gibi döner.
static func material_name(id: String) -> String:
	for entry: Dictionary in GameData.table("materials").get("materials", []):
		if entry.get("id", "") == id:
			return str(entry.get("name", id))
	return id


## Bir oyuncunun av sonu düşüşü.
## `boss_chests_today`: oyuncunun bugün açtığı tam ya da azaltılmış boss sandığı sayısı.
## Dönen sözlük: {gold: int, materials: {id: adet}, boss_chest: bool, reduced: bool}
static func roll(victory: bool, boss_defeated: bool, boss_chests_today: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var loot := _loot()
	var result := {"gold": 0, "materials": {}, "boss_chest": false, "reduced": false}
	if not victory:
		_add_table(result, loot.get("defeat", {}), 1.0, rng)
		return result
	_add_table(result, loot.get("victory", {}), 1.0, rng)
	if boss_defeated:
		result["boss_chest"] = true
		var factor := 1.0
		if boss_chests_today >= daily_boss_chests():
			factor = float(loot.get("after_daily_factor", 0.5))
			result["reduced"] = true
		_add_table(result, loot.get("boss_chest", {}), factor, rng)
	return result


## Tekrar oynanan bölümün ödül oranı: altın ve XP bununla çarpılır; malzeme,
## boss sandığı, eşya ve sezon puanı verilmez. PLACEHOLDER: Kaan'ın kararına
## göre 0 (hiç ödül yok) da olabilir.
const REPLAY_SCALE: float = 0.25


## Bölüm daha önce temizlenmiş mi (bossu sırayla yenilen bölüm sayısı `cleared`)?
static func is_replay(chapter: int, cleared: int) -> bool:
	return chapter < cleared


## Tekrar oynanan bölümün ganimeti: altın azalır, malzeme ve boss sandığı yok.
static func replay(loot: Dictionary) -> Dictionary:
	return {"gold": int(round(float(loot.get("gold", 0)) * REPLAY_SCALE)), "materials": {},
		"boss_chest": false, "reduced": false}


static func replay_xp(xp: int) -> int:
	return int(round(float(xp) * REPLAY_SCALE))


## Tablodaki altın ve malzemeleri `factor` ile çarpıp sonuca ekler. Kesirli
## adet olasılıkla yuvarlanır (0.5 adet = %50 şansla 1), böylece azaltılmış
## sandık ortalamada tam olarak `factor` kadar verir.
static func _add_table(result: Dictionary, table: Dictionary, factor: float,
		rng: RandomNumberGenerator) -> void:
	result["gold"] = int(result["gold"]) + int(round(float(table.get("gold", 0)) * factor))
	var materials: Dictionary = result["materials"]
	for entry: Dictionary in table.get("materials", []):
		var id := str(entry.get("id", ""))
		var low := int(entry.get("min", 0))
		var high := maxi(int(entry.get("max", low)), low)
		var amount := float(rng.randi_range(low, high)) * factor
		var count := int(floor(amount))
		if rng.randf() < amount - count:
			count += 1
		if count > 0:
			materials[id] = int(materials.get(id, 0)) + count


## Yeni oyuncu durumu için boş ilerleme kaydı (Nakama'daki "progress/profile").
static func empty_progress() -> Dictionary:
	return {"heroes": {}, "materials": {}, "daily": {"day": "", "boss_chests": 0}}


## Kayıttaki bugünkü boss sandığı sayısı. Gün değiştiyse 0.
## `today` UTC tarih ("2026-12-03"); Nakama da aynı biçimle sayar.
static func boss_chests_today(progress: Dictionary, today: String) -> int:
	var daily := _dict(progress, "daily")
	if str(daily.get("day", "")) != today:
		return 0
	return int(daily.get("boss_chests", 0))


## Kayıttaki kahraman XP'si.
static func hero_xp(progress: Dictionary, hero_id: String) -> int:
	return int(_dict(_dict(progress, "heroes"), hero_id).get("xp", 0))


## Kayıttaki malzeme adetleri {id: adet}.
static func materials_of(progress: Dictionary) -> Dictionary:
	return _dict(progress, "materials")


## Nakama boş nesneyi `[]` olarak gönderebilir; sözlük değilse boş say.
static func _dict(source: Dictionary, key: String) -> Dictionary:
	var value: Variant = source.get(key, {})
	return value if value is Dictionary else {}


static func today_utc() -> String:
	return Time.get_date_string_from_system(true)
