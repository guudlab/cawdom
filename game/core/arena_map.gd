class_name ArenaMap
extends RefCounted
## Haritanın oyun kurallarını etkileyen kısmı: içinden geçilemeyen engeller.
## Saf veridir ve saf fonksiyonlardır; istemci tahmini ve sunucu aynı kodu
## çalıştırdığı için engellere çarpma iki tarafta birebir aynı sonucu verir.
## Görsel sahne (MapScenery) de aynı listeden kurulur; böylece gördüğün kaya ile
## çarptığın kaya hep aynı yerdedir.
##
## Yerleşimler: her av bölümünün haritası (LAYOUTS; bölüm verisindeki "map")
## ve düello için simetrik yerleşim (DUEL_OBSTACLES). Hangisinin geçerli olduğu
## oda moduna ve bölüme göre her süreçte ayarlanır (`use_duel`,
## `use_hunt_layout`); sunucu ve istemci aynı listeyi kullanır.
##
## PLACEHOLDER: Harita tanımları veri dosyalarına taşınacak.

## Yeni türler sona eklenir; mevcut sayısal değerler değişmesin.
enum Kind { ROCK, TREE, HUT, CHEST, PINE, THORN_TREE, STUMP, LOG, TENT, PILLAR, PILLAR_BROKEN, BARREL, CRATE,
	DEAD_TREE, DEAD_TREE_TALL, MARSH_ROCK, MARSH_ROCK_FLAT, FROST_PINE, FROST_PINE_TALL, ICE_ROCK, ICE_ROCK_BIG }

## Engeller: tür, merkez (x, z), çarpışma yarıçapı (metre), görselin dönüşü (derece).
const OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.ROCK, "x": -6.0, "z": -1.5, "radius": 1.1, "turn": 20.0},
	{"kind": Kind.ROCK, "x": 6.5, "z": 2.5, "radius": 0.9, "turn": 140.0},
	{"kind": Kind.TREE, "x": 5.5, "z": -12.0, "radius": 0.6, "turn": 0.0},
	{"kind": Kind.TREE, "x": -7.5, "z": 6.5, "radius": 0.6, "turn": 75.0},
	{"kind": Kind.TREE, "x": 10.0, "z": -4.0, "radius": 0.6, "turn": 200.0},
	{"kind": Kind.HUT, "x": -10.5, "z": -10.5, "radius": 2.3, "turn": 135.0},
	{"kind": Kind.CHEST, "x": -7.4, "z": -11.2, "radius": 0.55, "turn": 160.0},
	{"kind": Kind.PINE, "x": -11.5, "z": 1.0, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.PINE, "x": 11.0, "z": 9.0, "radius": 0.6, "turn": 110.0},
	{"kind": Kind.THORN_TREE, "x": 9.5, "z": -10.0, "radius": 0.5, "turn": 250.0},
	{"kind": Kind.STUMP, "x": -3.0, "z": 10.5, "radius": 0.6, "turn": 40.0},
	{"kind": Kind.LOG, "x": 11.5, "z": -2.5, "radius": 0.75, "turn": 15.0},
	# Kaşif kampı (sol alt köşe).
	{"kind": Kind.TENT, "x": -11.6, "z": 10.6, "radius": 1.1, "turn": 55.0},
	{"kind": Kind.BARREL, "x": -8.6, "z": 12.2, "radius": 0.4, "turn": 20.0},
	{"kind": Kind.CRATE, "x": -7.4, "z": 12.4, "radius": 0.45, "turn": 10.0},
	# Eski taş sütunlar (üst kenar).
	{"kind": Kind.PILLAR, "x": 4.0, "z": -12.8, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 6.4, "z": -12.6, "radius": 0.45, "turn": 30.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -3.2, "z": -12.9, "radius": 0.45, "turn": 200.0},
]

