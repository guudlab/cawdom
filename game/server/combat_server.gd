class_name CombatServer
extends Node
## Hasarın tek sahibi. Yalnızca sunucuda iş yapar; istemcide bu düğüm vardır
## ama hiçbir sonuç üretmez.

## Sunucu: bir oyuncu bir düşmandan `amount` can götürdü (av özeti için).
signal enemy_damaged(attacker_peer: int, amount: int)
## Sunucu: bir oyuncunun vuruşu (ya da yakması) bir düşmanı yere serdi (görev sayaçları için).
signal enemy_killed(attacker_peer: int, boss: bool, at: Vector3)
## Sunucu: aynı anda, yenilen düşmanın türüyle (Canavar Defteri, Hazine Kargası).
signal enemy_kind_killed(attacker_peer: int, kind: String, at: Vector3)
## Sunucu: bir oyuncu `amount` can kaybetti; bu vuruşla yere düştüyse `downed`.
signal player_damaged(peer_id: int, amount: int, downed: bool)

## Doğrulama testleri için: oyuncuların düşmanlara isabet sayısı ve düşmanların
## oyunculara isabet sayısı.
var hits_resolved: int = 0
var player_hits: int = 0
## Kaçınma sayesinde boşa giden düşman vuruşu sayısı.
var strikes_dodged: int = 0
## Düşmanların savurduğu vuruş sayısı (isabet etsin etmesin).
var enemy_strikes: int = 0
## Yeteneğin düşmanlara isabet sayısı.
var skill_hits: int = 0
## Silah kimliğine göre isabet sayısı ("sword", "bow", "staff").
var weapon_hits: Dictionary = {}
## Yanmanın verdiği hasar vuruşu ve üşütülen düşman sayısı.
var burn_hits: int = 0
## Yapay zekâ takım arkadaşlarının düşmana isabetleri (test ölçümü).
var companion_hits: int = 0
var chills_applied: int = 0
## Ekipman yan etkilerinin (perk) devreye girdiği sayı (doğrulama testleri için).
var perk_triggers: int = 0
## Yetenek dalı etkilerinin (can çalma, koruma) devreye girdiği sayı.
var skill_branch_triggers: int = 0
## Düello: oyuncudan oyuncuya isabet sayısı ve kaçınma ya da doğuş korumasıyla
## boşa gidenler.
var pvp_hits: int = 0
var pvp_blocked: int = 0
## Siper (Kapışma ve Düello): duvarda kesilen atış ve vuruş sayısı.
var cover_cuts: int = 0
## Savaş Lütuflarının devreye girdiği sayı (çifte vuruş, element, can çalma...).
var boon_triggers: int = 0
## Kahraman pasiflerinin (Sarsılmaz, Keskin Göz, Kor Zinciri) ve Çatlama
## kombosunun devreye girdiği sayı (doğrulama testleri için).
var passive_triggers: Dictionary = {}
var shatters: int = 0

## Çifte Vuruş zarı (yalnızca sunucu).
var _rng := RandomNumberGenerator.new()

## Kor Vuruş: kaçıncı isabetli saldırı yakar.
const PERK_EMBER_EVERY: int = 3
## Buzul Alevi evrimi: sıçramanın yarıçapı (m), sıçrayan ve buz isabetinin
## ana vuruşa oranı.
const FROSTFIRE_SPLASH_RADIUS: float = 2.6
const FROSTFIRE_SPLASH_SCALE: float = 0.5
const FROSTFIRE_CHILL_SCALE: float = 0.25
## Lütuf Aileleri: Kül Sıçraması ve Kızıl Kuyruk'un sıçrama yarıçapı; Yıldırım
## Zinciri'nin uzanabildiği mesafe ve hasar oranı; Kan Bedeli'nin can eşiği;
## Fırtına Gözü'nün çarpanı.
const BOON_SPLASH_RADIUS: float = 2.6
const BOON_CHAIN_RADIUS: float = 4.5
const BOON_CHAIN_SCALE: float = 0.6
const BOON_LOW_HP_BELOW: float = 0.5
const BOON_CRIT_FACTOR: float = 2.0
## Dev Avcısı: bosslara hasar çarpanı.
const PERK_GIANT_FACTOR: float = 1.2
## "Buz Dokunuşu": her kaçıncı isabetli saldırı buz elementiyle vurur.
const PERK_FROST_EVERY: int = 4
## "Avcı Sezgisi": elit düşmanlara hasar çarpanı.
const PERK_HUNTER_FACTOR: float = 1.25
## "Son Direniş": can bu oranın altındayken alınan hasar çarpanı.
const PERK_LAST_STAND_BELOW: float = 0.3
const PERK_LAST_STAND_FACTOR: float = 0.7
## Kaçış Kalkanı: kaçınma bittikten sonra korunma süresi (1 sn).
const PERK_DODGE_GUARD_TICKS: int = 30

# İsabetler rollback döngüsü içinde hesaplanır ama bir sonraki tick'in başında
# uygulanır. netfox, sunucuya ait durumu her tick'in sonunda kaydeder ve tick
# döngüsü bitince bu kayıttan geri yükler; bu yüzden can yalnızca tick içinde
# değiştirilmelidir (döngü dışında yapılan değişiklik kaybolur).
var _pending_hits: Array[Dictionary] = []

