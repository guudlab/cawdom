class_name ReviveServer
extends Node
## Takım arkadaşını kaldırma (revive). Yalnızca sunucuda karar verir: yere düşen
## oyuncunun yanında hayatta bir takım arkadaşı yeterince uzun durursa oyuncu
## kalkar. İlerleme (`Player.revive_progress`) istemcilere eşitlenir ve yalnızca
## gösterim içindir; istemci kimseyi kaldıramaz.

## Sunucu: `helper_peer`, yerdeki `target_peer` oyuncusunu kaldırdı.
signal revived(helper_peer: int, target_peer: int)

@export var roster: PlayerRoster

## Doğrulama testleri için: tamamlanan kaldırma sayısı.
var revives: int = 0


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(func() -> void: revives = 0)


func _on_tick(_delta: float, _tick: int) -> void:
	if not multiplayer.is_server():
		return
	var avatars: Array[Player] = []
	for avatar: Player in roster.avatars.values():
		avatars.append(avatar)
	for avatar in avatars:
		var downed := avatar.is_downed()
		var helper: Player = null
		if downed:
			for other in avatars:
				if other != avatar and other.is_targetable() \
						and ReviveRules.in_range(avatar.position, other.position):
					helper = other
					break
		avatar.revive_progress = ReviveRules.step(avatar.revive_progress, downed, helper != null)
		if downed and ReviveRules.is_complete(avatar.revive_progress):
			avatar.revive()
			revives += 1
			# Birden çok kişi yanındaysa kaldırma ilk bulunana yazılır.
			revived.emit(helper.peer_id if helper != null else 0, avatar.peer_id)