## Sisli Bataklık (bölüm 2): kuru ağaçlar, yosunlu kayalar, yıkık taş kalıntılar.
## Ortası (oyuncuların başladığı çamur alanı) ve boss'un doğduğu kuzey açık kalır.
const MARSH_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.DEAD_TREE, "x": -11.5, "z": -6.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.DEAD_TREE_TALL, "x": 7.5, "z": -9.5, "radius": 0.6, "turn": 200.0},
	{"kind": Kind.DEAD_TREE, "x": 9.5, "z": 6.5, "radius": 0.6, "turn": 120.0},
	{"kind": Kind.DEAD_TREE_TALL, "x": -11.0, "z": 8.5, "radius": 0.6, "turn": 300.0},
	{"kind": Kind.MARSH_ROCK, "x": -3.5, "z": -9.0, "radius": 1.0, "turn": 15.0},
	{"kind": Kind.MARSH_ROCK_FLAT, "x": 5.0, "z": -2.5, "radius": 0.9, "turn": 80.0},
	{"kind": Kind.MARSH_ROCK, "x": -9.5, "z": 1.5, "radius": 0.9, "turn": 160.0},
	{"kind": Kind.MARSH_ROCK_FLAT, "x": 11.5, "z": -1.0, "radius": 0.8, "turn": 250.0},
	{"kind": Kind.LOG, "x": -5.0, "z": 10.5, "radius": 0.75, "turn": 70.0},
	{"kind": Kind.LOG, "x": 4.0, "z": 11.5, "radius": 0.75, "turn": 160.0},
	{"kind": Kind.STUMP, "x": 12.0, "z": 11.0, "radius": 0.6, "turn": 20.0},
	{"kind": Kind.STUMP, "x": -12.5, "z": -11.5, "radius": 0.6, "turn": 200.0},
	# Bataklığa gömülmüş eski kalıntılar (kuzey kenarı ve batı).
	{"kind": Kind.PILLAR_BROKEN, "x": -0.5, "z": -12.8, "radius": 0.45, "turn": 40.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 2.2, "z": -12.5, "radius": 0.45, "turn": 190.0},
	{"kind": Kind.PILLAR, "x": -12.8, "z": -3.5, "radius": 0.45, "turn": 0.0},
]

