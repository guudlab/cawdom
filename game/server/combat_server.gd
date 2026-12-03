class_name CombatServer
extends Node
## Hasarın tek sahibi. Yalnızca sunucuda iş yapar; istemcide bu düğüm vardır
## ama hiçbir sonuç üretmez.

## Sunucu: bir oyuncu bir düşmandan `amount` can götürdü (av özeti için).
signal enemy_damaged(attacker_peer: int, amount: int)
## Sunucu: bir oyuncu `amount` can kaybetti; bu vuruşla yere düştüyse `downed`.
signal player_damaged(peer_id: int, amount: int, downed: bool)

## Doğrulama testleri için: oyuncuların düşmanlara isabet sayısı ve düşmanların
## oyunculara isabet sayısı.
var hits_resolved: int = 0
var player_hits: int = 0
## Kaçınma sayesinde boşa giden düşman vuruşu sayısı.
var strikes_dodged: int = 0
## Yeteneğin düşmanlara isabet sayısı.
var skill_hits: int = 0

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
				"by": attacker.peer_id,
			})


## Oyuncunun yeteneği (dönen darbe): çevresindeki tüm düşmanlara isabet eder.
func resolve_skill(attacker: Player) -> void:
	if not multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_targetable():
			continue
		if CombatRules.in_circle(attacker.position, Balance.SKILL_RADIUS, enemy.position, enemy.radius()):
			_pending_hits.append({
				"target": enemy,
				"amount": CombatRules.damage(Balance.SKILL_DAMAGE, 0, 0),
				"by": attacker.peer_id,
			})
			skill_hits += 1


## Düşmanın vuruşu. Vuruş alanı o anki konum, yön ve nişan noktasıyla
## sabitlenir; kimin vurulduğuna birkaç tick sonra karar verilir (bkz.
## `_resolve_due_strikes`).
func queue_enemy_strike(enemy: AiEnemy, tick: int, players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	# Vuruş anındaki konumlar: telegraf bittikten sonra alana giren oyuncu vurulmaz.
	var positions: Dictionary = {}
	for player in players:
		positions[player] = player.position
	_pending_strikes.append({
		"origin": enemy.position,
		"facing": enemy.facing,
		"aim": enemy.aim_point,
		"stats": enemy.stats(),
		"tick": tick,
		"resolve_tick": tick + Balance.STRIKE_GRACE_TICKS,
		"players": players,
		"positions": positions,
	})


## Oyuncu bu vuruşun alanında mı?
static func strike_covers(strike: Dictionary, target: Vector3) -> bool:
	var stats: EnemyStats = strike["stats"]
	if stats.shape == EnemyStats.Shape.CIRCLE:
		return CombatRules.in_circle(strike["aim"], stats.strike_range, target, Balance.PLAYER_RADIUS)
	return CombatRules.melee_hits(
		strike["origin"], strike["facing"], target,
		stats.strike_range, stats.strike_half_angle_deg, Balance.PLAYER_RADIUS)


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
			# Oyuncu hem vuruş anında hem de şimdi (gecikmeli girdiler işlendikten
			# sonra) alandaysa vurulur. Zamanında çıkan da, sonradan giren de vurulmaz.
			var at_strike: Vector3 = (strike["positions"] as Dictionary).get(player, player.position)
			var in_area := strike_covers(strike, at_strike) and strike_covers(strike, player.position)
			# Vuruş anında kaçınıyor muydu? O tick'in girdisi artık sunucuda.
			if DodgeRules.is_invulnerable(player.dodge_tick, strike["tick"]):
				if in_area or DodgeRules.is_dodging(player.dodge_tick, strike["tick"]):
					strikes_dodged += 1
				continue
			if in_area:
				_pending_hits.append({
					"target": player,
					"amount": CombatRules.damage((strike["stats"] as EnemyStats).damage, 0, 0),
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
				var before := enemy.health
				enemy.take_damage(hit["amount"])
				hits_resolved += 1
				enemy_damaged.emit(int(hit.get("by", 0)), before - enemy.health)
		elif target is Player:
			var player := target as Player
			if player.is_targetable():
				var before := player.health
				player.take_damage(hit["amount"])
				player_hits += 1
				player_damaged.emit(player.peer_id, before - player.health, player.is_downed())
	_pending_hits.clear()
