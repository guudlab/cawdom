class_name PlayerSpawner
extends Node
## Bağlanan her oyuncu için bir karakter oluşturur. Karakterin sahibi her zaman
## sunucudur (peer 1); yalnızca Input düğümünün sahibi oyuncudur.

signal avatar_spawned(avatar: Player)
signal avatar_removed(peer_id: int)

@export var player_scene: PackedScene
@export var spawn_root: Node
@export var combat_server: CombatServer

var avatars: Dictionary[int, Player] = {}


func _ready() -> void:
	NetworkEvents.on_client_start.connect(_spawn)
	NetworkEvents.on_peer_join.connect(_on_peer_join)
	NetworkEvents.on_peer_leave.connect(_despawn)
	NetworkEvents.on_client_stop.connect(_despawn_all)
	NetworkEvents.on_server_stop.connect(_despawn_all)


## Oyuncunun doğuş noktası. Sunucu ve istemciler aynı noktayı hesaplar.
static func spawn_position(peer_id: int) -> Vector3:
	var slot := absi(peer_id) % Session.MAX_PLAYERS
	return Vector3((slot - 1.5) * 2.0, 0.0, 5.0)


func _on_peer_join(peer_id: int) -> void:
	# Dedicated server (peer 1) oyuncu değildir, karakteri olmaz.
	if peer_id == 1:
		return
	_spawn(peer_id)


func _spawn(peer_id: int) -> void:
	if avatars.has(peer_id) or player_scene == null:
		return

	var avatar := player_scene.instantiate() as Player
	avatar.name = "Player_%d" % peer_id
	avatar.peer_id = peer_id
	avatar.position = spawn_position(peer_id)
	avatar.set_multiplayer_authority(1)

	var input := avatar.get_node("Input") as PlayerInput
	input.set_multiplayer_authority(peer_id)
	if peer_id == multiplayer.get_unique_id():
		input.source = _make_input_source(avatar)

	if multiplayer.is_server() and combat_server != null:
		avatar.melee_swing.connect(combat_server.resolve_melee)

	avatars[peer_id] = avatar
	spawn_root.add_child(avatar)
	print("[spawner] karakter oluşturuldu: peer=%d" % peer_id)
	avatar_spawned.emit(avatar)


func _make_input_source(avatar: Player) -> InputSource:
	if LaunchOptions.bot:
		var dummies := get_tree().get_nodes_in_group(&"enemies")
		var target := Vector3.ZERO
		if not dummies.is_empty():
			target = (dummies[avatar.peer_id % dummies.size()] as Node3D).position
		return BotInputSource.new(avatar, target)
	return KeyboardInputSource.new()


func _despawn(peer_id: int) -> void:
	if not avatars.has(peer_id):
		return
	avatars[peer_id].queue_free()
	avatars.erase(peer_id)
	avatar_removed.emit(peer_id)


func _despawn_all() -> void:
	for peer_id: int in avatars.keys():
		_despawn(peer_id)


func local_avatar() -> Player:
	return avatars.get(multiplayer.get_unique_id())
