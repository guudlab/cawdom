class_name RuleNest
extends Enemy
## Yuva kır kuralının mantar yuvası (bkz. ChapterRules, ChapterRuleDirector):
## yürümez, saldırmaz; dalgası başlayınca uyanır ve kırılana kadar çevresine
## canavar doğurur. Oyuncuların saldırıları onu da vurur.
##
## Av başında bütün yuvalar uykuda (`dormant`) yerlerinde görünür ama hedef
## alınamaz. Yeri, canı ve durumu sunucudan eşitlenir.

const MODEL_GROUP: String = "res://assets/environment/grove/env_grove_mushroom_group.glb"
const MODEL_SMALL: String = "res://assets/environment/grove/env_grove_mushroom_a.glb"
const TINT: Color = Color(0.9, 0.55, 1.0)
const GLOW: Color = Color("c86bff")
const SPORE: Color = Color("e3a8ff")
const RING_RADIUS: float = 2.0
## Kırılınca görselin küçülüp kaybolma süresi (sn).
const BREAK_SECONDS: float = 0.45

## Eşitlenen: yuva yerinde ama henüz uyanmadı (görünür, hedef alınamaz).
var dormant: bool = false:
	set(value):
		dormant = value
		if value and has_meta(SYNC_PAUSED):
			remove_meta(SYNC_PAUSED)
## Eşitlenen: oyuncu sayısına göre en yüksek can (sunucu uyanışta yazar).
var scaled_max: int = 300

var _shown_health: int = -1
var _shake_left: float = 0.0
var _break_left: float = 0.0
var _time: float = 0.0
var _body: Node3D
var _ring: Node3D
var _light: OmniLight3D
var _spores: Array[Node3D] = []


func _ready() -> void:
	super()
	visible = false
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(RuleProps.model(MODEL_GROUP, 2.6, 30.0, TINT))
	var small := RuleProps.model(MODEL_SMALL, 1.5, 120.0, TINT)
	small.position += Vector3(0.9, 0.0, 0.5)
	_body.add_child(small)
	_ring = Node3D.new()
	add_child(_ring)
	_ring.add_child(GroundFx.node(GroundFx.disc(RING_RADIUS, Color(0.7, 0.3, 1.0, 0.2), 3), 0.06))
	_ring.add_child(GroundFx.node(GroundFx.ring(RING_RADIUS, RING_RADIUS + 0.18, Color(0.82, 0.45, 1.0, 0.95), 0.0, 360.0, 4), 0.07))
	_light = RuleProps.light(GLOW, 5.0)
	_light.position = Vector3(0.0, 1.4, 0.0)
	add_child(_light)
	for i in 5:
		var spore := RuleProps.orb(0.13, SPORE)
		_body.add_child(spore)
		_spores.append(spore)


func max_health() -> int:
	return maxi(scaled_max, 1)


func radius() -> float:
	return 1.1


## Yuva yanmaz ve üşümez.
func apply_element(_element: int, _tick: int, _by_peer: int) -> void:
	pass


## Uykudaki yuva eşitlemeden düşmez (av başında görünmesi gerekir).
func _update_sync_pause(delta: float, tick: int) -> void:
	if dormant:
		_inactive_ticks = 0
		return
	super(delta, tick)


## Yalnızca sunucu: yuvayı yerine koyar, uykuda.
func place(at: Vector3, health_max: int) -> void:
	position = at
	scaled_max = maxi(health_max, 1)
	health = scaled_max
	clear_status()
	active = false
	dormant = true


## Yalnızca sunucu: yuva uyanır (hedef alınabilir, canavar doğurur).
func wake(health_max: int) -> void:
	scaled_max = maxi(health_max, 1)
	health = scaled_max
	dormant = false
	active = true


## Yalnızca sunucu: yuvayı kaldırır (kural yok ya da av bitti).
func remove() -> void:
	active = false
	dormant = false
	health = 0


## Uyanmış ve kırılmamış.
func is_alive() -> bool:
	return active and health > 0


func _process(delta: float) -> void:
	_time += delta
	var alive := is_targetable()
	if health != _shown_health:
		if _shown_health > 0 and health < _shown_health and active:
			_shake_left = 0.18
			if health == 0:
				_break_left = BREAK_SECONDS
		_shown_health = health
	if _break_left > 0.0:
		_break_left -= delta
		visible = true
		_ring.visible = false
		_light.visible = false
		_body.scale = Vector3.ONE * maxf(_break_left / BREAK_SECONDS, 0.01) * 1.15
		return
	# Düelloda ve Kapışma'da yuva yoktur (sahne avla ortak).
	visible = (alive or dormant) and not DuelDirector.is_on()
	if not visible:
		return
	_ring.visible = alive
	_light.visible = alive
	_light.light_energy = 1.4 + 0.4 * sin(_time * 3.0)
	_body.scale = Vector3.ONE * (0.82 if dormant else 1.0)
	for i in _spores.size():
		var spore := _spores[i]
		spore.visible = alive
		var angle := _time * 0.9 + float(i) * 1.3
		spore.position = Vector3(cos(angle) * 1.3, 1.6 + 0.35 * float(i % 3) + 0.15 * sin(_time * 2.0 + i), sin(angle) * 1.3)
	if _shake_left > 0.0:
		_shake_left -= delta
		var t := _shake_left * 60.0
		_body.position = Vector3(sin(t) * 0.08, 0.0, cos(t * 1.3) * 0.06)
		_body.scale *= 1.0 + _shake_left * 0.4
	else:
		_body.position = Vector3.ZERO