# Düşman vuruşları STRIKE_GRACE_TICKS kadar sonra sonuçlandırılır (bkz. Balance).
var _pending_strikes: Array[Dictionary] = []
## Havadaki Öfke Sıçrayışları: {attacker, resolve_tick}. İnişte vurulur.
var _pending_leaps: Array[Dictionary] = []
## Sunucu: inen Öfke Sıçrayışı sayısı (test ve ölçüm için).
var leaps_landed: int = 0


func _ready() -> void:
	NetworkTime.before_tick.connect(_before_tick)
	NetworkEvents.on_server_stop.connect(clear)


func clear() -> void:
	_pending_hits.clear()
	_pending_strikes.clear()
	_pending_leaps.clear()


## Oyuncunun saldırısı. Şekli, hasarı ve elementi kahramanın silahından gelir
## (bkz. WeaponStats): kılıç öndeki yaya, ok çizgideki ilk düşmana, büyü nişan
## noktasındaki alana vurur.
func resolve_attack(attacker: Player) -> void:
	if not multiplayer.is_server():
		return
	var weapon := WeaponStats.for_hero(attacker.hero)
	# Hedefler: düşmanlar ve düelloda rakip oyuncular (bkz. Player.hostile_targets).
	var enemies := attacker.hostile_targets()
	var positions: Array[Vector3] = []
	var radii: Array[float] = []
	for enemy in enemies:
		positions.append(enemy.position)
		radii.append(enemy.call(&"radius"))
	var hit: Array[Node3D] = []
	# Siper (Kapışma ve Düello): otomatik nişan duvar arkasını ve çalıdakini seçmez.
	var aim_at := attacker.aim_positions(enemies, positions, weapon.shape != WeaponStats.Shape.BLAST)
	match weapon.shape:
		WeaponStats.Shape.ARC:
			for i in enemies.size():
				if CombatRules.melee_hits(attacker.position, attacker.facing, positions[i],
						weapon.attack_range, weapon.half_angle_deg, radii[i]) \
						and not _cover_blocks(attacker, positions[i]):
					hit.append(enemies[i])
		WeaponStats.Shape.LINE:
			var direction := attacker.facing
			if CombatRules.is_manual_aim(attacker.attack_aim):
				direction = CombatRules.aim_direction(attacker.attack_aim)
			else:
				var aim := CombatRules.auto_aim(attacker.position, attacker.facing,
					weapon.attack_range, weapon.aim_half_angle_deg, aim_at, radii)
				if aim >= 0:
					direction = positions[aim] - attacker.position
			# Ok ilk siperde kesilir.
			var first := CombatRules.line_first_hit(attacker.position, direction,
				_cover_reach(attacker, direction, weapon.attack_range),
				weapon.width, positions, radii)
			if first >= 0:
				hit.append(enemies[first])
		WeaponStats.Shape.BLAST:
			var point := _target_point(attacker, attacker.attack_aim, weapon.attack_range,
				weapon.aim_half_angle_deg, weapon.fallback_distance, aim_at, radii)
			for i in enemies.size():
				if CombatRules.in_circle(point, weapon.width, positions[i], radii[i]):
					hit.append(enemies[i])
	# Kor Vuruş: her 3. isabetli saldırı ateş elementiyle vurur (düşmanı yakar).
	# Buz Dokunuşu: her 4. isabetli saldırı buzla vurur (ikisi aynı anda düşerse ateş).
	var element := weapon.element
	if not hit.is_empty() and (attacker.has_perk("kor_vurus") or attacker.has_perk("buz_dokunusu")):
		attacker.perk_hit_count += 1
		if attacker.has_perk("kor_vurus") and attacker.perk_hit_count % PERK_EMBER_EVERY == 0:
			element = Element.Kind.FIRE
			perk_triggers += 1
		elif attacker.has_perk("buz_dokunusu") and attacker.perk_hit_count % PERK_FROST_EVERY == 0:
			element = Element.Kind.FROST
			perk_triggers += 1
	# Savaş Lütufları (yalnızca av): Kor Alevi her 3., Ayaz Dokunuşu her 4.
	# isabetli saldırıda elementi değiştirir (ekipmanın etkisi önce gelir).
	# Buzul Alevi evrimi: her 3. isabet ateşle vurur, buzla da üşütür ve
	# çevredeki düşmanlara sıçrar.
	var frostfire := false
	if not hit.is_empty() and (attacker.boon("fire_every") > 0.0 or attacker.boon("frost_every") > 0.0
			or attacker.boon("frostfire_every") > 0.0):
		attacker.boon_hit_count += 1
		var fire_every := int(attacker.boon("fire_every"))
		var frost_every := int(attacker.boon("frost_every"))
		var frostfire_every := int(attacker.boon("frostfire_every"))
		if element == weapon.element:
			if frostfire_every > 0 and attacker.boon_hit_count % frostfire_every == 0:
				element = Element.Kind.FIRE
				frostfire = true
				boon_triggers += 1
			elif fire_every > 0 and attacker.boon_hit_count % fire_every == 0:
				element = Element.Kind.FIRE
				boon_triggers += 1
			elif frost_every > 0 and attacker.boon_hit_count % frost_every == 0:
				element = Element.Kind.FROST
				boon_triggers += 1
	# Çifte Vuruş: saldırı bu ihtimalle aynı hedeflere bir kez daha vurur.
	var strikes := 1
	if not hit.is_empty() and attacker.boon("double") > 0.0 and _rng.randf() < attacker.boon("double"):
		strikes = 2
		boon_triggers += 1
	var dealt := 0
	for target in hit:
		var amount := _perk_damage(attacker, target, attacker.scaled_damage(weapon.damage), element)
		for i in strikes:
			_queue_hit(target, amount, element, attacker.peer_id)
			dealt += amount
		weapon_hits[weapon.id] = int(weapon_hits.get(weapon.id, 0)) + 1
	if frostfire:
		dealt += _frostfire(attacker, hit, attacker.scaled_damage(weapon.damage))
	# Kül Sıçraması: ateş isabeti yakındaki vurulmamış düşmanlara sıçrar.
	if not hit.is_empty() and element == Element.Kind.FIRE and attacker.boon("fire_splash") > 0.0:
		dealt += _boon_splash(attacker, hit, attacker.scaled_damage(weapon.damage) * attacker.boon("fire_splash"),
			Element.Kind.FIRE)
	# Yıldırım Zinciri: saldırı bu ihtimalle en yakın vurulmamış düşmana da sıçrar.
	var chain := attacker.boon("chain")
	if not hit.is_empty() and chain > 0.0 and _rng.randf() < chain:
		dealt += _boon_chain(attacker, hit, attacker.scaled_damage(weapon.damage))
	_boon_leech(attacker, dealt)