## Donmuş Geçit (bölüm 3): karlı çamlar, buzlu kayalar, donmuş kuru ağaçlar.
## Ortadaki donmuş göl (oyuncuların başladığı yer) ve boss'un doğduğu kuzey açık kalır.
const FROST_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.FROST_PINE, "x": -11.5, "z": -8.0, "radius": 0.6, "turn": 20.0},
	{"kind": Kind.FROST_PINE, "x": 11.0, "z": -10.0, "radius": 0.6, "turn": 140.0},
	{"kind": Kind.FROST_PINE_TALL, "x": -12.0, "z": 6.0, "radius": 0.6, "turn": 80.0},
	{"kind": Kind.FROST_PINE_TALL, "x": 12.0, "z": 4.5, "radius": 0.6, "turn": 260.0},
	{"kind": Kind.FROST_PINE, "x": 8.5, "z": 11.5, "radius": 0.6, "turn": 310.0},
	{"kind": Kind.FROST_PINE, "x": -7.0, "z": 12.0, "radius": 0.6, "turn": 190.0},
	{"kind": Kind.ICE_ROCK, "x": -6.5, "z": 2.0, "radius": 1.0, "turn": 30.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": 6.8, "z": 1.0, "radius": 1.2, "turn": 120.0},
	{"kind": Kind.ICE_ROCK, "x": 11.0, "z": -3.0, "radius": 0.9, "turn": 210.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": -10.5, "z": -1.5, "radius": 1.1, "turn": 300.0},
	{"kind": Kind.DEAD_TREE, "x": -4.0, "z": -12.5, "radius": 0.6, "turn": 60.0},
	{"kind": Kind.LOG, "x": -3.5, "z": 9.8, "radius": 0.75, "turn": 100.0},
	{"kind": Kind.STUMP, "x": 3.5, "z": 10.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.STUMP, "x": -12.5, "z": 11.5, "radius": 0.6, "turn": 220.0},
	# Geçidin kuzey ağzındaki yıkık nöbet kulesi kalıntıları.
	{"kind": Kind.PILLAR_BROKEN, "x": 3.8, "z": -12.8, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.PILLAR, "x": 6.4, "z": -12.6, "radius": 0.45, "turn": 0.0},
]

## Av haritaları, bölüm verisindeki "map" adıyla.
const LAYOUTS: Dictionary = {"forest": OBSTACLES, "marsh": MARSH_OBSTACLES, "frost": FROST_OBSTACLES}

## Düello yerleşimi: merkeze göre nokta simetrik ((x, z) -> (-x, -z)), iki
## takım da aynı siperleri görür. Takımlar z = +6 ve z = -6'da doğar.
const DUEL_OBSTACLES: Array[Dictionary] = [
	# Orta kaya: doğrudan nişanı keser.
	{"kind": Kind.ROCK, "x": 0.0, "z": 0.0, "radius": 1.1, "turn": 0.0},
	# Yan şeritlerdeki kayalar.
	{"kind": Kind.ROCK, "x": -5.5, "z": 1.2, "radius": 0.9, "turn": 60.0},
	{"kind": Kind.ROCK, "x": 5.5, "z": -1.2, "radius": 0.9, "turn": 240.0},
	# Üslerin önündeki siperler.
	{"kind": Kind.CRATE, "x": -3.2, "z": 3.4, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.CRATE, "x": 3.2, "z": -3.4, "radius": 0.45, "turn": 190.0},
	{"kind": Kind.BARREL, "x": 3.4, "z": 3.2, "radius": 0.4, "turn": 0.0},
	{"kind": Kind.BARREL, "x": -3.4, "z": -3.2, "radius": 0.4, "turn": 180.0},
	# Kanatlar.
	{"kind": Kind.LOG, "x": -8.5, "z": 4.5, "radius": 0.75, "turn": 30.0},
	{"kind": Kind.LOG, "x": 8.5, "z": -4.5, "radius": 0.75, "turn": 210.0},
	{"kind": Kind.STUMP, "x": 8.5, "z": 4.0, "radius": 0.6, "turn": 40.0},
	{"kind": Kind.STUMP, "x": -8.5, "z": -4.0, "radius": 0.6, "turn": 220.0},
	# Kenardaki sütunlar ve köşe ağaçları.
	{"kind": Kind.PILLAR, "x": -11.0, "z": 0.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 11.0, "z": 0.0, "radius": 0.45, "turn": 180.0},
	{"kind": Kind.PINE, "x": -11.5, "z": -11.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.PINE, "x": 11.5, "z": 11.5, "radius": 0.6, "turn": 210.0},
	{"kind": Kind.TREE, "x": 11.5, "z": -11.5, "radius": 0.6, "turn": 120.0},
	{"kind": Kind.TREE, "x": -11.5, "z": 11.5, "radius": 0.6, "turn": 300.0},
]

## Bu süreçte geçerli engeller (av ya da düello).
static var current: Array[Dictionary] = OBSTACLES
## Düello kapalıyken kullanılacak av haritası (oynanan bölümün haritası).
static var hunt_layout: Array[Dictionary] = OBSTACLES
## `current` her değiştiğinde artar; görsel sahne buna bakıp yeniden kurulur.
static var revision: int = 0


## Düello yerleşimine geçer (false: av haritası). Değiştiyse true döner.
static func use_duel(on: bool) -> bool:
	var wanted := DUEL_OBSTACLES if on else hunt_layout
	if current == wanted:
		return false
	current = wanted
	revision += 1
	return true


## Av haritasını seçer ("forest", "marsh", "frost"; bilinmeyen ad: orman). Düello
## açıksa yalnızca kaydedilir, düello bitince geçerli olur. Değiştiyse true.
static func use_hunt_layout(layout_name: String) -> bool:
	var wanted: Array[Dictionary] = LAYOUTS.get(layout_name, OBSTACLES)
	hunt_layout = wanted
	if is_duel() or current == wanted:
		return false
	current = wanted
	revision += 1
	return true


static func is_duel() -> bool:
	return current == DUEL_OBSTACLES


## Engelin çevresinden dolanmaya bu mesafeden başlanır (metre).
const STEER_LOOKAHEAD: float = 1.6


## `radius` yarıçaplı bir karakteri engellerin dışına ve arena sınırının içine
## iter. Aynı girdi her zaman aynı sonucu verir.
static func resolve(position: Vector3, radius: float, obstacles: Array[Dictionary] = []) -> Vector3:
	if obstacles.is_empty():
		obstacles = current
	var p := Vector3(position.x, 0.0, position.z)
	for obstacle in obstacles:
		var cx: float = obstacle["x"]
		var cz: float = obstacle["z"]
		var reach: float = (obstacle["radius"] as float) + radius
		var dx := p.x - cx
		var dz := p.z - cz
		var distance_squared := dx * dx + dz * dz
		if distance_squared >= reach * reach:
			continue
		var distance := sqrt(distance_squared)
		if distance < 0.0001:
			# Tam merkezde: belirli (deterministik) bir yöne it.
			p.x = cx + reach
			p.z = cz
		else:
			p.x = cx + dx / distance * reach
			p.z = cz + dz / distance * reach
	p.x = clampf(p.x, -Balance.ARENA_HALF_EXTENT, Balance.ARENA_HALF_EXTENT)
	p.z = clampf(p.z, -Balance.ARENA_HALF_EXTENT, Balance.ARENA_HALF_EXTENT)
	return p


## Verilen nokta bir engelin içinde mi (ya da `radius` kadar yakınında mı)?
static func is_blocked(position: Vector3, radius: float, obstacles: Array[Dictionary] = []) -> bool:
	if obstacles.is_empty():
		obstacles = current
	for obstacle in obstacles:
		var reach: float = (obstacle["radius"] as float) + radius
		var dx: float = position.x - (obstacle["x"] as float)
		var dz: float = position.z - (obstacle["z"] as float)
		if dx * dx + dz * dz < reach * reach - 0.0001:
			return true
	return false


## Yapay zekâ için basit dolanma: `direction` yönünde yürüyen karakterin önünde
## engel varsa, yönü engelin çevresinden dolanacak şekilde büker. Yol bulma
## değildir; tek tek duran yuvarlak engeller için yeterlidir.
static func steer(
	position: Vector3,
	direction: Vector3,
	radius: float,
	obstacles: Array[Dictionary] = []
) -> Vector3:
	if obstacles.is_empty():
		obstacles = current
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return Vector3.ZERO
	flat = flat.normalized()
	var best_weight := 0.0
	var best_tangent := Vector3.ZERO
	for obstacle in obstacles:
		var reach: float = (obstacle["radius"] as float) + radius + 0.1
		var to_center := Vector3((obstacle["x"] as float) - position.x, 0.0, (obstacle["z"] as float) - position.z)
		var along := to_center.dot(flat)
		var distance := to_center.length()
		if along <= 0.0 or distance > reach + STEER_LOOKAHEAD:
			continue
		# Yürüyüş çizgisinin engel merkezine yan uzaklığı.
		var side := flat.x * to_center.z - flat.z * to_center.x
		if absf(side) >= reach:
			continue
		# Merkez soldaysa sağdan, sağdaysa soldan dolan. Tam karşıdaysa hep aynı yandan.
		var tangent := Vector3(-to_center.z, 0.0, to_center.x) / maxf(distance, 0.0001)
		if side > 0.0:
			tangent = -tangent
		var weight := clampf(1.0 - (distance - reach) / STEER_LOOKAHEAD, 0.0, 1.0)
		if weight > best_weight:
			best_weight = weight
			best_tangent = tangent
	if best_weight <= 0.0:
		return flat
	var steered := flat.lerp(best_tangent, best_weight)
	if steered.length_squared() < 0.0001:
		return best_tangent
	return steered.normalized()
