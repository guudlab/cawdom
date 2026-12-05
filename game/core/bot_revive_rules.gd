class_name BotReviveRules
extends RefCounted
## Botun (yoldaşın) yerdeki arkadaşını tehlike altında nasıl kaldıracağına
## karar verir. Saf fonksiyonlardır.
##
## Eskiden bot her düşman hazırlığında kaldırma menzilinin dışına kaçıyor,
## ilerleme geri akıyor ve düşmanlar arkadaşın başında durdukça bu sonsuza
## kadar sürüyordu. Artık sırasıyla:
##   1. Vuruş alanının dışında ama kaldırma menzilinin içinde bir yer varsa
##      oraya geçer (SIDESTEP); kaldırma kesilmez.
##   2. Yoksa ve kaldırma vuruştan önce bitecekse ya da canı vuruşu rahatça
##      kaldırıyorsa yerinde kalır (REVIVE).
##   3. Hiçbiri olmuyorsa çekilir (RETREAT); çağıran bir süre dövüşüp yeniden dener.
##
## Bir vuruş (strike) sözlüğü: origin, facing, aim (Vector3), stats (EnemyStats),
## ticks_left (vuruşa kalan tick) ve damage (bota vereceği hasar).

enum Action { REVIVE, SIDESTEP, RETREAT }

## Vuruş alanının kenarından bu kadar uzak durulur (metre).
const SAFE_MARGIN: float = 0.35
## Güvenli yer aranan halkalar: arkadaşa uzaklık (kaldırma menzilinin içinde).
const RING_RADII: Array[float] = [1.5, 0.9]
const RING_POINTS: int = 12
## Vuruşu göze alıp yerinde kalmak için vuruştan sonra kalması gereken can oranı.
const TANK_HEALTH_RATIO: float = 0.25
## Bot arkadaşına bundan yakınsa bu kurallar geçerlidir; daha uzaktayken
## her zamanki gibi tehlikeden kaçarak yaklaşır.
const ZONE_DISTANCE: float = 4.5


## Nokta bu vuruşun alanında mı (kenar payıyla)?
static func covers(strike: Dictionary, point: Vector3, margin: float = SAFE_MARGIN) -> bool:
	var stats: EnemyStats = strike["stats"]
	var reach := Balance.PLAYER_RADIUS + margin
	match stats.shape:
		EnemyStats.Shape.SUMMON:
			return false
		EnemyStats.Shape.LINE:
			return CombatRules.in_strip(strike["origin"], strike["facing"], stats.strike_range,
				stats.strike_half_width, point, reach)
		EnemyStats.Shape.CIRCLE:
			return CombatRules.in_circle(strike["aim"], stats.strike_range, point, reach)
	# Yay: kenar payı açıya da eklenir (yayın yanında durmak da riskli).
	return CombatRules.melee_hits(strike["origin"], strike["facing"], point,
		stats.strike_range, minf(stats.strike_half_angle_deg + 15.0, 180.0), reach)


static func is_safe(point: Vector3, strikes: Array[Dictionary]) -> bool:
	for strike in strikes:
		if covers(strike, point):
			return false
	return true


## Kaldırma menzilinde, hiçbir vuruşun değmediği ve yürünebilir en yakın yer.
## Yoksa Vector3.INF.
static func safe_spot(friend: Vector3, from: Vector3, strikes: Array[Dictionary]) -> Vector3:
	var best := Vector3.INF
	var best_distance := INF
	for ring_radius in RING_RADII:
		for i in RING_POINTS:
			var angle := TAU * float(i) / float(RING_POINTS)
			var point := Vector3(
				friend.x + cos(angle) * ring_radius, 0.0, friend.z + sin(angle) * ring_radius)
			# Engelin içine ya da haritanın dışına düşen yer sayılmaz.
			if ArenaMap.resolve(point, Balance.PLAYER_RADIUS).distance_to(point) > 0.01:
				continue
			if not is_safe(point, strikes):
				continue
			var d := _flat_distance(from, point)
			if d < best_distance:
				best_distance = d
				best = point
	return best


## Botun bu tick'teki kararı. Dönen sözlük: action (Action) ve point (gidilecek
## ya da durulacak yer; RETREAT'te anlamsızdır).
## `progress`: arkadaşın o anki kaldırma ilerlemesi (tick).
static func plan(
	friend: Vector3,
	from: Vector3,
	health: int,
	max_health: int,
	progress: int,
	strikes: Array[Dictionary]
) -> Dictionary:
	var in_range := ReviveRules.in_range(friend, from)
	if is_safe(from, strikes):
		# Arkadaşına biraz sokulur (menzilin kenarında kalmasın). Sokulacağı
		# yer vuruş alanındaysa ve zaten menzildeyse olduğu yerde kalır.
		var near := _approach_point(friend, from)
		if is_safe(near, strikes):
			return {"action": Action.REVIVE, "point": near}
		if in_range:
			return {"action": Action.REVIVE, "point": from}
	var spot := safe_spot(friend, from, strikes)
	if spot != Vector3.INF:
		return {"action": Action.SIDESTEP, "point": spot}

	# Menzilde güvenli yer yok: vuruş(lar) arkadaşın çevresini tümüyle kaplıyor.
	var stand := from if in_range else _approach_point(friend, from)
	var walk_ticks := ceili(_flat_distance(from, stand) / (Balance.PLAYER_SPEED / Balance.TICKRATE))
	var needed := Balance.PLAYER_REVIVE_TICKS - progress + walk_ticks
	var damage := 0
	var soonest := 1 << 30
	for strike in strikes:
		if covers(strike, stand, 0.0):
			damage += int(strike["damage"])
			soonest = mini(soonest, int(strike["ticks_left"]))
	if damage == 0:
		return {"action": Action.REVIVE, "point": stand}
	# Kaldırma vuruştan önce bitiyor: kalkan arkadaşla birlikte kaçılır.
	if needed <= soonest:
		return {"action": Action.REVIVE, "point": stand}
	# Canı yetiyorsa vuruşu yer ve kaldırmayı bırakmaz.
	if health - damage >= maxi(1, ceili(max_health * TANK_HEALTH_RATIO)):
		return {"action": Action.REVIVE, "point": stand}
	return {"action": Action.RETREAT, "point": from}


## Arkadaşa yürürken durulacak yer: aradaki doğru üzerinde, menzilin içinde.
static func _approach_point(friend: Vector3, from: Vector3) -> Vector3:
	var away := Vector3(from.x - friend.x, 0.0, from.z - friend.z)
	var distance := away.length()
	var stop := Balance.PLAYER_REVIVE_RANGE - 0.4
	if distance <= stop:
		return Vector3(from.x, 0.0, from.z)
	return Vector3(friend.x, 0.0, friend.z) + away / distance * stop


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
