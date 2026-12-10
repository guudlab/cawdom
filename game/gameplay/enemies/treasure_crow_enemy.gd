class_name TreasureCrowEnemy
extends AiEnemy
## Hazine Kargası: altın kesesi taşıyan, taçlı altın karga. Saldırmaz; en yakın
## oyuncudan kaçar (bkz. TreasureCrowServer, TreasureCrowRules). Görünüşü
## Karga Yoldaş'ın modelidir (CrowPet, "altin" rengi), büyütülmüş ve altında
## bir kese ile. Dalga sayılarına girmez (HuntDirector onu havuza almaz).

var _bag: MeshInstance3D
var _flap_time: float = 0.0


func _ready() -> void:
	super()
	if DisplayServer.get_name() == "headless":
		return
	var crow := body as CrowPet
	if crow != null:
		crow.set_skin("altin")
	# Altın kesesi: karganın sırtında sallanır.
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("8a5a2b")
	cloth.roughness = 0.9
	_bag = MeshInstance3D.new()
	_bag.mesh = sphere
	_bag.material_override = cloth
	# Sırtında büyük kese: yukarıdan bakan kamerada görünür.
	_bag.scale = Vector3(0.44, 0.4, 0.44)
	_bag.position = Vector3(0.0, 0.3, 0.22)
	body.add_child(_bag)
	var knot := MeshInstance3D.new()
	knot.mesh = sphere
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffd24a")
	gold.metallic = 0.6
	gold.roughness = 0.35
	gold.emission_enabled = true
	gold.emission = Color("ffb800")
	gold.emission_energy_multiplier = 0.4
	knot.material_override = gold
	knot.scale = Vector3(0.6, 0.3, 0.6)
	knot.position = Vector3(0.0, 0.5, 0.0)
	_bag.add_child(knot)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffcf4a")
	glow.light_energy = 1.6
	glow.omni_range = 2.6
	glow.position = Vector3(0.0, 0.4, 0.0)
	visual.add_child(glow)


func _make_attacks() -> Array[EnemyStats]:
	return [stats_for_crow()]


## Saldırısı yoktur; bu sayılar yalnızca can, boy ve hız içindir.
static func stats_for_crow() -> EnemyStats:
	var s := EnemyStats.new()
	s.max_health = TreasureCrowRules.max_health()
	s.radius = TreasureCrowRules.radius()
	s.speed = TreasureCrowRules.speed()
	s.attack_range = 0.0
	s.damage = 0
	s.shape = EnemyStats.Shape.CIRCLE
	s.strike_range = 0.1
	return s


func display_name() -> String:
	return "Hazine Kargası"


func kind() -> String:
	return "treasure_crow"


func _hover_height() -> float:
	return 1.1


## Sunucu: yapay zekâ yerine kaçış. `direction` TreasureCrowServer'dan gelir.
func server_tick(
	_delta: float,
	_tick: int,
	_targets: Array[Vector3],
	_other_positions: Array[Vector3] = [],
	_other_radii: Array[float] = []
) -> void:
	pass


## Sunucu: `direction` yönünde bir tick ilerler. Döner: gerçekten gidilen yol.
func flee(direction: Vector3, delta: float, tick: int) -> float:
	if not is_targetable():
		return 0.0
	var slow := StatusRules.speed_scale(chill_until, tick, chill_factor())
	var before := position
	position = ArenaMap.resolve(position + direction * stats().speed * slow * delta, radius())
	var moved := Vector3(position.x - before.x, 0.0, position.z - before.z)
	if moved.length_squared() > 0.000001:
		facing = moved.normalized()
	return moved.length()


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_flap_time += delta
	var crow := body as CrowPet
	if crow != null:
		var flap := sin(_flap_time * 20.0) * 0.6
		for i in crow._wings.size():
			crow._wings[i].rotation.z = flap * (1.0 if i == 0 else -1.0)
	if _bag != null:
		_bag.rotation.z = sin(_flap_time * 5.0) * 0.18
