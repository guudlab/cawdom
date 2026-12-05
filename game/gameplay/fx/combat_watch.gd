class_name CombatWatch
extends Node
## Eşitlenen oyun durumundaki değişiklikleri (can azalması, yere düşme, saldırı)
## izleyip olay olarak yayar. Sesler, titreşim ve uçuşan hasar sayıları bu
## olayları dinler; böylece her biri kendi "can azaldı mı?" kontrolünü yazmaz.
##
## Yalnızca görsel ve işitsel geri bildirim içindir: durumu okur, hiçbir şeyi
## değiştirmez. Oyun kuralı buradaki olaylara bağlanmamalıdır; istemcide olaylar
## ağ gecikmesi kadar geç gelir ve nadiren atlanabilir.

signal enemy_damaged(enemy: Enemy, amount: int)
signal enemy_died(enemy: Enemy)
## Düşman saldırısına hazırlanmaya başladı (yerde uyarı belirdi).
signal enemy_attacked(enemy: Enemy)
## Düşmana yeni bir durum bindi (yanma, üşüme). `gained` yalnızca yeni açılan
## bitleri taşır (Element.FLAG_*).
signal enemy_status_gained(enemy: Enemy, gained: int)
signal player_damaged(player: Player, amount: int)
signal player_downed(player: Player)
signal player_revived(player: Player)
signal player_attacked(player: Player)
signal player_used_skill(player: Player)
signal player_dodged(player: Player)

## Odaya girildikten sonra bu süre boyunca olay yayılmaz: ilk eşitleme sırasında
## canların varsayılan değerden gerçek değere inmesi "hasar" sayılmasın.
const SETTLE_SECONDS: float = 0.6

## Karakter (instance id) -> son görülen can (-1: sahnede yok).
var _health: Dictionary[int, int] = {}
## Oyuncu (instance id) -> son görülen kaçınma tick'i.
var _dodge_tick: Dictionary[int, int] = {}
## Düşman (instance id) -> son görülen durum bitleri.
var _status: Dictionary[int, int] = {}
## Düşman (instance id) -> son görülen beyin durumu (EnemyBrain.State).
var _brain: Dictionary[int, int] = {}
var _connected: Dictionary[int, bool] = {}
var _settle_left: float = SETTLE_SECONDS


## Bilinen durumu unutur. Odaya girerken ve çıkarken çağrılır.
func reset() -> void:
	_health.clear()
	_dodge_tick.clear()
	_status.clear()
	_brain.clear()
	_settle_left = SETTLE_SECONDS


func _process(delta: float) -> void:
	var quiet := _settle_left > 0.0
	if quiet:
		_settle_left -= delta
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null:
			_watch_enemy(enemy, quiet)
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as Player
		if player != null:
			_watch_player(player, quiet)


func _watch_enemy(enemy: Enemy, quiet: bool) -> void:
	var id := enemy.get_instance_id()
	var health := enemy.health if enemy.active else -1
	var before: int = _health.get(id, -1)
	_health[id] = health
	var flags := enemy.status_flags if health > 0 else 0
	var gained := flags & ~int(_status.get(id, 0))
	_status[id] = flags
	if not quiet and gained != 0:
		enemy_status_gained.emit(enemy, gained)
	var ai := enemy as AiEnemy
	if ai != null:
		var state := ai.state if health > 0 else EnemyBrain.State.IDLE
		var state_before: int = _brain.get(id, state)
		_brain[id] = state
		if not quiet and state == EnemyBrain.State.WINDUP and state_before != EnemyBrain.State.WINDUP:
			enemy_attacked.emit(enemy)
	if quiet or before <= 0 or health < 0 or health >= before:
		return
	enemy_damaged.emit(enemy, before - health)
	if health == 0:
		enemy_died.emit(enemy)


func _watch_player(player: Player, quiet: bool) -> void:
	var id := player.get_instance_id()
	if not _connected.has(id):
		_connected[id] = true
		player.attack_shown.connect(func() -> void: player_attacked.emit(player))
		player.skill_shown.connect(func() -> void: player_used_skill.emit(player))

	var seated := player.peer_id != 0
	var health := player.health if seated else -1
	var before: int = _health.get(id, -1)
	_health[id] = health
	var dodge := player.dodge_tick
	var dodge_before: int = _dodge_tick.get(id, dodge)
	_dodge_tick[id] = dodge
	if quiet or not seated:
		return

	if before > 0 and health >= 0 and health < before:
		player_damaged.emit(player, before - health)
		if health == 0:
			player_downed.emit(player)
	elif before == 0 and health > 0:
		player_revived.emit(player)
	# Kaçınma tick'i ileri gittiyse ve kaçınma hâlâ sürüyorsa yeni başlamıştır.
	if dodge > dodge_before and DodgeRules.is_dodging(dodge, NetworkTime.tick):
		player_dodged.emit(player)
