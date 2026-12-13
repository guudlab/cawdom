class_name HuntBotInputSource
extends InputSource
## Av doğrulama testi için bot: en yakın düşmana yürür ve saldırır; düşman
## saldırıya hazırlanırken yakınındaysa kaçınır. Menzilli silahla (yay, asa)
## mesafeyi korur ve düşmana dönüp ateş eder. Yalnızca testlerde kullanılır.

const ATTACK_DISTANCE: float = 1.7
const STOP_DISTANCE: float = 1.3
const DANGER_MARGIN: float = 0.9
const REVIVE_STOP_DISTANCE: float = 1.0
## Kaldırmadan çekilen bot bu kadar tick dövüşür, sonra yeniden dener.
const REVIVE_HOLD_TICKS: int = 45
## Menzilli silahla düşmandan uzak durulacak en kısa mesafe ve menzilin
## kullanılacak oranı.
const RANGED_MIN_DISTANCE: float = 3.2
const RANGED_PREFERRED_RATIO: float = 0.7
## Yerinde durup düşmana dönmek için çok küçük bir adım (yalnızca yön değişir).
const TURN_STEP: float = 0.05
## Hedefe varan bot, hedef bu kadar daha uzaklaşmadan yeniden yürümez. Yoksa
## kaçan hedefin peşinde tick tick yürü-dur yapar, hedef noktanın üstünde
## ileri geri sekip her tick ters yöne döner (ekranda takılma gibi görünür).
const ARRIVE_SLACK: float = 0.45
## Varış yarıçapı en az bu kadardır: tam noktaya yürürken son adım noktayı aşar.
const MIN_ARRIVE: float = 0.3

var _avatar: Player
var _tree: SceneTree
## Bu toplamada güç kullanılıyor mu (nişanın menzili ona göre seçilir).
var _skill_now: bool = false
## Kaldırmadan çekildiyse bu tick'e kadar arkadaşına dönmez (yoksa -1).
var _hold_until_tick: int = -1
## Kaldırma kararı tick başına bir kez verilir.
var _plan_tick: int = -1
var _plan: Dictionary = {}
## Son yürüyüşte hedefe varıldı mı (bkz. ARRIVE_SLACK).
var _arrived: bool = false
## Menzilli bot: -1 geri çekiliyor, 1 yaklaşıyor, 0 menzilde duruyor.
var _kite: int = 0


func _init(avatar: Player, tree: SceneTree) -> void:
	_avatar = avatar
	_tree = tree


## En yakın hedef: düşman ya da düelloda rakip oyuncu (bkz. Player.hostile_targets).
func _nearest() -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for enemy in _avatar.hostile_targets():
		var d := _avatar.position.distance_squared_to(enemy.position)
		if d < best_distance:
			best_distance = d
			best = enemy
	return best


## Kaçınılması gereken düşman: hazırlanan ve vuruş alanı bota yakın olan.
func _threat() -> AiEnemy:
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as AiEnemy
		if enemy == null or not enemy.is_targetable() or enemy.state != EnemyBrain.State.WINDUP:
			continue
		if enemy.stats().shape == EnemyStats.Shape.CIRCLE:
			if enemy.aim_point.distance_to(_avatar.position) <= enemy.stats().strike_range + 1.0:
				return enemy
		elif enemy.position.distance_to(_avatar.position) <= enemy.stats().strike_range + DANGER_MARGIN:
			return enemy
	return null


## Tehdidin merkezi: dairesel vuruşta nişan noktası, yakın vuruşta düşmanın kendisi.
func _threat_center(threat: AiEnemy) -> Vector3:
	if threat.stats().shape == EnemyStats.Shape.CIRCLE:
		return threat.aim_point
	return threat.position


