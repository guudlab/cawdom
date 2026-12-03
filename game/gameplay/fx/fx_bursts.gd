class_name FxBursts
extends Node3D
## Tek seferlik parçacık patlamaları: vuruş kıvılcımı, buz kırığı, kor, ateş
## patlaması, toz ve ölüm dumanı. Her tür için birkaç hazır yayıcı tutulur ve
## sırayla yeniden kullanılır; av sırasında hiçbir şey oluşturulmaz.
##
## Yalnızca görseldir. Sahnede tek örnek olur (`current`); WeaponFx ve
## FxDirector buraya yazar. Ekransız süreçte kurulmaz.

enum Kind { HIT, HIT_BIG, FROST, EMBER, EXPLOSION, SMOKE, DUST, DEBRIS, FLASH }

## Aynı anda en fazla bu kadar aynı tür patlama ekranda olur; fazlası en
## eskisini yeniden başlatır.
const POOL: int = 5

static var current: FxBursts

var _pools: Dictionary[int, Array] = {}
var _next: Dictionary[int, int] = {}
var _built_reduced: bool = false


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	top_level = true
	_build()


## Patlamayı `at` noktasında başlatır. `size` yayıcıyı (yayılma alanı, hız ve
## parçacık boyu) ölçekler.
func burst(kind: Kind, at: Vector3, size: float = 1.0) -> void:
	if _built_reduced != LocalProfile.reduce_effects:
		_build()
	var pool := _pools[kind]
	var index: int = _next[kind]
	_next[kind] = (index + 1) % pool.size()
	var p := pool[index] as CPUParticles3D
	p.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	p.restart()


func _build() -> void:
	_built_reduced = LocalProfile.reduce_effects
	for pool: Array in _pools.values():
		for p: Node in pool:
			p.queue_free()
	_pools.clear()
	for kind: int in Kind.values():
		var pool: Array = []
		for i in POOL:
			var p := _make(kind)
			add_child(p)
			pool.append(p)
		_pools[kind] = pool
		_next[kind] = 0


func _make(kind: int) -> CPUParticles3D:
	var p: CPUParticles3D
	match kind:
		Kind.HIT:
			# Beyazdan altına dönen, saçılan küçük kıvılcımlar.
			p = FxKit.emitter(10, 0.28, [Color(1, 1, 1), Color(1.0, 0.86, 0.35), Color(1.0, 0.5, 0.15)], 0.22, true)
			_spray(p, 3.5, 7.0, 75.0, -12.0)
		Kind.HIT_BIG:
			p = FxKit.emitter(16, 0.36, [Color(1, 1, 1), Color(1.0, 0.9, 0.45), Color(1.0, 0.55, 0.2)], 0.3, true)
			_spray(p, 4.5, 9.0, 90.0, -12.0)
		Kind.FROST:
			# Buz kırıkları: soğuk mavi, yavaş düşer.
			p = FxKit.emitter(12, 0.5, [Color(1, 1, 1), Color(0.65, 0.92, 1.0), Color(0.35, 0.7, 1.0)], 0.24, true)
			_spray(p, 2.0, 4.5, 85.0, -6.0)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.3
		Kind.EMBER:
			# Yükselen korlar (yanma tutuşunca ve yanma hasarında).
			p = FxKit.emitter(8, 0.55, [Color(1.0, 0.95, 0.6), Color(1.0, 0.55, 0.12), Color(0.8, 0.15, 0.05)], 0.22, true)
			_spray(p, 0.8, 2.2, 40.0, 3.0)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.35
		Kind.EXPLOSION:
			# Ateş topu: büyük, parlayan, hızla açılıp yavaşlayan alevler.
			p = FxKit.emitter(18, 0.45, [Color(1.0, 0.95, 0.7), Color(1.0, 0.6, 0.15), Color(0.85, 0.2, 0.05)], 0.9, true)
			_spray(p, 2.5, 5.5, 180.0, 1.5)
			p.damping_min = 6.0
			p.damping_max = 9.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.4
			p.scale_amount_min = 0.6
		Kind.SMOKE:
			# Düşman ölünce çıkan mor-gri duman.
			p = FxKit.emitter(12, 0.6, [Color(0.95, 0.9, 1.0, 0.9), Color(0.62, 0.55, 0.75, 0.75), Color(0.4, 0.36, 0.5, 0.5)], 0.75, false)
			_spray(p, 1.0, 3.0, 180.0, 2.0)
			p.damping_min = 3.0
			p.damping_max = 4.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.4
			p.scale_amount_min = 0.6
		Kind.DUST:
			# Yere yayılan toz halkası (dönen darbe, meteor).
			p = FxKit.emitter(16, 0.5, [Color(0.98, 0.92, 0.78, 0.85), Color(0.85, 0.76, 0.58, 0.6)], 0.7, false)
			p.direction = Vector3(1.0, 0.0, 0.0)
			p.spread = 180.0
			p.flatness = 1.0
			p.gravity = Vector3(0.0, 0.8, 0.0)
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 7.0
			p.damping_min = 8.0
			p.damping_max = 10.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = 0.6
			p.emission_ring_inner_radius = 0.3
			p.emission_ring_height = 0.1
			p.scale_amount_min = 0.6
		Kind.DEBRIS:
			# Meteorun saçtığı taş parçaları.
			p = FxKit.emitter(10, 0.6, [Color(0.55, 0.42, 0.3), Color(0.4, 0.3, 0.22)], 0.3, false)
			_spray(p, 4.0, 8.0, 50.0, -18.0)
		Kind.FLASH:
			# Tek, büyük, çok kısa parlama (patlamanın ilk karesi).
			p = FxKit.emitter(1, 0.14, [Color(1.0, 0.98, 0.85), Color(1.0, 0.8, 0.4)], 2.4, true)
			p.amount = 1
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.0
	return p


## Yukarı doğru, `spread` derecelik koni içinde saçılma.
func _spray(p: CPUParticles3D, speed_min: float, speed_max: float, spread: float, gravity: float) -> void:
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.gravity = Vector3(0.0, gravity, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
