class_name QuestService
extends Node
## Görev sayaçları: av bitince sunucu, oyuncunun bu avdaki sayaçlarını
## (HuntSummary: yenilen düşman, boss, kaldırma, yere düşme; BoonServer:
## seçilen lütuflar) görev olaylarına çevirir ve kaydeder. Düellonun sayaçlarını
## DuelDirector yazar.
##
## PLACEHOLDER (TEST MODU): Nakama'da görev kaydı henüz yok; olaylar yalnızca
## odayı açan cihazdaki oyuncunun test kaydına (TestSave) yazılır. Sunucu
## gelince aynı olaylar grant_hunt_reward ile Nakama'ya gidecek.

@export var hunt: HuntDirector
@export var summary: HuntSummary

## Doğrulama testleri için: yazılan son olaylar.
var last_events: Dictionary = {}
## Doğrulama testleri için: kuleye yazılan son kayıt.
var last_tower: Dictionary = {}
## Doğrulama testleri için: Günün Avı'na yazılan son kayıt.
var last_daily: Dictionary = {}
## Doğrulama testleri için: Canavar Defteri'ne yazılan son sayaçlar.
var last_bestiary: Dictionary = {}


func _ready() -> void:
	hunt.hunt_ended.connect(_on_hunt_ended)
	hunt.tower_floor_cleared.connect(_on_tower_floor_cleared)


## Kule: her geçilen kat hemen rekora yazılır (koşu yarıda kalsa da kaybolmaz).
func _on_tower_floor_cleared(floor_number: int, players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	for player in players:
		if TestSave.applies_to(player.peer_id, multiplayer.get_unique_id()):
			last_tower = TestSave.shared().record_tower(floor_number)
			print("[tower] kat kaydı: kat %d -> %s" % [floor_number, last_tower])


## Av sonunda bir oyuncunun görev olayları. `humans`: odadaki gerçek oyuncu sayısı.
static func hunt_events(stats: Dictionary, victory: bool, waves_cleared: int,
		boss_defeated: bool, humans: int, boons: int) -> Dictionary:
	return {
		"hunts": 1,
		"hunt_wins": 1 if victory else 0,
		"waves": waves_cleared,
		"kills": int(stats.get("kills", 0)),
		"boss_kills": int(stats.get("boss_kills", 0)),
		"revives": int(stats.get("revives", 0)),
		"friend_hunts": 1 if humans >= 2 else 0,
		"clean_wins": 1 if victory and int(stats.get("downs", 0)) == 0 else 0,
		"chapters": 1 if victory and boss_defeated else 0,
		"boons": boons,
	}


## Düello sonunda bir oyuncunun görev olayları.
static func duel_events(won: bool, knockdowns: int) -> Dictionary:
	return {"duels": 1, "duel_wins": 1 if won else 0, "knockdowns": maxi(knockdowns, 0)}


func _on_hunt_ended(_hunt_id: String, players: Array[Player], victory: bool,
		waves_cleared: int, boss_defeated: bool) -> void:
	if not multiplayer.is_server():
		return
	var humans := 0
	for player in players:
		if player.peer_id != 0 and not CompanionRules.is_companion(player.peer_id):
			humans += 1
	for player in players:
		if CompanionRules.is_companion(player.peer_id) or player.peer_id == 0:
			continue
		var boons := 0
		for level: Variant in player.boons.values():
			boons += int(level)
		var events := hunt_events(summary.stats_of(player.peer_id), victory, waves_cleared,
				boss_defeated, humans, boons)
		print("[quest] oyuncu %d av olayları: %s" % [player.peer_id, events])
		if TestSave.applies_to(player.peer_id, multiplayer.get_unique_id()):
			last_events = events
			TestSave.shared().add_quest_events(events)
			# Canavar Defteri: takımın bu avda yendiği canavarlar.
			last_bestiary = summary.kind_kills()
			TestSave.shared().add_bestiary_kills(last_bestiary)
			# Karga Kulesi: geçilen en yüksek kat bu haftanın rekoruna yazılır.
			if hunt.tower:
				last_tower = TestSave.shared().record_tower(hunt.last_floor)
				print("[tower] kayıt: %s" % last_tower)
			# Günün Avı: takımın puanı günün rekoruna ve haftalık toplama yazılır.
			if hunt.daily:
				last_daily = TestSave.shared().record_daily(hunt.daily_score)
				print("[daily] kayıt: %s" % JSON.stringify(last_daily))
