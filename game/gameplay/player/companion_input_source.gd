class_name CompanionInputSource
extends HuntBotInputSource
## Yapay zekâ takım arkadaşının girdisi. Sunucuda üretilir ve diğer oyuncuların
## girdisi gibi ağdan geçer; sunucu bu girdiye de güvenmez (MovementRules,
## bekleme süreleri her zamanki gibi uygulanır).
##
## Av botunun davranışını kullanır (en yakın düşmana saldır, tehlikeden kaç,
## yerdeki arkadaşı kaldır, menzilli silahla mesafe koru). Düşman yokken
## odadaki gerçek oyuncunun yanında durur.

## Oyuncuya bundan uzaksa yanına gider.
const FOLLOW_DISTANCE: float = 2.5


func get_movement() -> Vector2:
	var move := super.get_movement()
	if move != Vector2.ZERO or _nearest() != null:
		return move
	var leader := _leader()
	if leader == null:
		return Vector2.ZERO
	return _walk_to(leader.position, FOLLOW_DISTANCE)


## İzlenecek oyuncu: en yakın gerçek (yapay zekâ olmayan) takım arkadaşı.
func _leader() -> Player:
	var best: Player = null
	var best_distance := INF
	for node in _tree.get_nodes_in_group(&"players"):
		var other := node as Player
		if other == null or other.peer_id <= 0:
			continue
		# Düelloda yalnızca kendi takımındaki oyuncuyu izler.
		if DuelDirector.is_on() and DuelDirector.team_of(other) != DuelDirector.team_of(_avatar):
			continue
		var d := _avatar.position.distance_squared_to(other.position)
		if d < best_distance:
			best_distance = d
			best = other
	return best
