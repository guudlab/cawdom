class_name HeroCatalog
extends RefCounted
## Seçilebilir kahramanların listesi. Sıra numarası (0, 1, 2...) ağ üzerinden
## gönderilen kahraman kimliğidir; bu yüzden sıra değiştirilmez, yeni kahraman
## sona eklenir.
##
## PLACEHOLDER: Kahramanlar şimdilik yalnızca görünüm olarak farklıdır; hepsi
## aynı saldırı ve yeteneği kullanır. Sınıfa özel kurallar sonraki fazda gelecek.

const HEROES: Array[Dictionary] = [
	{"id": "hero_knight", "name": "Şövalye", "role": "Yakın dövüş"},
	{"id": "hero_archer", "name": "Okçu", "role": "Menzilli"},
	{"id": "hero_mage", "name": "Büyücü", "role": "Büyü"},
]


static func count() -> int:
	return HEROES.size()


static func is_valid(hero: int) -> bool:
	return hero >= 0 and hero < HEROES.size()


static func id_of(hero: int) -> String:
	return HEROES[hero if is_valid(hero) else 0]["id"]


static func name_of(hero: int) -> String:
	return HEROES[hero if is_valid(hero) else 0]["name"]


static func role_of(hero: int) -> String:
	return HEROES[hero if is_valid(hero) else 0]["role"]


static func model_path(hero: int) -> String:
	var id := id_of(hero)
	return "res://assets/characters/heroes/%s/%s.glb" % [id, id]
