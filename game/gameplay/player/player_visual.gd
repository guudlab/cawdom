class_name PlayerVisual
extends Node3D
## Oyuncunun görünen tarafı: kahraman modeli ve animasyonu, ayağının altındaki
## renkli halka, saldırı ve yetenek efektleri.
##
## Yalnızca görseldir: oyuncunun durumunu okur, hiçbir şeyi değiştirmez. Ekransız
## süreçte (sunucu, test botu) hiçbir şey kurmaz.

## Kahraman modelleri 1,6 m boyunda ve +Z'ye bakar gelir; oyunda -Z'ye bakmalı.
## Haritada kalabalıkta okunsun diye %15 büyük çizilir (yalnızca görsel; çarpışma
## yarıçapı aynı).
const VISUAL_SCALE: float = HeroCatalog.MODEL_SCALE * 1.15
const MODEL_TRANSFORM: Transform3D = Transform3D(
	Basis(Vector3(-VISUAL_SCALE, 0, 0), Vector3(0, VISUAL_SCALE, 0),
		Vector3(0, 0, -VISUAL_SCALE)), Vector3.ZERO)
const SLASH_SECONDS: float = 0.18
const SKILL_SECONDS: float = 0.36
## Yerel oyuncu dönen darbe yapınca kamera bu kadar sarsılır.
const SPIN_SHAKE: float = 0.3
## Öfke Sıçrayışı'nda modelin havaya kalktığı en büyük yükseklik (m).
const LEAP_LIFT: float = 1.5
const LEAP_SHAKE: float = 0.45
## Gölge Atılışı'nın yerde bıraktığı izin süresi.
const DASH_TRAIL_SECONDS: float = 0.4
const SHADOW: Color = Color(0.36, 0.3, 0.85)
const RING_INNER: float = 0.6
const RING_OUTER: float = 0.76

@onready var player: Player = get_parent() as Player

var _model: Node3D
var _animator: HeroAnimator
var _shown_hero: int = -1
var _shown_costume: String = ""
var _shown_weapon: int = -2
var _ring: MeshInstance3D
var _ring_color: Color = Color.TRANSPARENT
var _revive_ring: MeshInstance3D
var _slash: MeshInstance3D
var _slash_left: float = 0.0
var _skill: MeshInstance3D
var _skill_left: float = 0.0
var _swirl: Node3D
var _weapon_fx: WeaponFx
## Güçlendirme halesi (etkin güçlendirmenin renginde) ve görünen boy.
var _aura: MeshInstance3D
var _aura_color: Color = Color.TRANSPARENT
var _body_scale: float = 1.0
## Güçlendirme seslerinin takibi (bitiş anlarının toplamı; -1: henüz okunmadı).
var _buff_sum: int = -1
var _buff_was_active: bool = false
## Halkanın yarıçap çarpanı: dönen darbe 1, sıçrayışın inişi kendi alanı.
var _skill_ring_scale: float = 1.0
var _was_skill_moving: bool = false
var _dash_trail: MeshInstance3D
var _dash_left: float = 0.0
## Çalı: hasar alan oyuncu kısa süre görünür (ekran zamanı, msn) ve son görülen can.
var _revealed_until_msec: int = 0
var _seen_health: int = -1
## Yerel oyuncunun çalıdayken yarı saydam çizilen modeli.
var _ghosted: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_ring = GroundFx.node(GroundFx.ring(RING_INNER, RING_OUTER, Color.WHITE), 0.03)
	add_child(_ring)
	_aura = GroundFx.node(GroundFx.ring(RING_OUTER + 0.06, RING_OUTER + 0.32, Color.WHITE, 0.0, 360.0, 2), 0.04)
	_aura.visible = false
	add_child(_aura)

	# Yere düşen oyuncunun çevresinde, kaldırmak için durulacak alanı gösterir.
	_revive_ring = GroundFx.node(GroundFx.ring(
		Balance.PLAYER_REVIVE_RANGE - 0.1, Balance.PLAYER_REVIVE_RANGE, Color(Ui.MINT, 0.85)), 0.05)
	_revive_ring.visible = false
	add_child(_revive_ring)

	# Yakın saldırı: öndeki yayı süpüren altın hilal; içinde parlak beyaz bir
	# çekirdek kılıcın izini keskinleştirir.
	_slash = GroundFx.node(GroundFx.ring(0.7, Balance.MELEE_RANGE, Color(Ui.GOLD_LIGHT, 0.8), -36.0, 36.0, 5), 0.75)
	_slash.add_child(GroundFx.node(GroundFx.ring(
		Balance.MELEE_RANGE - 0.42, Balance.MELEE_RANGE - 0.12, Color(1.0, 1.0, 0.95, 0.95), -26.0, 30.0, 6), 0.02))
	_slash.visible = false
	add_child(_slash)

	# Yetenek (dönen darbe): dışa doğru büyüyen halka.
	_skill = GroundFx.node(GroundFx.ring(
		Balance.SKILL_RADIUS - 0.22, Balance.SKILL_RADIUS, Color(Ui.GOLD, 0.95), 0.0, 360.0, 5), 0.08)
	_skill.add_child(GroundFx.node(GroundFx.disc(Balance.SKILL_RADIUS, Color(Ui.GOLD, 0.22), 4), -0.02))
	_skill.visible = false
	add_child(_skill)
	# Dönen darbenin girdabı: oyuncunun çevresinde hızla dönen üç beyaz-altın yay.
	_swirl = Node3D.new()
	for i in 3:
		var from := 120.0 * i
		_swirl.add_child(GroundFx.node(GroundFx.ring(
			Balance.SKILL_RADIUS * 0.45, Balance.SKILL_RADIUS * 0.72, Color(1.0, 0.97, 0.85, 0.9),
			from, from + 70.0, 6), 0.7))
	_swirl.visible = false
	_skill.add_child(_swirl)

	# Menzilli silahların efekti (ok izi, ateş patlaması); kılıç hilali kullanır.
	_weapon_fx = WeaponFx.new()
	_weapon_fx.player = player
	add_child(_weapon_fx)
	# Yerel oyuncunun nişan göstergesi (düğme basılı tutulup kaydırılırken).
	var aim_indicator := AimIndicator.new()
	aim_indicator.player = player
	add_child(aim_indicator)
	player.attack_shown.connect(_on_attack_shown)
	player.skill_shown.connect(_on_skill_shown)


