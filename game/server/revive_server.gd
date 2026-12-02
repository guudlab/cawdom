class_name ReviveServer
extends Node
## Takım arkadaşını kaldırma (revive). Yalnızca sunucuda karar verir: yere düşen
## oyuncunun yanında hayatta bir takım arkadaşı yeterince uzun durursa oyuncu
## kalkar. İlerleme (`Player.revive_progress`) istemcilere eşitlenir ve yalnızca
## gösterim içindir; istemci kimseyi kaldıramaz.

@export var roster: PlayerRoster

## Doğrulama testleri için: tamamlanan kaldırma sayısı.
var revives: int = 0

var _test_down_done: bool = false


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(func() -> void:
		revives = 0
		_test_down_done = false)


func _on_tick(_delta: float, tick: int) -> void:
	if not multiplayer.is_server():
		return
	var avatars: Array[Player] = []
	for avatar: Player in roster.avatars.values():
		avatars.append(avatar)
	if LaunchOptions.test_down_tick > 0 and not _test_down_done \
			and tick >= LaunchOptions.test_down_tick and avatars.size() >= 2:
		# Yalnızca test (`--test-down-tick`): iki oyuncu da odadayken, bu tick'ten
		# sonraki ilk fırsatta ilk oyuncuyu bir kez yere düşür.
		_test_down_done = true
		avatars[0].take_damage(avatars[0].health)
		print("[revive] test: oyuncu %d yere düşürüldü (tick %d)" % [avatars[0].peer_id, tick])
	for avatar in avatars:
		var downed := avatar.is_downed()
		var helper_near := false
		if downed:
			for other in avatars:
				if other != avatar and other.is_targetable() \
						and ReviveRules.in_range(avatar.position, other.position):
					helper_near = true
					break
		avatar.revive_progress = ReviveRules.step(avatar.revive_progress, downed, helper_near)
		if downed and ReviveRules.is_complete(avatar.revive_progress):
			avatar.revive()
			revives += 1