## Buzul Alevi: vurulanlar buzla da üşür, yakındaki vurulmamış düşmanlara
## ateş sıçrar. Döner: eklenen hasar.
func _frostfire(attacker: Player, hit: Array, amount: int) -> int:
	var added := 0
	var chill := maxi(1, roundi(amount * FROSTFIRE_CHILL_SCALE))
	var splash := maxi(1, roundi(amount * FROSTFIRE_SPLASH_SCALE))
	for target: Node3D in hit:
		if target is Enemy:
			_queue_hit(target, chill, Element.Kind.FROST, attacker.peer_id)
			added += chill
	for enemy in _living_enemies():
		if hit.has(enemy):
			continue
		for target: Node3D in hit:
			if target is Enemy and _flat(enemy.position, target.position) <= FROSTFIRE_SPLASH_RADIUS:
				_queue_hit(enemy, splash, Element.Kind.FIRE, attacker.peer_id)
				added += splash
				break
	return added


## Kül Sıçraması / Kızıl Kuyruk: vurulanların yakınındaki vurulmamış
## düşmanlara `amount` hasar. Döner: eklenen hasar.
func _boon_splash(attacker: Player, hit: Array, amount: float, element: int) -> int:
	var added := 0
	var splash := maxi(1, roundi(amount))
	for enemy in _living_enemies():
		if hit.has(enemy):
			continue
		for target: Variant in hit:
			if target is Enemy and _flat(enemy.position, (target as Enemy).position) <= BOON_SPLASH_RADIUS:
				_queue_hit(enemy, splash, element, attacker.peer_id)
				added += splash
				break
	if added > 0:
		boon_triggers += 1
	return added


## Yıldırım Zinciri: vurulanlardan birine en yakın, vurulmamış düşmana sıçrar.
func _boon_chain(attacker: Player, hit: Array, amount: int) -> int:
	var best: Enemy = null
	var best_distance := BOON_CHAIN_RADIUS
	for enemy in _living_enemies():
		if hit.has(enemy):
			continue
		for target: Variant in hit:
			if target is Enemy:
				var distance := _flat(enemy.position, (target as Enemy).position)
				if distance <= best_distance:
					best = enemy
					best_distance = distance
	if best == null:
		return 0
	var damage := maxi(1, roundi(amount * BOON_CHAIN_SCALE))
	_queue_hit(best, damage, Element.Kind.PHYSICAL, attacker.peer_id)
	boon_triggers += 1
	return damage


## Kan Emici lütfu: verilen hasarın bir kısmı saldırana can olarak döner.
func _boon_leech(attacker: Player, dealt: int) -> void:
	var leech := attacker.boon("leech")
	if leech <= 0.0 or dealt <= 0:
		return
	var amount := int(round(dealt * leech))
	if amount > 0 and attacker.health < attacker.max_health():
		attacker.heal(amount)
		boon_triggers += 1


## Büyünün ve meteorun düştüğü nokta: elle nişanda oyuncunun seçtiği nokta,
## yoksa baktığı yöndeki hedef ya da önündeki sabit uzaklık.
func _target_point(attacker: Player, aim: Vector2, max_range: float, half_angle_deg: float,
		fallback_distance: float, positions: Array[Vector3], radii: Array[float]) -> Vector3:
	if CombatRules.is_manual_aim(aim):
		return CombatRules.aimed_point(attacker.position, aim, max_range)
	var target := CombatRules.auto_aim(attacker.position, attacker.facing,
		max_range, half_angle_deg, positions, radii)
	return CombatRules.blast_point(attacker.position, attacker.facing, target,
		positions, fallback_distance)


func _living_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable():
			result.append(enemy)
	return result


