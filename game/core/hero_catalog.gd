class_name HeroCatalog
extends RefCounted
## Seçilebilir kahramanlar (`res://data/heroes.json`): sınıf adı, kahramanın
## kendi adı, rolü, canı, hızı, pasif özelliği ve kısa geçmişi. Sıra numarası
## (0, 1, 2...) ağ üzerinden gönderilen kahraman kimliğidir; bu yüzden sıra
## değiştirilmez, yeni kahraman sona eklenir.
##
## Can ve hız kuraldır: sunucu uygular, istemci aynı veriyle hareketi tahmin
## eder. Saldırı ve özel güç sayıları WeaponStats / SkillStats'tadır.

## Pasif kimlikleri (heroes.json "passive.id").
## Kahraman modelleri (Meshy + Blender, 2026-12-07) 1,6 m boyunda gelir.
const MODEL_SCALE: float = 1.0

const PASSIVE_STEADFAST: String = "sarsilmaz"
const PASSIVE_KEEN_EYE: String = "keskin_goz"
const PASSIVE_EMBER_CHAIN: String = "kor_zinciri"
const PASSIVE_BLOOD_RAGE: String = "kan_ofkesi"
const PASSIVE_FIRST_BLOOD: String = "ilk_kan"


static func _all() -> Array:
	return GameData.table("heroes").get("heroes", [])


static func count() -> int:
	return _all().size()


static func is_valid(hero: int) -> bool:
	return hero >= 0 and hero < count()


static func entry(hero: int) -> Dictionary:
	var list := _all()
	if list.is_empty():
		return {}
	return list[hero if is_valid(hero) else 0]


static func id_of(hero: int) -> String:
	return str(entry(hero).get("id", "hero_knight"))


## Sınıf adı (Şövalye, Okçu, Büyücü).
static func name_of(hero: int) -> String:
	return str(entry(hero).get("name", ""))


## Kahramanın kendi adı (Bora, Ayça, Alaz).
static func given_name_of(hero: int) -> String:
	return str(entry(hero).get("given_name", ""))


static func role_of(hero: int) -> String:
	return str(entry(hero).get("role", ""))


static func text(hero: int, key: String) -> String:
	return str(entry(hero).get(key, ""))


## Seviye 1'deki en yüksek can (seviye ve ekipman bunun üstüne eklenir).
static func max_health(hero: int) -> int:
	return int(entry(hero).get("max_health", Balance.PLAYER_MAX_HEALTH))


## Yürüme hızı (m/sn).
static func speed(hero: int) -> float:
	return float(entry(hero).get("speed", Balance.PLAYER_SPEED))


static func passive(hero: int) -> Dictionary:
	return entry(hero).get("passive", {})


static func passive_id(hero: int) -> String:
	return str(passive(hero).get("id", ""))


static func passive_value(hero: int, key: String, fallback: float = 0.0) -> float:
	return float(passive(hero).get(key, fallback))


## Takım uyumu "Çatlama": üşümüş düşmana ateş isabetinin hasar çarpanı.
static func shatter_scale() -> float:
	return float(GameData.table("heroes").get("combo", {}).get("fire_on_chill", 1.0))


static func combo() -> Dictionary:
	return GameData.table("heroes").get("combo", {})


static func model_path(hero: int) -> String:
	var id := id_of(hero)
	return "res://assets/characters/heroes/%s/%s.glb" % [id, id]