func get_movement() -> Vector2:
	# Yerdeki takım arkadaşı her şeyden önce gelir. Yanındayken tehlikeden
	# körü körüne kaçmaz (kaçarsa kaldırma geri akar ve döngüye girer): vuruş
	# alanının dışında, kaldırma menzilinin içinde bir yere geçer ya da göze
	# alabiliyorsa yerinde kalır (bkz. BotReviveRules).
	var plan := _revive_plan()
	if not plan.is_empty():
		return _walk_to(plan["point"], 0.05)
	var threat := _threat()
	if threat != null:
		# Tehditten uzağa kaç.
		var away := _avatar.position - _threat_center(threat)
		var flat_away := Vector2(away.x, away.z)
		return flat_away.normalized() if flat_away.length() > 0.01 else Vector2(1, 0)
	var friend := _downed_friend()
	if friend != null and not _revive_on_hold():
		return _walk_to(friend.position, REVIVE_STOP_DISTANCE)
	var enemy := _nearest()
	if enemy == null:
		# Büyük haritada sıradaki dalganın yerine yürü (gerçek oyuncu gibi).
		var hunt := HuntDirector.current
		if hunt != null and hunt.needs_advance():
			return _walk_to(hunt.advance_point(), hunt.advance_radius() - 1.5)
		# Bölüm kuralı (Fener yak): sönük fenerin yanına git.
		var rules := ChapterRuleDirector.current
		var goal := rules.bot_goal(_avatar.position) if rules != null else Vector3.INF
		if goal != Vector3.INF:
			return _walk_to(goal, ChapterRules.light_radius(rules.hunt.chapter) * 0.5)
		return Vector2.ZERO
	var weapon := _avatar.weapon()
	if weapon.shape == WeaponStats.Shape.ARC:
		return _walk_to(enemy.position, STOP_DISTANCE)
	var to_enemy := enemy.position - _avatar.position
	var flat := Vector2(to_enemy.x, to_enemy.z)
	var distance := flat.length()
	var near := RANGED_MIN_DISTANCE + _radius(enemy)
	var far := maxf(weapon.attack_range * RANGED_PREFERRED_RATIO + _radius(enemy), near + 0.5)
	# Geri çekilen ya da yaklaşan bot bandın ortasına kadar sürdürür: sınırda
	# her tick "kaç / dur" değiştirirse kaçarken takılıyormuş gibi görünür.
	var middle := (near + far) * 0.5
	# Siper: düz atışı duvara takılıyorsa yaklaşır (yol duvarın çevresinden dolanır).
	if weapon.shape != WeaponStats.Shape.BLAST and ArenaMap.cover_active() \
			and ArenaMap.shot_blocked(_avatar.position, enemy.position):
		_kite = 1
		return _walk_to(enemy.position, 0.0)
	if distance < near or (_kite < 0 and distance < middle):
		_kite = -1
		return _walk_to(_avatar.position - to_enemy, 0.0)
	if distance > far or (_kite > 0 and distance > middle):
		_kite = 1
		return _walk_to(enemy.position, 0.0)
	_kite = 0
	# Menzilde: yerinde düşmana dön.
	return flat.normalized() * TURN_STEP if distance > 0.01 else Vector2.ZERO


## Hedefe yürür; önünde engel varsa çevresinden dolanır. Varınca hedef
## ARRIVE_SLACK kadar uzaklaşana dek durur.
func _walk_to(target: Vector3, stop_distance: float) -> Vector2:
	var to_target := target - _avatar.position
	var flat := Vector2(to_target.x, to_target.z)
	var arrive := maxf(stop_distance, MIN_ARRIVE)
	if flat.length() <= arrive + (ARRIVE_SLACK if _arrived else 0.0):
		_arrived = true
		return Vector2.ZERO
	_arrived = false
	var steered := ArenaMap.steer(
		_avatar.position, Vector3(flat.x, 0.0, flat.y), Balance.PLAYER_RADIUS)
	return Vector2(steered.x, steered.z)


## Arkadaşının yanındayken kaldırma kararı (bkz. BotReviveRules.plan). Boş
## sözlük: yerde arkadaş yok, uzakta ya da bot bir süreliğine çekildi; o zaman
## her zamanki davranış (tehlikeden kaç, dövüş) geçerlidir.
func _revive_plan() -> Dictionary:
	var tick := NetworkTime.tick
	if tick == _plan_tick:
		return _plan
	_plan_tick = tick
	_plan = {}
	var friend := _downed_friend()
	if friend == null:
		_hold_until_tick = -1
		return _plan
	if _revive_on_hold():
		return _plan
	var apart := Vector2(friend.position.x - _avatar.position.x,
		friend.position.z - _avatar.position.z).length()
	if apart > BotReviveRules.ZONE_DISTANCE:
		return _plan
	var plan := BotReviveRules.plan(friend.position, _avatar.position, _avatar.health,
		_avatar.max_health(), friend.revive_progress, _incoming_strikes())
	if int(plan["action"]) == BotReviveRules.Action.RETREAT:
		# Çekil ve bir süre dövüş; hemen geri dönüp aynı vuruşa yürüme.
		_hold_until_tick = tick + REVIVE_HOLD_TICKS
		return _plan
	_plan = plan
	return _plan