## Ekipmanın saldırıya eklediği hasar: element gücü (ateş ve buz isabetleri),
## Dev Avcısı (bosslara) ve Avcı Sezgisi (elitlere).
func _perk_damage(attacker: Player, enemy: Node3D, amount: int, element: int) -> int:
	var scale := 1.0
	if element != Element.Kind.PHYSICAL and attacker.gear_elemental > 0.0:
		scale *= 1.0 + attacker.gear_elemental
	if enemy is BossEnemy and attacker.has_perk("dev_avcisi"):
		perk_triggers += 1
		scale *= PERK_GIANT_FACTOR
	if enemy is AiEnemy and (enemy as AiEnemy).elite and attacker.has_perk("avci_sezgisi"):
		perk_triggers += 1
		scale *= PERK_HUNTER_FACTOR
	# Okçu pasifi Keskin Göz: uzaktaki hedefe fazla hasar.
	var keen := keen_eye_scale(attacker.hero, attacker.position, enemy.position)
	if keen != 1.0:
		_count_passive(HeroCatalog.PASSIVE_KEEN_EYE)
		scale *= keen
	# Barbar pasifi Kan Öfkesi: canı azken daha sert vurur.
	var rage := blood_rage_scale(attacker.hero, attacker.health, attacker.max_health())
	if rage != 1.0:
		_count_passive(HeroCatalog.PASSIVE_BLOOD_RAGE)
		scale *= rage
	# Gölge pasifi İlk Kan: canı tam hedefe daha sert vurur.
	var first := first_blood_scale(attacker.hero, int(enemy.get(&"health")), int(enemy.call(&"max_health")))
	if first != 1.0:
		_count_passive(HeroCatalog.PASSIVE_FIRST_BLOOD)
		scale *= first
	# Dev Avcısı lütfu: elitlere ve bosslara.
	var big := attacker.boon("big_damage")
	if big > 0.0 and (enemy is BossEnemy or (enemy is AiEnemy and (enemy as AiEnemy).elite)):
		boon_triggers += 1
		scale *= 1.0 + big
	scale *= _family_scale(attacker, enemy)
	return amount if scale == 1.0 else int(round(amount * scale))


## Lütuf Aileleri'nin isabet çarpanı: Kor İzi (yanan düşmana), Buz Kırıcı
## (yavaşlamış düşmana), Kan Bedeli (canı yarının altındayken), Fırtına Gözü
## (ihtimalle iki kat).
func _family_scale(attacker: Player, enemy: Node3D) -> float:
	var scale := 1.0
	if enemy is Enemy:
		var tick := NetworkTime.tick
		var burn_bonus := attacker.boon("burn_bonus")
		if burn_bonus > 0.0 and StatusRules.is_active((enemy as Enemy).burn_until, tick):
			boon_triggers += 1
			scale *= 1.0 + burn_bonus
		var chill_bonus := attacker.boon("chill_bonus")
		if chill_bonus > 0.0 and StatusRules.is_active((enemy as Enemy).chill_until, tick):
			boon_triggers += 1
			scale *= 1.0 + chill_bonus
	var low := attacker.boon("low_hp_damage")
	if low > 0.0 and float(attacker.health) < float(attacker.max_health()) * BOON_LOW_HP_BELOW:
		boon_triggers += 1
		scale *= 1.0 + low
	var crit := attacker.boon("crit")
	if crit > 0.0 and _rng.randf() < crit:
		boon_triggers += 1
		scale *= BOON_CRIT_FACTOR
	return scale


## Keskin Göz çarpanı: hedef pasifin mesafesinden uzaktaysa 1 + bonus, değilse 1.
static func keen_eye_scale(hero: int, from: Vector3, to: Vector3) -> float:
	if HeroCatalog.passive_id(hero) != HeroCatalog.PASSIVE_KEEN_EYE:
		return 1.0
	if _flat(from, to) <= HeroCatalog.passive_value(hero, "distance", 6.0):
		return 1.0
	return 1.0 + HeroCatalog.passive_value(hero, "bonus", 0.0)


## Kan Öfkesi çarpanı: canı eşiğin altındaysa 1 + bonus, değilse 1.
static func blood_rage_scale(hero: int, health: int, max_health: int) -> float:
	if HeroCatalog.passive_id(hero) != HeroCatalog.PASSIVE_BLOOD_RAGE:
		return 1.0
	if float(health) >= float(max_health) * HeroCatalog.passive_value(hero, "below", 0.0):
		return 1.0
	return 1.0 + HeroCatalog.passive_value(hero, "bonus", 0.0)


## İlk Kan çarpanı: hedefin canı tamsa 1 + bonus, değilse 1.
static func first_blood_scale(hero: int, target_health: int, target_max: int) -> float:
	if HeroCatalog.passive_id(hero) != HeroCatalog.PASSIVE_FIRST_BLOOD:
		return 1.0
	if target_max <= 0 or target_health < target_max:
		return 1.0
	return 1.0 + HeroCatalog.passive_value(hero, "bonus", 0.0)


## Sarsılmaz çarpanı: canı eşiğin altındaysa alınan hasar küçülür.
static func steadfast_scale(hero: int, health: int, max_health: int) -> float:
	if HeroCatalog.passive_id(hero) != HeroCatalog.PASSIVE_STEADFAST:
		return 1.0
	if float(health) >= float(max_health) * HeroCatalog.passive_value(hero, "below", 0.0):
		return 1.0
	return HeroCatalog.passive_value(hero, "taken", 1.0)


## Çatlama: üşümüş düşmana ateş isabeti bu çarpanla vurur (değilse 1).
static func shatter_scale(element: int, chilled: bool) -> float:
	return HeroCatalog.shatter_scale() if element == Element.Kind.FIRE and chilled else 1.0


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _count_passive(id: String) -> void:
	passive_triggers[id] = int(passive_triggers.get(id, 0)) + 1


