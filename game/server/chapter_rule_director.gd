class_name ChapterRuleDirector
extends Node
## Bölüm kuralını yürütür (bkz. ChapterRules): kural nesnelerini kurar,
## sunucuda kuralın etkisini uygular ve durumunu eşitler. HuntDirector av
## döngüsünün birkaç yerinde buraya sorar (sıradaki dalga açık mı, kaç canlı
## hedef var, av kaybedildi mi); kural yoksa her cevap av döngüsünü değiştirmez.
##
## Kule, Günün Avı, Eğitim Avı ve düelloda kural yoktur.
## Arayüz `objective()` ile hedef kartını, `plates()` ile baş üstü göstergeleri okur.

## Sahnedeki kural yöneticisi (av yöneticisi ve arayüz okur).
static var current: ChapterRuleDirector

@export var hunt: HuntDirector
@export var enemy_root: Node

## Sahnedeki yuvalar (yerleri, canları ve durumları kendi eşitlemeleriyle gelir).
var _nests: Array[RuleNest] = []

# --- Eşitlenen durum ---
## Yuva kır: bu avda kırılan yuva sayısı.
var broken: int = 0
## Savun: totemin canı ve en yüksek canı.
var totem_health: int = 0
var totem_max: int = 1
## Savun: toteme yürüyen düşmanlar (HuntDirector.all_enemies içindeki sıraları).
var totem_walkers: PackedInt32Array = PackedInt32Array()

# --- Yalnızca sunucu ---
## Doğrulama testleri için: sunucu açıldığından beri tamamlanan kural hedefleri
## (kırılan yuvalar).
var done_total: int = 0
## Yuvanın son doğurduğu tick.
var _next_spawn_tick: int = 0
## Yuvanın doğurduğu ve hâlâ sayılan canavarlar.
var _spawned: Array[AiEnemy] = []
var _spawn_serial: int = 0
## Savun: toteme yürüyen düşmanlar.
var _walkers: Dictionary = {}


func _ready() -> void:
	current = self
	for child in enemy_root.get_children():
		if child is RuleNest:
			_nests.append(child as RuleNest)
			(child as RuleNest).damaged.connect(_on_nest_damaged.bind(child))
	NetworkEvents.on_server_start.connect(_on_server_start)
	if DisplayServer.get_name() != "headless":
		var view := RuleView.new()
		view.name = "RuleView"
		view.rules = self
		get_parent().add_child.call_deferred(view)


func _exit_tree() -> void:
	if current == self:
		current = null


## Oynanan avın kural türü ("": kural yok). Sunucu ve istemci aynı eşitlenmiş
## bölümden hesaplar.
func rule_type() -> String:
	if hunt == null or hunt.tower or hunt.daily or HuntChapters.tutorial or DuelDirector.is_on():
		return ChapterRules.NONE
	return ChapterRules.type_of(hunt.chapter)


func is_on() -> bool:
	return rule_type() != ChapterRules.NONE


func _on_server_start() -> void:
	reset_hunt()


# --- HuntDirector'ın sorduğu yerler (yalnızca sunucu) ---


## Yeni av (ya da oda): kural nesneleri yerine konur, sayaçlar sıfırlanır.
func reset_hunt(players: int = 1) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	broken = 0
	_walkers.clear()
	totem_walkers = PackedInt32Array()
	if rule_type() == ChapterRules.DEFEND:
		totem_max = ChapterRules.scaled_health(ChapterRules.totem_health(hunt.chapter), players)
		totem_health = totem_max
		print("[rule] savun: totem yerinde (can %d)" % totem_health)
	else:
		totem_max = 1
		totem_health = 0
	_spawned.clear()
	_next_spawn_tick = 0
	var points := ChapterRules.nest_points(hunt.chapter) if rule_type() == ChapterRules.NESTS \
			else ([] as Array[Vector3])
	for i in _nests.size():
		if i < points.size():
			_nests[i].place(ArenaMap.resolve(points[i], 0.2), roundi(ChapterRules.nest_health(hunt.chapter)))
		else:
			_nests[i].remove()
	if not points.is_empty():
		print("[rule] yuva kır: %d yuva yerinde" % mini(points.size(), _nests.size()))


## Dalga başladı (`spawn_wave`): dalganın yuvası uyanır.
func on_wave_spawned(wave: int, players: int, tick: int) -> void:
	if rule_type() == ChapterRules.DEFEND:
		_pick_walkers(wave, players)
		return
	if rule_type() != ChapterRules.NESTS:
		return
	var index := ChapterRules.wave_nest(hunt.chapter, wave)
	if index < 0 or index >= _nests.size():
		return
	var nest := _nests[index]
	if nest.dormant:
		nest.wake(ChapterRules.scaled_health(ChapterRules.nest_health(hunt.chapter), players))
		print("[rule] yuva %d uyandı (can %d)" % [index + 1, nest.health])
	_next_spawn_tick = tick


