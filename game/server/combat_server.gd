class_name CombatServer
extends Node
## Hasarın tek sahibi. Yalnızca sunucuda iş yapar; istemcide bu düğüm vardır
## ama hiçbir sonuç üretmez.

## Doğrulama testleri için: sunucuda sonuçlanan isabet sayısı.
var hits_resolved: int = 0

# İsabetler rollback döngüsü içinde hesaplanır ama bir sonraki tick'in başında
# uygulanır. netfox, sunucuya ait durumu her tick'in sonunda kaydeder ve tick
# döngüsü bitince bu kayıttan geri yükler; bu yüzden can yalnızca tick içinde
# değiştirilmelidir (döngü dışında yapılan değişiklik kaybolur).
var _pending_hits: Array[Dictionary] = []


func _ready() -> void:
	NetworkTime.before_tick.connect(_apply_pending_hits)


func resolve_melee(attacker: Player) -> void:
	if not multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var dummy := node as TrainingDummy
		if dummy == null or dummy.health <= 0:
			continue
		var hit := CombatRules.melee_hits(
			attacker.position,
			attacker.facing,
			dummy.position,
			Balance.MELEE_RANGE,
			Balance.MELEE_HALF_ANGLE_DEG,
			Balance.DUMMY_RADIUS
		)
		if hit:
			# PLACEHOLDER: saldırı gücü ve savunma Faz 2'de ekipmandan gelecek.
			_pending_hits.append({
				"target": dummy,
				"amount": CombatRules.damage(Balance.MELEE_BASE_DAMAGE, 0, 0),
			})


func _apply_pending_hits(_delta: float, _tick: int) -> void:
	if _pending_hits.is_empty():
		return
	for hit in _pending_hits:
		var dummy := hit["target"] as TrainingDummy
		if is_instance_valid(dummy) and dummy.health > 0:
			dummy.take_damage(hit["amount"])
			hits_resolved += 1
	_pending_hits.clear()
