class_name ShowdownBotInputSource
extends HuntBotInputSource
## Kuzgun Kapışı'ndaki yapay zekâ rakibin girdisi. Sunucuda üretilir ve gerçek
## oyuncunun girdisi gibi işlenir (hız, bekleme süreleri, nişan aynı kurallar).
##
## Gerçek bir oyuncu gibi davranmaya çalışır: kararlarını hemen değil kısa bir
## tepki süresiyle verir, nişanı biraz sapar, canı azalınca kaçar, alanın
## dışına çıkmaz, yakındaki tüyü toplar, sandık kırar ve canavar kampına
## saldırır. Kişiliği (saldırganlık, tepki, nişan) `seed` ile her rakipte farklı.

## Görüş: bu uzaklıktaki hedefleri fark eder (metre).
const AWARENESS: float = 11.0
## Yakındaki tüyü toplamaya bu uzaklıktan gider.
const FEATHER_REACH: float = 9.0
## Alanın kenarından bu kadar içeride durmaya çalışır.
const ZONE_MARGIN: float = 3.0

var _aggression: float = 0.5
var _reaction_ticks: int = 12
var _aim_error: float = 0.2
var _flee_below: float = 0.3

var _rng := RandomNumberGenerator.new()
var _next_think_tick: int = -1
var _target: Node3D = null
## "fight", "feather", "zone", "flee", "wander"
var _mode: String = "wander"
var _goal: Vector3 = Vector3.ZERO
var _wander_until_tick: int = -1
var _aim_jitter: Vector2 = Vector2.ZERO
## Bu karar aralığında gelen saldırıdan atılarak kaçacak mı (her seferinde değil).
var _dodges: bool = false
## Test botu: iyi oynayan gerçek oyuncu gibi (hızlı, isabetli, hep kaçınır).
var _skilled: bool = false


func _init(avatar: Player, tree: SceneTree, seed: int = 0, skilled: bool = false) -> void:
	super(avatar, tree)
	_rng.seed = seed
	_skilled = skilled
	if skilled:
		_aggression = 0.55
		_reaction_ticks = 8
		_aim_error = 0.06
		_flee_below = 0.35
		return
	_aggression = _rng.randf_range(0.2, 0.8)
	_reaction_ticks = _rng.randi_range(14, 26)
	_aim_error = _rng.randf_range(0.2, 0.45)
	_flee_below = _rng.randf_range(0.2, 0.4)
	if Session.showdown_first:
		# İlk maç: yeni oyuncu ortamı tanısın diye rakipler yavaş ve temkinli.
		_aggression *= 0.45
		_reaction_ticks += 10
		_aim_error *= 1.8
		_flee_below += 0.15


# Kapışmada kaldırma yoktur: yerdeki oyuncu elenmiştir.
func _downed_friend() -> Player:
	return null


func _nearest() -> Node3D:
	_think()
	if _target != null and is_instance_valid(_target) and bool(_target.call(&"is_targetable")) \
			and _mode == "fight":
		return _target
	return null


func get_movement() -> Vector2:
	if ShowdownDirector.is_waiting() or not DuelDirector.is_fighting():
		return Vector2.ZERO
	_think()
	var threat := _threat()
	if threat != null:
		var away := _avatar.position - _threat_center(threat)
		var flat_away := Vector2(away.x, away.z)
		return flat_away.normalized() if flat_away.length() > 0.01 else Vector2(1, 0)
	match _mode:
		"zone", "feather", "wander", "flee":
			var step := _walk_to(_goal, 0.0 if _mode == "flee" else 0.4)
			if step == Vector2.ZERO:
				# Hedefe vardı: tepki süresi dolana kadar donup kalmasın (kaçarken
				# dur-kalk), hemen yeni karar versin.
				_next_think_tick = NetworkTime.tick
				_think()
				_arrived = false
				if _mode != "fight":
					step = _walk_to(_goal, 0.0 if _mode == "flee" else 0.4)
			return step
		"fight":
			if _target == null or not is_instance_valid(_target):
				return Vector2.ZERO
			return super.get_movement()
	return Vector2.ZERO


func get_attack() -> bool:
	if not DuelDirector.is_fighting() or _mode != "fight":
		return false
	# İnsan gibi: her fırsatta değil, çoğu zaman basar.
	return super.get_attack() and (_skilled or _rng.randf() < 0.6)


func get_skill() -> bool:
	if not DuelDirector.is_fighting() or _mode != "fight":
		_skill_now = false
		return false
	return super.get_skill()


func get_dodge() -> bool:
	if not DuelDirector.is_fighting():
		return false
	# Gelen saldırıdan her zaman değil, çoğu zaman kaçar (kusursuz olmasın).
	if _dodges and super.get_dodge():
		return true
	# Yakındaki rakip saldırırken arada bir kaçınır.
	if _mode == "fight" and _target is Player and _rng.randf() < 0.004 * _aggression:
		return true
	return false


func get_aim() -> Vector2:
	var aim := super.get_aim()
	if aim == Vector2.ZERO:
		return aim
	return (aim + _aim_jitter).limit_length(1.0)


