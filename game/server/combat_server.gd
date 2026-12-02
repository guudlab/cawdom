class_name CombatServer
extends Node
## Hasarın tek sahibi. Yalnızca sunucuda iş yapar; istemcide bu düğüm vardır
## ama hiçbir sonuç üretmez.

## Doğrulama testleri için: oyuncuların düşmanlara isabet sayısı ve düşmanların
## oyunculara isabet sayısı.
var hits_resolved: int = 0
var player_hits: int = 0
## Kaçınma sayesinde boşa giden düşman vuruşu sayısı.
var strikes_dodged: int = 0

# İsabetler rollback döngüsü içinde hesaplanır ama bir sonraki tick'in başında
# uygulanır. netfox, sunucuya ait durumu her tick'in sonunda kaydeder ve tick
# döngüsü bitince bu kayıttan geri yükler; bu yüzden can yalnızca tick içinde
# değiştirilmelidir (döngü dışında yapılan değişiklik kaybolur).
var _pending_hits: Array[Dictionary] = []

# Düşman vuruşları STRIKE_GRACE_TICKS kadar sonra sonuçlandırılır (bkz. Balance).
var _pending_strikes: Array[Dictionary] = []


func _ready() -> void:
	NetworkTime.before_tick.connect(_before_tick)
	NetworkEvents.on_server_stop.connect(clear)


func clear() -> void:
	_pending_hits.clear()
	_pending_strikes.clear()


## Oyuncunun yakın saldırısı: öndeki yay içindeki tüm düşmanlara isabet eder.
func resolve_melee(attacker: Player) -> void:
	if not multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_targetable():
			continue
		var hit := CombatRules.melee_hits(
			attacker.position,
			attacker.facing,
			enemy.position,
			Balance.MELEE_RANGE,
			Balance.MELEE_HALF_ANGLE_DEG,
			enemy.radius()
		)
		if hit:
			# PLACEHOLDER: saldırı gücü ve savunma ekipmandan gelecek.
			_pending_hits.append({
				"target": enemy,
				"amount": CombatRules.damage(Balance.MELEE_BASE_DAMAGE, 0, 0),
			})


## Düşmanın vuruşu. Vuruş alanı o anki konum ve yönle sabitlenir; kimin
## vurulduğuna birkaç tick sonra karar verilir.
func queue_enemy_strike(enemy: ChaserEnemy, tick: int, players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	_pending_strikes.append({
		"origin": enemy.position,
		"facing": enemy.facing,
		"tick": tick,
		"resolve_tick": tick + Balance.STRIKE_GRACE_TICKS,
		"players": players,
	})


func _before_tick(_delta: float, tick: int) -> void:
	_resolve_due_strikes(tick)
	_apply_pending_hits()


func _resolve_due_strikes(tick: int) -> void:
	if _pending_strikes.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for strike in _pending_strikes:
		if tick < strike["resolve_tick"]:
			remaining.append(strike)
			continue
		var players: Array[Player] = strike["players"]
		for player in players:
			if not is_instance_valid(player) or not player.is_targetable():
				continue
			var in_area := CombatRules.melee_hits(
				strike["origin"],
				strike["facing"],
				player.position,
				Balance.CHASER_STRIKE_RANGE,
				Balance.CHASER_STRIKE_HALF_ANGLE_DEG,
				Balance.PLAYER_RADIUS
			)
			# Vuruş anında kaçınıyor muydu? O tick'in girdisi artık sunucuda.
			if DodgeRules.is_invulnerable(player.dodge_tick, strike["tick"]):
				if in_area or DodgeRules.is_dodging(player.dodge_tick, strike["tick"]):
					strikes_dodged += 1
				continue
			if in_area:
				_pending_hits.append({
					"target": player,
					"amount": CombatRules.damage(Balance.CHASER_DAMAGE, 0, 0),
				})
	_pending_strikes = remaining


func _apply_pending_hits() -> void:
	if _pending_hits.is_empty():
		return
	for hit in _pending_hits:
		var target: Variant = hit["target"]
		if not is_instance_valid(target):
			continue
		if target is Enemy:
			var enemy := target as Enemy
			if enemy.is_targetable():
				enemy.take_damage(hit["amount"])
				hits_resolved += 1
		elif target is Player:
			var player := target as Player
			if player.is_targetable():
				player.take_damage(hit["amount"])
				player_hits += 1
	_pending_hits.clear()
