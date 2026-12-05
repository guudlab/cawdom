class_name CoinDrops
extends Node
## Avda yere düşen altın ve onu toplayan Karga Yoldaş. Yenilen düşman bazen
## (boss her zaman, birkaç tane) yere altın bırakır; kargası olan bir oyuncu
## yakınına gelince kargası onu toplar ve altın av ödülüne eklenir
## (bkz. RewardService). Kararı sunucu verir: yerdeki altınlar (`coins`)
## eşitlenir, toplama herkese bildirilir ve istemci kargayı oraya uçurur.
## Düelloda altın düşmez.

## Her süreçte: `slot` yuvasının kargası `at` noktasındaki altını topladı
## (`gold`: bu oyuncunun bu avda topladığı toplam).
signal collected(slot: int, at: Vector3, gold: int)

static var current: CoinDrops

@export var roster: PlayerRoster
@export var combat_server: CombatServer

# --- Eşitlenen durum ---
## Yerdeki altınlar: her biri (x, düştüğü tick, z).
var coins: PackedVector3Array = PackedVector3Array()

# --- Yalnızca sunucu ---
## Doğrulama testleri için.
var coins_dropped: int = 0
var coins_collected: int = 0
## İstemcide gösterilen toplama sayısı.
var pickups_seen: int = 0
## peer_id -> bu avda toplanan altın.
var _gold: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	current = self
	_rng.randomize()
	combat_server.enemy_killed.connect(_on_enemy_killed)
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(reset)
	roster.peer_rebound.connect(func(old_peer: int, new_peer: int) -> void:
		if _gold.has(old_peer):
			_gold[new_peer] = _gold[old_peer]
			_gold.erase(old_peer))


## Sunucu: yeni av: yerdeki altın ve sayaçlar silinir.
func reset() -> void:
	coins = PackedVector3Array()
	_gold.clear()


## Sunucu: oyuncunun bu avda topladığı altın.
func gold_of(peer_id: int) -> int:
	return int(_gold.get(peer_id, 0))


func _on_enemy_killed(_attacker: int, boss: bool, at: Vector3) -> void:
	if not multiplayer.is_server() or DuelDirector.is_on():
		return
	var count := PetRules.boss_coins() if boss else (1 if _rng.randf() < PetRules.coin_chance() else 0)
	var list := coins
	for i in count:
		var spread := Vector3.ZERO if count == 1 else Vector3(cos(TAU * i / count), 0.0, sin(TAU * i / count)) * 1.4
		if list.size() >= PetRules.max_coins():
			list.remove_at(0)
		list.append(Vector3(at.x + spread.x, float(NetworkTime.tick), at.z + spread.z))
		coins_dropped += 1
	coins = list


func _on_tick(_delta: float, tick: int) -> void:
	if not multiplayer.is_server() or coins.is_empty():
		return
	var kept := PackedVector3Array()
	var range_sq := PetRules.pickup_range() * PetRules.pickup_range()
	for coin in coins:
		var age := tick - int(coin.y)
		if age > PetRules.coin_ticks():
			continue
		# Düşer düşmez toplanmasın: kısa bir süre yerde görünsün.
		var taker: Player = null
		if age >= 12:
			var best := range_sq
			for avatar: Player in roster.slots:
				if avatar.pet_skin < 0 or not avatar.is_targetable():
					continue
				var d := Vector2(avatar.position.x - coin.x, avatar.position.z - coin.z).length_squared()
				if d <= best:
					best = d
					taker = avatar
		if taker == null:
			kept.append(coin)
			continue
		var total := gold_of(taker.peer_id) + PetRules.coin_gold()
		_gold[taker.peer_id] = total
		coins_collected += 1
		_client_collected.rpc(taker.slot, Vector3(coin.x, 0.0, coin.z), total)
	if kept.size() != coins.size():
		coins = kept


@rpc("authority", "call_local", "reliable")
func _client_collected(slot: int, at: Vector3, gold: int) -> void:
	pickups_seen += 1
	collected.emit(slot, at, gold)