func _process(delta: float) -> void:
	if player.peer_id == 0:
		return
	# Bakış yönü tick'lerle değişir; ekranda kısa sürede yumuşakça döner.
	rotation.y = VisualSmooth.turn(rotation.y, atan2(-player.facing.x, -player.facing.z), delta)
	if player.hero != _shown_hero:
		_show_hero(player.hero)
	if player.weapon_skin != _shown_weapon and _model != null:
		_shown_weapon = player.weapon_skin
		if WeaponLook.apply(_model, GearRules.template_id_at(player.weapon_skin)):
			# Yeni silaha kostüm rengi yeniden uygulanır.
			_shown_costume = "-"
			if _animator != null:
				_animator.weapon_changed()
			HeroOutline.apply(_model)
	if player.costume != _shown_costume and _model != null:
		_shown_costume = player.costume
		CostumeLook.apply(_model, CostumeRules.equipped_or_classic(player.costume, HeroCatalog.id_of(player.hero)))

	_update_buffs(delta)
	_update_skill_motion(delta)
	var downed := player.is_downed()
	# Kapışmada yere düşen elenmiştir: haritadan kalkar (tüyleri yere saçılır).
	visible = not (downed and ShowdownDirector.is_on())
	_update_bush()
	var color := Color(_ring_base(), 0.45 if downed else 0.95)
	if color != _ring_color:
		_ring_color = color
		(_ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = color
	# Düelloda kaldırma yoktur; alan gösterilmez.
	_revive_ring.visible = downed and not DuelDirector.is_on()
	if downed:
		# Dikkat çeksin diye hafifçe nabız gibi atar.
		var pulse := 1.0 + 0.04 * sin(float(Time.get_ticks_msec()) * 0.006)
		_revive_ring.scale = Vector3(pulse, 1.0, pulse)

	_slash.visible = _slash_left > 0.0
	if _slash.visible:
		_slash_left -= delta
		var t := 1.0 - clampf(_slash_left / SLASH_SECONDS, 0.0, 1.0)
		# Hızlı başlayıp yavaşlayan süpürme.
		var sweep := 1.0 - (1.0 - t) * (1.0 - t)
		_slash.rotation.y = deg_to_rad(lerpf(-55.0, 55.0, sweep))
		_set_alpha(_slash, 0.85 * (1.0 - t * t))
		_set_alpha(_slash.get_child(0) as MeshInstance3D, 0.95 * (1.0 - t))

	_skill.visible = _skill_left > 0.0
	if _skill.visible:
		_skill_left -= delta
		var t := 1.0 - clampf(_skill_left / SKILL_SECONDS, 0.0, 1.0)
		# Yetenek dalı (Genişlik) alanı büyütür; halka gerçek alanı gösterir.
		var grow := lerpf(0.35, 1.0, sqrt(t)) * player.skill_area_scale() * _skill_ring_scale
		_skill.scale = Vector3(grow, 1.0, grow)
		_set_alpha(_skill, 0.95 * (1.0 - t))
		_set_alpha(_skill.get_child(0) as MeshInstance3D, 0.22 * (1.0 - t))
		# Girdap halkadan bağımsız ölçeklenir ve iki tur döner.
		_swirl.visible = true
		var inverse := 1.0 / grow
		_swirl.scale = Vector3(inverse * lerpf(0.7, 1.15, t), 1.0, inverse * lerpf(0.7, 1.15, t))
		_swirl.rotation.y = -TAU * 2.0 * t
		for arc in _swirl.get_children():
			_set_alpha(arc as MeshInstance3D, 0.9 * (1.0 - t * t))


## Halkanın rengi: yuvanın rengi; düelloda rakip takım kırmızıdır.
func _ring_base() -> Color:
	if DuelDirector.is_on() and not player.is_local():
		var local := DuelDirector.local_player(get_tree())
		if local != null and DuelDirector.are_rivals(local, player):
			return Ui.RED
	return Ui.player_color(player.slot)


func _on_attack_shown() -> void:
	_face_now()
	if player.weapon().shape == WeaponStats.Shape.ARC:
		_slash_left = SLASH_SECONDS
	else:
		_weapon_fx.show_attack()


## Saldırı ve güç anında karakter hedefe hemen döner (efekt doğru yöne çıksın).
func _face_now() -> void:
	rotation.y = atan2(-player.facing.x, -player.facing.z)


func _on_skill_shown() -> void:
	_face_now()
	if player.skill().shape == SkillStats.Shape.DASH:
		_show_dash_trail()
		return
	if player.skill().shape == SkillStats.Shape.LEAP:
		if FxBursts.current != null:
			FxBursts.current.burst(FxBursts.Kind.DUST, player.global_position + Vector3(0.0, 0.1, 0.0), 1.0)
		return
	if player.skill().shape == SkillStats.Shape.NOVA:
		_skill_ring_scale = 1.0
		_skill_left = SKILL_SECONDS
		if FxBursts.current != null:
			FxBursts.current.burst(FxBursts.Kind.DUST, player.global_position + Vector3(0.0, 0.1, 0.0), 1.6)
		if player.is_local():
			CameraShake.add(SPIN_SHAKE)
	else:
		_weapon_fx.show_skill()


func _show_hero(hero: int) -> void:
	_shown_hero = hero
	if _animator != null:
		_animator.queue_free()
		_animator = null
	if _model != null:
		_model.queue_free()
		_model = null
	var scene := load(HeroCatalog.model_path(hero)) as PackedScene
	if scene == null:
		return
	_model = scene.instantiate() as Node3D
	_model.transform = MODEL_TRANSFORM
	add_child(_model)
	# Yeni modele silah ve kostüm yeniden uygulanır.
	_shown_weapon = -1
	if player.weapon_skin >= 0:
		_shown_weapon = player.weapon_skin
		WeaponLook.apply(_model, GearRules.template_id_at(player.weapon_skin))
	_shown_costume = ""
	if player.costume != "":
		_shown_costume = player.costume
		CostumeLook.apply(_model, CostumeRules.equipped_or_classic(player.costume, HeroCatalog.id_of(hero)))
	HeroOutline.apply(_model)
	_animator = HeroAnimator.new()
	_animator.player = player
	_animator.model = _model
	add_child(_animator)


## Güçlendirme: karakter Dev iken yumuşakça büyür; etkin güçlendirmenin
## renginde nabız gibi atan bir hale çıkar (birden çoksa en son alınan).
## Yerel oyuncu güçlendirme aldığında (bitiş anı ileri gittiğinde) ve son
## güçlendirmesi bittiğinde ses çalar.
func _play_buff_sounds(any_active: bool) -> void:
	var total := 0
	for kind in PowerupRules.count():
		total += player.buffs[kind]
	if player.is_local():
		if total > _buff_sum and _buff_sum >= 0:
			Sfx.play(&"powerup_pickup")
		elif _buff_was_active and not any_active:
			Sfx.play(&"powerup_end")
	_buff_sum = total
	_buff_was_active = any_active


func _update_buffs(delta: float) -> void:
	var tick := NetworkTime.tick
	var target := PowerupRules.body_scale(player.buffs, tick)
	_body_scale = move_toward(_body_scale, target, delta * 1.5)
	if _model != null:
		var lift := 0.0
		var skill := player.skill()
		if skill.shape == SkillStats.Shape.LEAP:
			lift = LEAP_LIFT * SkillMotion.leap_height(player.last_skill_tick,
				float(tick) + NetworkTime.tick_factor, skill.motion_ticks)
		_model.transform = Transform3D(MODEL_TRANSFORM.basis.scaled(Vector3.ONE * _body_scale),
			MODEL_TRANSFORM.origin + Vector3(0.0, lift, 0.0))

	var latest := -1
	var latest_end := -1
	for kind in PowerupRules.count():
		if PowerupRules.is_active(player.buffs, kind, tick) and player.buffs[kind] > latest_end:
			latest = kind
			latest_end = player.buffs[kind]
	_aura.visible = latest >= 0
	_play_buff_sounds(latest >= 0)
	if latest < 0:
		return
	var left := PowerupRules.remaining(player.buffs, latest, tick)
	# Son 2 saniyede yanıp söner (bitmek üzere).
	var alpha := 0.85 if left > 60 or int(float(Time.get_ticks_msec()) / 120.0) % 2 == 0 else 0.25
	var color := Color(PowerupRules.COLORS[latest], alpha)
	if color != _aura_color:
		_aura_color = color
		(_aura.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = color
	var pulse := _body_scale * (1.0 + 0.05 * sin(float(Time.get_ticks_msec()) * 0.008))
	_aura.scale = Vector3(pulse, 1.0, pulse)


## Sıçrayışın inişi (yer sarsılır, altın halka iniş alanını gösterir) ve
## atılışın yerde kalan gölge izi.
func _update_skill_motion(delta: float) -> void:
	var moving := player.is_skill_moving(NetworkTime.tick)
	if _was_skill_moving and not moving and player.skill().shape == SkillStats.Shape.LEAP:
		_skill_ring_scale = player.skill().radius / Balance.SKILL_RADIUS
		_skill_left = SKILL_SECONDS
		if FxBursts.current != null:
			FxBursts.current.burst(FxBursts.Kind.DEBRIS, player.global_position + Vector3(0.0, 0.1, 0.0), 1.6)
			FxBursts.current.burst(FxBursts.Kind.DUST, player.global_position + Vector3(0.0, 0.1, 0.0), 2.0)
		if player.is_local():
			CameraShake.add(LEAP_SHAKE)
	_was_skill_moving = moving
	if _dash_trail != null:
		_dash_trail.visible = _dash_left > 0.0
		if _dash_left > 0.0:
			_dash_left -= delta
			_set_alpha(_dash_trail, 0.7 * clampf(_dash_left / DASH_TRAIL_SECONDS, 0.0, 1.0))


func _show_dash_trail() -> void:
	var move := player.skill_move
	var length := move.length()
	if length < 0.01:
		return
	if _dash_trail == null:
		_dash_trail = GroundFx.node(GroundFx.strip(1.0, player.skill().radius, Color(SHADOW, 0.7), 4), 0.05)
		_dash_trail.top_level = true
		add_child(_dash_trail)
	var direction := move / length
	var origin := player.global_position
	var trail_basis := Basis.looking_at(direction, Vector3.UP)
	trail_basis.z *= length
	_dash_trail.global_transform = Transform3D(trail_basis, Vector3(origin.x, 0.05, origin.z))
	_dash_left = DASH_TRAIL_SECONDS
	if FxBursts.current != null:
		FxBursts.current.burst(FxBursts.Kind.SMOKE, origin + Vector3(0.0, 0.4, 0.0), 1.2)
	if player.is_local():
		CameraShake.add(0.15)


func _set_alpha(node: MeshInstance3D, alpha: float) -> void:
	var mat := node.mesh.surface_get_material(0) as StandardMaterial3D
	mat.albedo_color.a = alpha


## Kapışma çalılığı: rakip çalıdaysa yerel oyuncudan gizlenir (model, halka,
## can göstergesi ve kargası); yerel oyuncu kendini yarı saydam görür. Yalnızca
## görseldir; sunucu konumu göndermeye devam eder (bkz. ArenaMap.hidden_in_bush).
func _update_bush() -> void:
	var now := Time.get_ticks_msec()
	if _seen_health >= 0 and player.health < _seen_health:
		_revealed_until_msec = now + ArenaMap.BUSH_REVEAL_TICKS * 1000 / Balance.TICKRATE
	_seen_health = player.health
	var state := Player.BushView.SHOWN
	if ArenaMap.cover_active() and not ArenaMap.bushes().is_empty():
		if player.is_local():
			if ArenaMap.in_bush(player.position):
				state = Player.BushView.GHOST
		elif now >= _revealed_until_msec:
			var viewer := DuelDirector.local_player(get_tree())
			if viewer != null and DuelDirector.are_rivals(viewer, player) \
					and player.hidden_from(viewer.position, NetworkTime.tick):
				state = Player.BushView.HIDDEN
	player.bush_view = state
	if state == Player.BushView.HIDDEN:
		visible = false
	var ghost := state == Player.BushView.GHOST
	if ghost != _ghosted and _model != null:
		_ghosted = ghost
		for mesh in _model.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).transparency = 0.5 if ghost else 0.0