## Dövüş sürerken her tick.
func server_tick(tick: int, players: int) -> void:
	if rule_type() == ChapterRules.NESTS:
		_tick_nests(tick, players)
	elif rule_type() == ChapterRules.DEFEND and not _walkers.is_empty():
		var kept := PackedInt32Array()
		var all := hunt.all_enemies()
		for i in all.size():
			if _walkers.has(all[i]) and all[i].is_targetable():
				kept.append(i)
		if kept != totem_walkers:
			totem_walkers = kept


## Av kural yüzünden kaybedildi mi (totem yıkıldı)? HuntDirector yenilgiye çevirir.
func lost() -> bool:
	return rule_type() == ChapterRules.DEFEND and totem_health <= 0


## Düşmanın yürüdüğü hedefler: toteme yürüyen düşman için totemin kenarı,
## diğerleri için oyuncular (`targets`).
func targets_for(enemy: AiEnemy, targets: Array[Vector3]) -> Array[Vector3]:
	if not _walkers.has(enemy) or totem_health <= 0:
		return targets
	var center := ChapterRules.totem_point(hunt.chapter)
	return [ChapterRules.totem_edge(center, ChapterRules.totem_radius(hunt.chapter), enemy.position)] as Array[Vector3]


## Düşman vurdu (HuntDirector._on_enemy_struck): toteme yürüyen düşmanın
## vuruşu toteme yetişiyorsa totem hasar alır.
func on_enemy_struck(enemy: AiEnemy) -> void:
	if rule_type() != ChapterRules.DEFEND or not _walkers.has(enemy) or totem_health <= 0:
		return
	var strike := enemy.stats()
	var center := ChapterRules.totem_point(hunt.chapter)
	if not ChapterRules.strike_reaches_totem(center, ChapterRules.totem_radius(hunt.chapter), enemy.position,
			strike.attack_range):
		return
	var amount := ChapterRules.totem_damage(hunt.chapter, strike.damage, DifficultyRules.damage(hunt.tier))
	totem_health = maxi(totem_health - amount, 0)
	done_total += 1
	if totem_health == 0:
		print("[rule] totem yıkıldı")


## Savun: dalganın sıradan (boss olmayan) düşmanlarının bir kısmı toteme yürür.
func _pick_walkers(wave: int, players: int) -> void:
	if wave == 0:
		# Av başı: totemin canı odadaki oyuncu sayısına göre.
		totem_max = ChapterRules.scaled_health(ChapterRules.totem_health(hunt.chapter), players)
		totem_health = totem_max
	_walkers.clear()
	var boss := HuntChapters.boss_kind(hunt.chapter)
	var fresh: Array[AiEnemy] = []
	for enemy in hunt.all_enemies():
		if enemy.is_targetable() and enemy.kind() != boss:
			fresh.append(enemy)
	for i in fresh.size():
		if ChapterRules.walks_to_totem(hunt.chapter, i, fresh.size()):
			_walkers[fresh[i]] = true
	print("[rule] dalga %d: %d / %d düşman toteme yürüyor" % [wave + 1, _walkers.size(), fresh.size()])


## Dalganın bitmesini bekleten canlı kural hedefleri (uyanık, kırılmamış yuva).
func extra_alive() -> int:
	if rule_type() != ChapterRules.NESTS:
		return 0
	var index := ChapterRules.wave_nest(hunt.chapter, hunt.wave)
	if index >= 0 and index < _nests.size() and _nests[index].is_alive():
		return 1
	return 0


# --- Yuva kır ---