## Oyuncudan oyuncuya hasar çarpanı. Kapışmada yapay zekâ rakibin gerçek
## oyuncuya vurduğu hasar ayrıca kısılır (Kaan 2026-12-10: iyi oynayan 1.
## olabilmeli; bkz. ShowdownRules.ai_damage_to_human).
func _pvp_scale(target: Player, by_peer: int) -> float:
	if not ShowdownDirector.is_on():
		return DuelRules.damage_scale()
	var scale := ShowdownRules.damage_scale()
	if CompanionRules.is_companion(by_peer) and target.peer_id > 0:
		scale *= ShowdownRules.ai_damage_to_human(Session.showdown_first)
	return scale


## İsabeti sıraya koyar: düşmana ya da (düelloda) rakip oyuncuya.
func _queue_hit(target: Node3D, base_damage: int, element: int, by_peer: int) -> void:
	if target is Enemy:
		_queue_enemy_hit(target as Enemy, base_damage, element, by_peer)
	elif target is Player:
		# Oyuncudan oyuncuya: kahraman hasarı düşmanlara göre ayarlıdır, düelloda
		# ölçeklenir. Element etkisi (yanma, üşüme) oyunculara işlemez.
		_pending_hits.append({
			"target": target,
			"amount": maxi(1, int(round(base_damage * _pvp_scale(target as Player, by_peer)))),
			"by": by_peer,
			"pvp": true,
		})


## Düşmana isabet: hasar elementin çarpanıyla hesaplanır; element etkisi
## (yanma, üşüme) isabet uygulanırken başlar.
func _queue_enemy_hit(enemy: Enemy, base_damage: int, element: int, by_peer: int) -> void:
	if CompanionRules.is_companion(by_peer):
		companion_hits += 1
	_pending_hits.append(_enemy_hit(enemy, base_damage, element, by_peer))


## Düşmana isabetin kaydı. Çatlama: üşümüş düşmana ateş daha sert vurur ve
## isabet uygulanınca üşüme biter.
func _enemy_hit(enemy: Enemy, base_damage: int, element: int, by_peer: int) -> Dictionary:
	var chilled := StatusRules.is_active(enemy.chill_until, NetworkTime.tick)
	var shatter := shatter_scale(element, chilled)
	var hit := {
		"target": enemy,
		"amount": CombatRules.damage(roundi(base_damage * shatter), 0, 0, enemy.element_multiplier(element)),
		"element": element,
		"by": by_peer,
	}
	if shatter != 1.0:
		hit["shatter"] = true
	return hit


## Oyuncunun özel gücü. Şekli kahramana göredir (bkz. SkillStats): dönen
## darbe çevresine, buz yelpazesi önüne açılan oklarla, meteor uzaktaki alana vurur.
func resolve_skill(attacker: Player) -> void:
	if not multiplayer.is_server():
		return
	var skill := SkillStats.for_hero(attacker.hero)
	# Hedefler: düşmanlar ve düelloda rakip oyuncular (bkz. Player.hostile_targets).
	var enemies := attacker.hostile_targets()
	var positions: Array[Vector3] = []
	var radii: Array[float] = []
	for enemy in enemies:
		positions.append(enemy.position)
		radii.append(enemy.call(&"radius"))
	# Hasar alan her düşman bir kez sayılır; yelpazede birden çok ok aynı
	# düşmana değebilir ve her ok ayrı hasar verir.
	var hits: Array[int] = []
	var aim_at := attacker.aim_positions(enemies, positions,
		skill.shape == SkillStats.Shape.FAN or skill.shape == SkillStats.Shape.DASH)
	match skill.shape:
		SkillStats.Shape.NOVA:
			for i in enemies.size():
				if CombatRules.in_circle(attacker.position, skill.radius * attacker.skill_area_scale(),
						positions[i], radii[i]) and not _cover_blocks(attacker, positions[i]):
					hits.append(i)
		SkillStats.Shape.FAN:
			var center := attacker.facing
			if CombatRules.is_manual_aim(attacker.skill_aim):
				center = CombatRules.aim_direction(attacker.skill_aim)
			else:
				var aim := CombatRules.auto_aim(attacker.position, attacker.facing,
					skill.attack_range, Balance.RANGED_AIM_HALF_ANGLE_DEG, aim_at, radii)
				if aim >= 0:
					center = positions[aim] - attacker.position
			for arrow in skill.projectiles:
				var direction := SkillStats.fan_direction(center, arrow, skill.projectiles,
					skill.spread_half_angle_deg)
				# Her ok kendi yolundaki ilk siperde kesilir.
				var first := CombatRules.line_first_hit(attacker.position, direction,
					_cover_reach(attacker, direction, skill.attack_range),
					skill.radius, positions, radii)
				if first >= 0:
					hits.append(first)
		SkillStats.Shape.METEOR:
			var point := _target_point(attacker, attacker.skill_aim, skill.attack_range,
				Balance.RANGED_AIM_HALF_ANGLE_DEG, skill.fallback_distance, aim_at, radii)
			for i in enemies.size():
				if CombatRules.in_circle(point, skill.radius * attacker.skill_area_scale(), positions[i], radii[i]):
					hits.append(i)
		SkillStats.Shape.LEAP:
			# Hasar inişte: Barbar havadayken düşmanlar yer değiştirebilir.
			# Hareketin son adımından sonraki tick'te, o anki konumda çözülür.
			_pending_leaps.append({
				"attacker": attacker,
				"resolve_tick": NetworkTime.tick + skill.motion_ticks + 1,
			})
			return
		SkillStats.Shape.DASH:
			# Atılışın yolu (başlangıçtan planlanan bitişe) üstündeki herkes.
			var move := attacker.skill_move
			if move.length_squared() > 0.0001:
				# Atılışın vuruş şeridi ilk siperde biter.
				var reach := _cover_reach(attacker, move, move.length())
				for i in enemies.size():
					if CombatRules.in_strip(attacker.position, move, reach,
							skill.radius * attacker.skill_area_scale(), positions[i], radii[i]):
						hits.append(i)
	_deal_skill(attacker, skill, enemies, hits)