## Kararı tepki süresi kadar aralıkla yeniden verir.
func _think() -> void:
	var tick := NetworkTime.tick
	if tick < _next_think_tick and tick >= _next_think_tick - _reaction_ticks * 2:
		return
	_next_think_tick = tick + _reaction_ticks + _rng.randi_range(0, 6)
	_aim_jitter = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * _aim_error
	_dodges = _skilled or _rng.randf() < 0.35
	var show := ShowdownDirector.current
	var radius := show.zone_radius if show != null else 99.0
	var here := Vector2(_avatar.position.x, _avatar.position.z)
	# 1) Alanın dışındaysa ya da kenarındaysa içeri koş.
	if here.length() > radius - ZONE_MARGIN * 0.5:
		_mode = "zone"
		var inward := -here.normalized() if here.length() > 0.1 else Vector2(1, 0)
		var depth := minf(ZONE_MARGIN * 2.0, maxf(radius - 1.0, 0.0))
		var point := here.normalized() * maxf(radius - depth, 0.0) if here.length() > 0.1 else Vector2.ZERO
		_goal = Vector3(point.x + inward.x, 0.0, point.y + inward.y)
		return
	var rival := _closest_rival()
	var health_ratio := float(_avatar.health) / float(maxi(_avatar.max_health(), 1))
	# 2) Canı azsa ve rakip yakındaysa ondan uzaklaş (alanın içine doğru).
	if rival != null and health_ratio < _flee_below \
			and rival.position.distance_to(_avatar.position) < AWARENESS * 0.8:
		_mode = "flee"
		var away := (_avatar.position - rival.position).normalized() * 6.0
		var toward_center := -_avatar.position.normalized() * 2.0 if here.length() > 1.0 else Vector3.ZERO
		_goal = _avatar.position + away + toward_center
		return
	# 3) Yakındaki tüyü topla.
	var feather := _closest_feather(show)
	if feather != Vector3.INF and (rival == null or _rng.randf() > _aggression * 0.6):
		_mode = "feather"
		_goal = feather
		return
	# 4) Görüşteki hedefe saldır: saldırgan olan önce oyuncuya gider.
	var target := _pick_target(rival)
	if target != null:
		_mode = "fight"
		_target = target
		return
	# 5) Dolaş: alanın içinde rastgele bir yere yürü.
	if _mode != "wander" or tick >= _wander_until_tick or _avatar.position.distance_to(_goal) < 1.0:
		_mode = "wander"
		var r := _rng.randf_range(0.0, maxf(radius - ZONE_MARGIN * 2.0, 2.0)) * 0.8
		var a := _rng.randf_range(0.0, TAU)
		_goal = Vector3(cos(a) * r, 0.0, sin(a) * r)
		_wander_until_tick = tick + _rng.randi_range(90, 210)


func _closest_rival() -> Player:
	var best: Player = null
	var best_distance := AWARENESS
	for node in _tree.get_nodes_in_group(&"players"):
		var other := node as Player
		if other == null or other == _avatar or not other.is_targetable():
			continue
		var d := other.position.distance_to(_avatar.position)
		if d < best_distance:
			best_distance = d
			best = other
	return best


func _closest_feather(show: ShowdownDirector) -> Vector3:
	if show == null:
		return Vector3.INF
	var best := Vector3.INF
	var best_distance := FEATHER_REACH
	for f in show.feathers:
		var point := Vector3(f.x, 0.0, f.z)
		var d := point.distance_to(_avatar.position)
		if d < best_distance and not ShowdownRules.outside_zone(point, show.zone_radius - 1.0):
			best_distance = d
			best = point
	return best


## Saldırılacak hedef: rakip oyuncu, sandık ya da kamp canavarı. Saldırgan
## rakip oyuncuyu seçer; temkinli olan önce sandık ve canavardan güçlenir.
func _pick_target(rival: Player) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for target in _avatar.hostile_targets():
		var d := target.position.distance_to(_avatar.position)
		if d > AWARENESS:
			continue
		# Çalıda gizlenen rakibi görmez (3 m içine girene ya da o saldırana kadar).
		if target is Player and (target as Player).hidden_from(_avatar.position, NetworkTime.tick):
			continue
		var score := d
		# Duvarın arkasındaki hedef daha az çekicidir (önce açıktakine).
		if ArenaMap.shot_blocked(_avatar.position, target.position):
			score += 4.0
		if target is Player:
			score -= _aggression * 6.0
			# Rakipler gerçek oyuncuya topluca yüklenmesin: önce birbirleriyle
			# kapışırlar (Kaan 2026-12-10: 1. olmak imkânsızdı).
			if (target as Player).peer_id > 0:
				score += 5.0
		elif target is ShowdownCrate:
			score += _aggression * 3.0
		else:
			score += 1.5
		if score < best_score:
			best_score = score
			best = target
	if best == null and rival != null and not rival.hidden_from(_avatar.position, NetworkTime.tick):
		best = rival
	return best