func _tick_nests(tick: int, players: int) -> void:
	var index := ChapterRules.wave_nest(hunt.chapter, hunt.wave)
	if index < 0 or index >= _nests.size() or not _nests[index].is_alive():
		return
	if tick < _next_spawn_tick:
		return
	_next_spawn_tick = tick + ChapterRules.spawn_ticks(hunt.chapter)
	var alive: Array[AiEnemy] = []
	for enemy in _spawned:
		if enemy.is_targetable():
			alive.append(enemy)
	_spawned = alive
	var count := ChapterRules.spawn_now(hunt.chapter, players, alive.size())
	var kinds := ChapterRules.spawn_kinds(hunt.chapter)
	if count <= 0 or kinds.is_empty():
		return
	var nest := _nests[index]
	var health := HuntChapters.difficulty(hunt.chapter) * DifficultyRules.health(hunt.tier)
	var made := 0
	for i in count:
		var kind := kinds[_spawn_serial % kinds.size()]
		_spawn_serial += 1
		var enemy := _free_enemy(kind)
		if enemy == null:
			continue
		var point := ChapterRules.nest_spawn_point(nest.position, i, count, nest.radius() + enemy.radius() + 0.6)
		enemy.spawn_at(ArenaMap.resolve(point, enemy.radius()), health)
		_spawned.append(enemy)
		made += 1
	if made > 0:
		print("[rule] yuva %d doğurdu: %d canavar (canlı %d)" % [index + 1, made, _spawned.size()])


## Havuzdaki boştaki `kind` düşmanı (yoksa null).
func _free_enemy(kind: String) -> AiEnemy:
	for enemy in hunt.pool(kind):
		if not enemy.is_targetable():
			return enemy
	return null


func _on_nest_damaged(_amount: int, health_left: int, _nest: RuleNest) -> void:
	if health_left > 0 or not multiplayer.is_server():
		return
	broken += 1
	done_total += 1
	print("[rule] yuva kırıldı: %d / %d" % [broken, ChapterRules.nest_count(hunt.chapter)])


# --- Arayüz ---

const TOTEM_COLOR: Color = Color("ffd65a")
const TOTEM_PLATE_HEIGHT: float = 4.4


## Baş üstü kısa etiketler: her biri {"at", "text", "color"} (toteme yürüyen düşmanlar).
func tags() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if rule_type() != ChapterRules.DEFEND or totem_walkers.is_empty():
		return list
	var all := hunt.all_enemies()
	for index in totem_walkers:
		if index < all.size() and all[index].is_targetable():
			var enemy := all[index]
			list.append({"at": enemy.global_position + Vector3(0.0, enemy.radius() * 3.3 + 0.55, 0.0),
				"text": "Toteme yürüyor", "color": Color("ff9a8f")})
	return list


## Eşitlenen durumun kısa yazısı (ağ doğrulaması sunucu ile istemciyi karşılaştırır).
func state_text() -> String:
	match rule_type():
		ChapterRules.NESTS:
			return "broken:%d" % broken
		ChapterRules.DEFEND:
			return "totem:%d/%d" % [totem_health, totem_max]
	return "-"


## Baş üstü göstergeler: her biri {"at": dünya noktası, "hp", "max", "name",
## "key": hasar izi için nesne}.
func plates() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if rule_type() == ChapterRules.DEFEND and totem_max > 1:
		list.append({"at": ChapterRules.totem_point(hunt.chapter) + Vector3(0.0, TOTEM_PLATE_HEIGHT, 0.0),
			"hp": totem_health, "max": totem_max, "name": "Vaha Totemi", "key": self})
	if rule_type() == ChapterRules.NESTS:
		for nest in _nests:
			if nest.is_targetable():
				list.append({"at": nest.global_position + Vector3(0.0, 3.3, 0.0), "hp": nest.health,
					"max": nest.max_health(), "name": "Mantar Yuvası", "key": nest})
	return list


## Hedef kartı: başlık, alt yazı, rozetteki sayı, ilerleme (0..1) ve renk.
## Kural yoksa boş sözlük.
func objective() -> Dictionary:
	match rule_type():
		ChapterRules.NESTS:
			var total := ChapterRules.nest_count(hunt.chapter)
			var sub := "Kırılan yuva: %d / %d" % [broken, total]
			var next := ChapterRules.wave_nest(hunt.chapter, hunt.wave)
			var names: Array = ChapterRules.rule(hunt.chapter).get("names", [])
			if next >= 0 and next < names.size() and broken < total:
				sub += "  ·  " + str(names[next])
			return {"title": "YUVALARI KIR", "sub": sub, "number": "%d/%d" % [broken, total],
				"ratio": float(broken) / float(maxi(total, 1)), "color": RuleNest.GLOW}
		ChapterRules.DEFEND:
			var sub := "Dalga %d / %d  ·  Totem ayakta kalsın" % [mini(hunt.wave + 1, hunt.wave_count()), hunt.wave_count()]
			if totem_health <= 0:
				sub = "Totem yıkıldı"
			return {"title": "TOTEMİ KORU", "sub": sub, "number": str(totem_health),
				"ratio": float(totem_health) / float(maxi(totem_max, 1)), "color": TOTEM_COLOR}
	return {}