## Siper: saldıranla hedef arasında atışı kesen bir engel var mı (yalnızca
## Kapışma ve Düello; yakın dövüş yayı ve dönen darbe için).
func _cover_blocks(attacker: Player, target: Vector3) -> bool:
	if ArenaMap.cover_active() and ArenaMap.shot_blocked(attacker.position, target):
		cover_cuts += 1
		return true
	return false


## Siper: düz atışın ilk duvara kadarki boyu (kesildiyse sayılır).
func _cover_reach(attacker: Player, direction: Vector3, length: float) -> float:
	var reach := ArenaMap.cover_distance(attacker.position, direction, length)
	if reach < length:
		cover_cuts += 1
	return reach


## Gücün hasarı: vurulan her hedefe (`hits`, `enemies` içindeki sıra) güç,
## yetenek dalları ve lütuflarla.
func _deal_skill(attacker: Player, skill: SkillStats, enemies: Array[Node3D], hits: Array[int]) -> void:
	# Yetenek dalları: güç (hasar), can çalma ve güçten sonra koruma.
	var base := int(round(skill.damage * (1.0 + attacker.skill_power + attacker.boon("skill_damage"))))
	# Lütuflar: Alev Dili güce ateş, Kış Nefesi buz katar (gücün kendi elementi
	# yoksa); Demir Girdap / Gölge İzi güç iki kez vurur.
	var element := skill.element
	if element == Element.Kind.PHYSICAL:
		if attacker.boon("skill_burn") > 0.0:
			element = Element.Kind.FIRE
		elif attacker.boon("skill_chill") > 0.0:
			element = Element.Kind.FROST
	var strikes := 2 if attacker.boon("skill_twice") > 0.0 else 1
	var dealt := 0
	var struck: Array = []
	for i in hits:
		var amount := _perk_damage(attacker, enemies[i], attacker.scaled_damage(base), element)
		for strike in strikes:
			_queue_hit(enemies[i], amount, element, attacker.peer_id)
			dealt += amount
		struck.append(enemies[i])
		skill_hits += 1
	if element != skill.element or strikes > 1:
		boon_triggers += 1
	# Kızıl Kuyruk: gücün vurduğu yerden alev sıçrar.
	if not struck.is_empty() and attacker.boon("skill_splash") > 0.0:
		dealt += _boon_splash(attacker, struck, attacker.scaled_damage(base) * attacker.boon("skill_splash"),
			Element.Kind.FIRE)
	# Yer Sarsıntısı: güç bir düşmana değdiyse can dolar.
	if not struck.is_empty() and attacker.boon("skill_heal") > 0.0:
		attacker.heal(int(round(attacker.max_health() * attacker.boon("skill_heal"))))
		boon_triggers += 1
	# Demir Girdap: güçten sonra bir süre hiç hasar alınmaz.
	if attacker.boon("skill_ward") > 0.0:
		attacker.boon_ward_until_tick = NetworkTime.tick + int(round(attacker.boon("skill_ward") * Balance.TICKRATE))
	if attacker.skill_leech > 0.0 and dealt > 0:
		attacker.heal(int(round(dealt * attacker.skill_leech)))
		skill_branch_triggers += 1
	_boon_leech(attacker, dealt)
	if attacker.skill_guard > 0.0:
		attacker.guard_until_tick = NetworkTime.tick + SkillRules.guard_ticks()


