class_name PetDirector
extends Node3D
## Sahnedeki Karga Yoldaşlar ve yerdeki altınlar (yalnızca görsel). Her yuvanın
## kargası (Player.pet_skin >= 0 ise) sahibinin yanında uçar; CoinDrops'un
## eşitlediği altınlar yerde döner, toplanınca karga oraya süzülür.

const COIN_POOL: int = 16

var roster: PlayerRoster

var _crows: Dictionary = {}  # slot -> CrowPet
var _coins: Array[MeshInstance3D] = []
var _connected: bool = false
var _time: float = 0.0


func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.22
	disc.bottom_radius = 0.22
	disc.height = 0.06
	disc.radial_segments = 14
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffc94d")
	material.metallic = 0.6
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission = Color("f2ad33")
	material.emission_energy_multiplier = 0.35
	for i in COIN_POOL:
		var coin := MeshInstance3D.new()
		coin.mesh = disc
		coin.material_override = material
		coin.rotation_degrees = Vector3(90, 0, 0)
		coin.visible = false
		add_child(coin)
		_coins.append(coin)


func _process(delta: float) -> void:
	if roster == null:
		return
	_time += delta
	if not _connected and CoinDrops.current != null:
		_connected = true
		CoinDrops.current.collected.connect(_on_collected)
	var active := Session.is_active()
	for avatar: Player in roster.slots:
		var wants := active and avatar.peer_id != 0 and avatar.pet_skin >= 0 and avatar.visible
		var crow: CrowPet = _crows.get(avatar.slot)
		if wants and crow == null:
			crow = CrowPet.new()
			crow.owner_player = avatar
			add_child(crow)
			crow.global_position = avatar.global_position + CrowPet.FOLLOW_OFFSET
			_crows[avatar.slot] = crow
		elif not wants and crow != null:
			crow.queue_free()
			_crows.erase(avatar.slot)
			crow = null
		if crow != null:
			crow.set_skin(PetRules.id_at(avatar.pet_skin))
	var list := CoinDrops.current.coins if CoinDrops.current != null and active else PackedVector3Array()
	for i in _coins.size():
		var coin := _coins[i]
		coin.visible = i < list.size()
		if coin.visible:
			var spot := list[i]
			coin.position = Vector3(spot.x, 0.35 + sin(_time * 3.0 + i) * 0.08, spot.z)
			coin.rotation = Vector3(PI * 0.5, 0.0, _time * 3.0 + i)


func _on_collected(slot: int, at: Vector3, _gold: int) -> void:
	var crow: CrowPet = _crows.get(slot)
	if crow != null:
		crow.fetch(at)