func _revive_on_hold() -> bool:
	var tick := NetworkTime.tick
	# Saat geri gittiyse (yeni oda) bekleme biter.
	return _hold_until_tick >= 0 and tick < _hold_until_tick \
		and _hold_until_tick - tick <= REVIVE_HOLD_TICKS


## Hazırlanan düşmanların vuruşları (bkz. BotReviveRules).
func _incoming_strikes() -> Array[Dictionary]:
	var strikes: Array[Dictionary] = []
	var hunt := HuntDirector.current
	var difficulty := HuntChapters.damage_difficulty(hunt.chapter) * (1.0 if hunt.tower else DifficultyRules.damage(hunt.tier)) \
			if hunt != null else 1.0
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as AiEnemy
		if enemy == null or not enemy.is_targetable() or enemy.state != EnemyBrain.State.WINDUP:
			continue
		var stats := enemy.stats()
		strikes.append({
			"origin": enemy.position,
			"facing": enemy.facing,
			"aim": enemy.aim_point,
			"stats": stats,
			"ticks_left": enemy.windup_ticks_left(),
			"damage": roundi(stats.damage * difficulty),
		})
	return strikes


## Bot şu an tehlikeden kaçıyor mu? Arkadaşını kaldırırken kaçmaz.
func _evading() -> bool:
	return _revive_plan().is_empty() and _threat() != null


func _downed_friend() -> Player:
	for node in _tree.get_nodes_in_group(&"players"):
		var other := node as Player
		if other != null and other != _avatar and other.peer_id != 0 and other.is_downed():
			return other
	return null


func get_attack() -> bool:
	if _evading():
		return false
	var enemy := _nearest()
	if enemy == null:
		return false
	var weapon := _avatar.weapon()
	# Siper: duvarın arkasındakine ya da çalıda gizlenene ateş etmez.
	if not _avatar.can_aim_at(enemy, weapon.shape != WeaponStats.Shape.BLAST):
		return false
	if weapon.shape == WeaponStats.Shape.ARC:
		return enemy.position.distance_to(_avatar.position) <= ATTACK_DISTANCE + _radius(enemy)
	var positions: Array[Vector3] = [enemy.position]
	var radii: Array[float] = [_radius(enemy)]
	return CombatRules.auto_aim(_avatar.position, _avatar.facing, weapon.attack_range,
		weapon.aim_half_angle_deg, positions, radii) >= 0


func get_dodge() -> bool:
	return _evading()


## Yakın güçte iki ya da daha fazla düşman menzildeyse, uzak güçlerde
## nişan konisinde bir düşman varsa kullan.
func get_skill() -> bool:
	_skill_now = _wants_skill()
	return _skill_now


func _wants_skill() -> bool:
	if _evading():
		return false
	var skill := _avatar.skill()
	if skill.shape != SkillStats.Shape.NOVA:
		var enemy := _nearest()
		if enemy == null:
			return false
		if not _avatar.can_aim_at(enemy, skill.shape == SkillStats.Shape.FAN or skill.shape == SkillStats.Shape.DASH):
			return false
		var positions: Array[Vector3] = [enemy.position]
		var radii: Array[float] = [_radius(enemy)]
		return CombatRules.auto_aim(_avatar.position, _avatar.facing, skill.attack_range,
			Balance.RANGED_AIM_HALF_ANGLE_DEG, positions, radii) >= 0
	var close := 0
	for enemy in _avatar.hostile_targets():
		if enemy.position.distance_to(_avatar.position) <= Balance.SKILL_RADIUS \
				and _avatar.can_aim_at(enemy):
			close += 1
	# Düelloda tek rakip de yeter.
	return close >= (1 if DuelDirector.is_on() else 2)


## Menzilli bot elle nişan alır: en yakın düşmanın tam üstüne (oyuncunun
## kaydırarak nişan alması gibi). Böylece ağ testleri elle nişan yolunu da
## dener. Kılıçlı bot otomatik hedeflemeyi kullanır.
func get_aim() -> Vector2:
	var weapon := _avatar.weapon()
	if weapon.shape == WeaponStats.Shape.ARC:
		return Vector2.ZERO
	var enemy := _nearest()
	if enemy == null:
		return Vector2.ZERO
	var to_enemy := enemy.position - _avatar.position
	var flat := Vector2(to_enemy.x, to_enemy.z)
	if flat.length() < 0.5:
		return Vector2.ZERO
	var max_range := _avatar.skill().attack_range if _skill_now else weapon.attack_range
	if max_range <= 0.0:
		return Vector2.ZERO
	return (flat / max_range).limit_length(1.0)


static func _radius(target: Node3D) -> float:
	return float(target.call(&"radius"))