## Düşmanın vuruşu. Vuruş alanı o anki konum, yön ve nişan noktasıyla
## sabitlenir; kimin vurulduğuna birkaç tick sonra karar verilir (bkz.
## `_resolve_due_strikes`).
func queue_enemy_strike(enemy: AiEnemy, tick: int, players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	enemy_strikes += 1
	# Vuruş anındaki konumlar: telegraf bittikten sonra alana giren oyuncu vurulmaz.
	var positions: Dictionary = {}
	for player in players:
		positions[player] = player.position
	_pending_strikes.append({
		"source": enemy,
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
	if stats.shape == EnemyStats.Shape.SUMMON:
		return false
	if stats.shape == EnemyStats.Shape.LINE:
		return CombatRules.in_strip(strike["origin"], strike["facing"], stats.strike_range,
			stats.strike_half_width, target, Balance.PLAYER_RADIUS)
	if stats.shape == EnemyStats.Shape.CIRCLE:
		return CombatRules.in_circle(strike["aim"], stats.strike_range, target, Balance.PLAYER_RADIUS)
	return CombatRules.melee_hits(
		strike["origin"], strike["facing"], target,
		stats.strike_range, stats.strike_half_angle_deg, Balance.PLAYER_RADIUS)


func _before_tick(_delta: float, tick: int) -> void:
	_resolve_due_leaps(tick)
	_resolve_due_strikes(tick)
	_tick_statuses(tick)
	_apply_pending_hits(tick)


## Yanma hasarını verir, süresi dolan etkileri kaldırır.
func _tick_statuses(tick: int) -> void:
	if not multiplayer.is_server():
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null:
			continue
		if not enemy.is_targetable():
			if enemy.status_flags != 0:
				enemy.clear_status()
			continue
		if StatusRules.burn_ticks_now(enemy.burn_start, enemy.burn_until, tick):
			# Kor ailesinin gücü: yakan oyuncunun yanması daha sert.
			var burner := _player_of(enemy.burn_by)
			var power := burner.boon("burn_power") if burner != null else 0.0
			_pending_hits.append({
				"target": enemy,
				"amount": CombatRules.damage(roundi(Balance.BURN_DAMAGE * (1.0 + power)), 0, 0,
					enemy.element_multiplier(Element.Kind.FIRE)),
				"by": enemy.burn_by,
			})
			if power > 0.0:
				boon_triggers += 1
			burn_hits += 1
		enemy.status_flags = StatusRules.flags(enemy.burn_until, enemy.chill_until, tick)


## Öfke Sıçrayışı'nın inişi: Barbarın indiği yerin çevresine vurur.
func _resolve_due_leaps(tick: int) -> void:
	if _pending_leaps.is_empty() or not multiplayer.is_server():
		return
	var remaining: Array[Dictionary] = []
	for leap in _pending_leaps:
		if tick < int(leap["resolve_tick"]):
			remaining.append(leap)
			continue
		var attacker := leap["attacker"] as Player
		if not is_instance_valid(attacker):
			continue
		var skill := SkillStats.for_hero(attacker.hero)
		var enemies := attacker.hostile_targets()
		var hits: Array[int] = []
		for i in enemies.size():
			if CombatRules.in_circle(attacker.position, skill.radius * attacker.skill_area_scale(),
					enemies[i].position, enemies[i].call(&"radius")):
				hits.append(i)
		_deal_skill(attacker, skill, enemies, hits)
		leaps_landed += 1
	_pending_leaps = remaining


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
			# Kaçış Kalkanı: kaçınmanın ardından bir süre daha vurulmaz.
			var since_dodge := int(strike["tick"]) - player.dodge_tick
			var shielded := player.has_perk("kacis_kalkani") and since_dodge >= 0 \
					and since_dodge <= Balance.DODGE_TICKS + PERK_DODGE_GUARD_TICKS
			if player.is_untouchable(strike["tick"]) or shielded:
				if in_area or DodgeRules.is_dodging(player.dodge_tick, strike["tick"]):
					strikes_dodged += 1
				continue
			if in_area:
				_pending_hits.append({
					"target": player,
					"amount": CombatRules.damage(roundi((strike["stats"] as EnemyStats).damage * _difficulty()), 0, 0),
					"source": strike.get("source"),
				})
	_pending_strikes = remaining


## Düello vuruşu oyuncuya işler mi: dövüş sürerken, kaçınmıyorken ve doğuş
## koruması bitmişken.
func _pvp_lands(player: Player, tick: int) -> bool:
	if not DuelDirector.is_fighting():
		return false
	if tick <= player.spawn_guard_until_tick:
		return false
	return not player.is_untouchable(tick)


func _apply_pending_hits(tick: int) -> void:
	if _pending_hits.is_empty():
		return
	# Kor Zinciri patlamaları bir sonraki tick'te uygulanır (zincir tick tick yayılır).
	var chained: Array[Dictionary] = []
	for hit in _pending_hits:
		var target: Variant = hit["target"]
		if not is_instance_valid(target):
			continue
		if target is Enemy:
			var enemy := target as Enemy
			if enemy.is_targetable():
				var before := enemy.health
				var burning := StatusRules.is_active(enemy.burn_until, tick)
				var burner := enemy.burn_by
				if hit.get("shatter", false):
					enemy.chill_until = -100000
					shatters += 1
				enemy.take_damage(hit["amount"])
				hits_resolved += 1
				if burning and before > 0 and not enemy.is_targetable():
					_ember_chain(enemy, burner, chained)
				if hit.has("element") and enemy.is_targetable():
					var element: int = hit["element"]
					if element == Element.Kind.FROST:
						chills_applied += 1
					enemy.apply_element(element, tick, int(hit.get("by", 0)))
				enemy_damaged.emit(int(hit.get("by", 0)), before - enemy.health)
				if before > 0 and not enemy.is_targetable():
					_boon_kill_heal(int(hit.get("by", 0)))
					enemy_killed.emit(int(hit.get("by", 0)), enemy is BossEnemy, enemy.position)
					if enemy is AiEnemy:
						enemy_kind_killed.emit(int(hit.get("by", 0)), (enemy as AiEnemy).kind(), enemy.position)
		elif target is Player:
			var player := target as Player
			if hit.get("pvp", false) and not _pvp_lands(player, tick):
				pvp_blocked += 1
				continue
			if player.is_targetable():
				# Demir Girdap: güçten sonraki kısa sürede hasar alınmaz.
				if not hit.get("pvp", false) and tick <= player.boon_ward_until_tick:
					boon_triggers += 1
					continue
				var before := player.health
				var amount: int = hit["amount"]
				var source: Variant = hit.get("source")
				if source is Enemy and is_instance_valid(source) and not hit.get("pvp", false):
					amount = _boon_against_source(player, source as Enemy, amount, tick)
				if hit.get("pvp", false):
					pvp_hits += 1
				# Kanat Kalkanı: kaldırmadan sonra hasar yarıya iner.
				if tick <= player.shield_until_tick:
					amount = ceili(amount * 0.5)
					perk_triggers += 1
				# Yetenek dalı koruması: güçten sonra hasar azalır.
				if tick <= player.guard_until_tick and player.skill_guard > 0.0:
					amount = maxi(1, int(round(amount * (1.0 - player.skill_guard))))
					skill_branch_triggers += 1
				amount = defended_damage(player, amount)
				player.last_hit_by = int(hit.get("by", 0))
				player.take_damage(amount)
				player_hits += 1
				player_damaged.emit(player.peer_id, before - player.health, player.is_downed())
	_pending_hits.clear()
	_pending_hits.append_array(chained)


## Ayaz ailesi: Ayaz Zırhı vuran düşmanı üşütür; ailenin gücü üşümüş
## düşmanın vuruşunu küçültür. Döner: oyuncuya işleyecek hasar.
func _boon_against_source(player: Player, source: Enemy, amount: int, tick: int) -> int:
	if not source.is_targetable():
		return amount
	var weak := player.boon("chilled_weak")
	if weak > 0.0 and StatusRules.is_active(source.chill_until, tick):
		amount = maxi(1, int(round(amount * (1.0 - weak))))
		boon_triggers += 1
	if player.boon("thorn_chill") > 0.0:
		source.apply_element(Element.Kind.FROST, tick, player.peer_id)
		chills_applied += 1
		boon_triggers += 1
	return amount


## Yaşam Tohumu (ve Kan ailesinin gücü): düşman yenen oyuncuya can.
func _boon_kill_heal(peer_id: int) -> void:
	var killer := _player_of(peer_id)
	if killer == null:
		return
	var heal := int(round(killer.boon("kill_heal")))
	if heal > 0 and killer.health < killer.max_health():
		killer.heal(heal)
		boon_triggers += 1


## Büyücü pasifi Kor Zinciri: yakan oyuncu bu pasife sahipse yanarken ölen
## düşman çevresindeki düşmanlara hasar verir ve onları da yakar.
func _ember_chain(dead: Enemy, burner_peer: int, out: Array[Dictionary]) -> void:
	var burner := _player_of(burner_peer)
	if burner == null or burner.passive_id() != HeroCatalog.PASSIVE_EMBER_CHAIN:
		return
	var radius := HeroCatalog.passive_value(burner.hero, "radius", 2.0)
	var damage := int(HeroCatalog.passive_value(burner.hero, "damage", 0.0))
	var any := false
	for enemy in _living_enemies():
		if enemy == dead:
			continue
		if CombatRules.in_circle(dead.position, radius, enemy.position, enemy.radius()):
			out.append(_enemy_hit(enemy, damage, Element.Kind.FIRE, burner_peer))
			any = true
	if any:
		_count_passive(HeroCatalog.PASSIVE_EMBER_CHAIN)


func _player_of(peer_id: int) -> Player:
	if peer_id == 0:
		return null
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as Player
		if player != null and player.peer_id == peer_id:
			return player
	return null


## Bölümün ve kademenin zorluğu: düşman vuruşları bununla çarpılır (bkz.
## HuntChapters.damage_difficulty; can tam çarpanla, vuruş yarısı kadar artar;
## DifficultyRules.damage).
func _difficulty() -> float:
	if HuntDirector.current == null or DuelDirector.is_on():
		return 1.0
	var hunt := HuntDirector.current
	if hunt.tower:
		return HuntChapters.damage_difficulty(hunt.chapter)
	return HuntChapters.damage_difficulty(hunt.chapter) * DifficultyRules.damage(hunt.tier)


## Oyuncuya gelen hasarın ekipmanla azalmış hali: savunma ve Son Direniş
## (canı azken). En az 1 hasar kalır.
func defended_damage(player: Player, amount: int) -> int:
	var scale := 1.0 - clampf(player.gear_defense, 0.0, GearRules.MAX_DEFENSE)
	# Kalın Kabuk lütfu: ekipmanla birlikte en çok BoonRules.MAX_DEFENSE.
	# Kulenin Cam Top kuralı savunmayı eksiye düşürebilir: hasar artar.
	var boon_defense := player.boon("defense")
	if boon_defense != 0.0:
		scale = 1.0 - clampf(player.gear_defense + boon_defense, -1.0, BoonRules.MAX_DEFENSE)
		boon_triggers += 1
	if player.has_perk("son_direnis") \
			and float(player.health) < float(player.max_health()) * PERK_LAST_STAND_BELOW:
		perk_triggers += 1
		scale *= PERK_LAST_STAND_FACTOR
	# Şövalye pasifi Sarsılmaz: canı azken daha az hasar.
	var steadfast := steadfast_scale(player.hero, player.health, player.max_health())
	if steadfast != 1.0:
		_count_passive(HeroCatalog.PASSIVE_STEADFAST)
		scale *= steadfast
	# Geçici güçlendirme (Kalkan, Dev).
	scale *= PowerupRules.taken_scale(player.buffs, NetworkTime.tick)
	return amount if scale == 1.0 else maxi(1, int(round(amount * scale)))
