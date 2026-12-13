class_name AiEnemy
extends Enemy
## Yapay zekâlı düşmanların ortak tabanı: en yakın oyuncuya yaklaşır, saldırıya
## hazırlanır (yerde kırmızı uyarı alanı belirir), vurur ve toparlanır. Karar
## mantığı EnemyBrain'dedir ve yalnızca sunucuda çalışır. Arketipler (kovalayan,
## tüküren, boss) yalnızca saldırılarının sayılarını ve görselini değiştirir.
##
## Görsel taraf (animasyon, uyarı alanı, ölüm) yalnızca eşitlenen durumu okur.
## PLACEHOLDER: Yol bulma yok; engellerin çevresinden basit dolanma var.

## Sunucuda, vuruş anında yayılır. Hasarı CombatServer hesaplar.
signal struck(enemy: AiEnemy, tick: int)

# --- Eşitlenen durum (health ve active tabandadır) ---
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var state: int = EnemyBrain.State.IDLE
## Hazırlık başında kilitlenen nişan noktası (menzilli saldırıların uyarı alanı).
var aim_point: Vector3 = Vector3.ZERO
## Sıradaki saldırının `attacks()` içindeki sırası (birden çok saldırısı olanlar için).
var attack_index: int = 0

## Oyuncu sayısına göre ölçeklenmiş en yüksek can. Sunucu doğuşta belirler;
## can barı gösterebilsin diye boss'ta istemcilere eşitlenir (0: ölçeklenmemiş).
var scaled_max_health: int = 0
## Elit düşman mı (Faz 5)? Sunucu doğuşta belirler, istemcilere eşitlenir.
var elite: bool = false
## Elitin özelliği (Zor/Kâbus; bkz. DifficultyRules.affix, 0: yok). Sunucu
## doğuşta belirler, istemcilere eşitlenir (parıltının rengi).
var affix: int = 0

# Yalnızca sunucu.
var _state_ticks: int = 0
## Eğitim Avı: saldırı hazırlığı bu tick'te durur (oyuncu atılana kadar; -1 yok).
## Tek kişilik eğitim cihazda çalıştığı için görsel de buna bakar.
var windup_hold: int = -1

# Yalnızca görsel.
const DEATH_SECONDS: float = 0.85
const IMPACT_SECONDS: float = 0.28
var _shown_health: int = -1
var _flash_left: float = 0.0
var _death_left: float = 0.0
var _windup_time: float = 0.0
var _shown_state: int = EnemyBrain.State.IDLE
var _impact_left: float = 0.0
var _impact: MeshInstance3D
var _projectile: MeshInstance3D
var _projectile_from: Vector3 = Vector3.ZERO

var _attacks: Array[EnemyStats] = []
var _elite_attacks: Array[EnemyStats] = []
var _shown_elite: bool = false
var _shown_affix: int = 0
var _elite_glow: OmniLight3D
var _base_body_scale: Vector3 = Vector3.ONE
var _telegraphs: Array[MeshInstance3D] = []
var _hover_time: float = 0.0

@onready var visual: Node3D = $Visual
@onready var body: Node3D = $Visual/Body
@onready var _body_scale: Vector3 = body.scale


func _ready() -> void:
	super()
	visible = false
	if DisplayServer.get_name() == "headless":
		# Ekransız süreçte (sunucu, test botu) görsel kurulmaz.
		set_process(false)
		return
	# Her saldırının uyarı alanı, o saldırının sayılarından üretilir.
	for attack in attacks():
		var node := TelegraphMesh.build(attack)
		visual.add_child(node)
		_telegraphs.append(node)
	_apply_texture()
	add_child(EnemyAnimator.new(self, body))
	_impact = GroundFx.node(GroundFx.disc(1.0, Color(1.0, 0.85, 0.7, 0.8), 4), 0.07)
	_impact.top_level = true
	_impact.visible = false
	add_child(_impact)
	if _lobs_projectile():
		var ball := SphereMesh.new()
		ball.radius = 0.22
		ball.height = 0.44
		ball.radial_segments = 12
		ball.rings = 6
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = _projectile_color()
		ball.material = glow
		_projectile = MeshInstance3D.new()
		_projectile.mesh = ball
		_projectile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_projectile.top_level = true
		_projectile.visible = false
		add_child(_projectile)


## Arayüzde gösterilen ad.
func display_name() -> String:
	return "Düşman"


## Havuz türü (bkz. HuntChapters ve chapters.json): "chaser", "bat", "boss"...
func kind() -> String:
	return "chaser"


## Mantıksal animasyon adı -> modeldeki klip adı (bkz. EnemyAnimator). Kendi
## modeli için üretilen modellerde klipler zaten bu adlardadır.
func clip_names() -> Dictionary:
	return {}


## Modelin dokusu (hazır modellerde dokular FBX'e gömülü değildir; boş: yok).
func texture_path() -> String:
	return ""


## Gövdenin ek ölçeği (yalnızca görsel; ör. balçığın patlamadan önce şişmesi).
## `progress` hazırlığın geçen kısmıdır (0-1; hazırlanmıyorsa 0).
func _pose_scale(_progress: float) -> Vector3:
	return Vector3.ONE


## Gövdenin yerden yüksekliği (yalnızca görsel; uçanlar için).
func _hover_height() -> float:
	return 0.0


## Hazır modelin dokusunu gövdedeki tüm yüzeylere uygular.
func _apply_texture() -> void:
	var path := texture_path()
	if path == "":
		return
	var texture := load(path) as Texture2D
	if texture == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.albedo_color = _texture_tint()
	mat.roughness = 0.85
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		node.material_override = mat


## Elit görünüm: gövde büyür, altın ışık yanar.
func _show_elite() -> void:
	if _shown_elite == elite and _shown_affix == affix and _elite_glow != null:
		return
	if _elite_glow == null:
		_base_body_scale = _body_scale
		_elite_glow = OmniLight3D.new()
		_elite_glow.light_color = Color("ffc94a")
		_elite_glow.light_energy = 1.6
		_elite_glow.omni_range = 3.0
		_elite_glow.position = Vector3(0.0, 1.2, 0.0)
		add_child(_elite_glow)
	_shown_elite = elite
	_shown_affix = affix
	# Özellikli elit kendi renginde parlar (Kalkanlı mavi, Hızlı yeşil, Zehirli mor).
	_elite_glow.light_color = DifficultyRules.affix_color(affix, Color("ffc94a"))
	_elite_glow.visible = elite
	_body_scale = _base_body_scale * (Balance.ELITE_RADIUS if elite else 1.0)


## Saldırı hazırlığının ne kadarı geçti (0-1)? Bu cihazda gözlenen süreden
## hesaplanır; yalnızca gösterim içindir.
func windup_progress() -> float:
	if state != EnemyBrain.State.WINDUP:
		return 0.0
	var seconds := float(stats().windup_ticks) / float(Balance.TICKRATE)
	return clampf(_windup_time / seconds, 0.0, 1.0)


## Vuruşa kaç tick kaldı (hazırlanmıyorsa 0)? Sunucuda kesindir; istemcide
## gözlenen süreden tahmin edilir. Botlar kaçınma kararında kullanır.
func windup_ticks_left() -> int:
	if state != EnemyBrain.State.WINDUP:
		return 0
	var total := stats().windup_ticks
	if multiplayer.is_server():
		return maxi(total - _state_ticks, 0)
	return maxi(total - int(_windup_time * Balance.TICKRATE), 0)


## Saldırısını gözle görülür bir mermiyle mi atıyor? (Yalnızca görsel.)
func _lobs_projectile() -> bool:
	return false


## Dokunun üstüne çarpılan renk (ör. karda kaybolmasın diye koyulaştırmak).
func _texture_tint() -> Color:
	return Color.WHITE


## Atılan merminin rengi (yalnızca görsel).
func _projectile_color() -> Color:
	return Color(0.82, 0.96, 0.4)


## Arketipin saldırıları. Alt sınıflar `_make_attacks` ile belirler.
func attacks() -> Array[EnemyStats]:
	if _attacks.is_empty():
		_attacks = _make_attacks()
	return _attacks


## Sıradaki saldırının sayıları (can, yarıçap ve hız tüm saldırılarda aynıdır).
func stats() -> EnemyStats:
	var all := attacks()
	if elite:
		if _elite_attacks.is_empty():
			for attack in all:
				_elite_attacks.append(EnemyStats.elite(attack))
		all = _elite_attacks
	return all[posmod(attack_index, all.size())]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.chaser()]


func element_multiplier(element: int) -> float:
	return stats().element_multiplier(element)


func chill_factor() -> float:
	return stats().chill_factor


func damage_taken_scale() -> float:
	return DifficultyRules.damage_taken(affix)


func max_health() -> int:
	return scaled_max_health if scaled_max_health > 0 else stats().max_health


func radius() -> float:
	return stats().radius


## Sunucu: düşmanı havuzdan çıkarıp verilen noktada canlandırır. `health_scale`
## oyuncu sayısına göre can çarpanıdır.
func spawn_at(point: Vector3, health_scale: float = 1.0, is_elite: bool = false, elite_affix: int = 0) -> void:
	elite = is_elite
	affix = elite_affix if is_elite else 0
	if elite:
		health_scale *= Balance.ELITE_HEALTH
	position = ArenaMap.resolve(point, radius())
	facing = Vector3(0.0, 0.0, 1.0)
	attack_index = 0
	scaled_max_health = maxi(1, roundi(float(stats().max_health) * health_scale))
	health = scaled_max_health
	min_health = 0
	windup_hold = -1
	state = EnemyBrain.State.IDLE
	_state_ticks = 0
	clear_status()
	active = true


## Sunucu: düşmanı havuza geri koyar.
func despawn() -> void:
	min_health = 0
	windup_hold = -1
	active = false
	health = 0
	state = EnemyBrain.State.IDLE
	_state_ticks = 0
	clear_status()


## Sunucu: bir tick'lik yapay zekâ. `targets` hayattaki oyuncuların konumları,
## `other_positions` ve `other_radii` diğer canlı düşmanlardır (üst üste binmemek için).
func server_tick(
	delta: float,
	tick: int,
	targets: Array[Vector3],
	other_positions: Array[Vector3] = [],
	other_radii: Array[float] = []
) -> void:
	if not is_targetable():
		return
	# Eğitim Avı: uyarı alanı yarıda donar, oyuncu atılınca sürer.
	if windup_hold >= 0 and state == EnemyBrain.State.WINDUP and _state_ticks >= windup_hold:
		return
	var index := EnemyBrain.pick_target(position, targets)
	var target := targets[index] if index >= 0 else Vector3.ZERO
	var speed := StatusRules.speed_scale(chill_until, tick, chill_factor()) * DifficultyRules.speed(affix)
	var result := EnemyBrain.step(
		state, _state_ticks, position, facing, index >= 0, target, delta, stats(), aim_point, speed)
	state = result["state"]
	_state_ticks = result["state_ticks"]
	position = result["position"]
	facing = result["facing"]
	aim_point = result["aim"]
	if state == EnemyBrain.State.CHASE:
		position = EnemyBrain.separate(position, radius(), other_positions, other_radii)
	if result["strike"]:
		var strike := stats()
		struck.emit(self, tick)
		# Dalış: vuruş alanı başlangıçtan kilitlendi, sonra şeridin ucuna atılır.
		if strike.dash:
			position = result["dash_to"]
		# Vuruştan sonra sıradaki saldırıya geç.
		attack_index = posmod(attack_index + 1, attacks().size())
		# Patlayan düşman kendi de ölür (öldüren oyuncu yoktur).
		if strike.self_destruct:
			health = 0


func _process(delta: float) -> void:
	# Ölen düşman, ölüm animasyonu bitene kadar görünür kalır.
	if active and _shown_health > 0 and health <= 0:
		_death_left = DEATH_SECONDS
	if not active:
		_death_left = 0.0
	elif _death_left > 0.0:
		_death_left -= delta
	visible = active and (health > 0 or _death_left > 0.0)

	if elite != _shown_elite or affix != _shown_affix:
		_show_elite()
	_update_impact(delta)
	if not visible or health <= 0:
		_shown_health = health if active else -1
		_shown_state = EnemyBrain.State.IDLE
		for node in _telegraphs:
			node.visible = false
		if _projectile != null:
			_projectile.visible = false
		# Son anda yere gömülerek kaybolur.
		var sink := clampf(_death_left / 0.25, 0.0, 1.0) if visible else 1.0
		body.scale = _body_scale * maxf(sink, 0.01)
		return

	visual.rotation.y = VisualSmooth.turn(visual.rotation.y, atan2(-facing.x, -facing.z), delta)
	var winding := state == EnemyBrain.State.WINDUP
	if winding and _shown_state != EnemyBrain.State.WINDUP:
		_windup_time = 0.0
		_projectile_from = global_position + Vector3(0.0, radius() * 2.0, 0.0)
	elif winding:
		_windup_time += delta
		if windup_hold >= 0:
			_windup_time = minf(_windup_time, float(windup_hold) / float(Balance.TICKRATE))
	if _shown_state == EnemyBrain.State.WINDUP and state == EnemyBrain.State.RECOVER:
		_show_impact()
	_shown_state = state

	var current := posmod(attack_index, _telegraphs.size())
	var progress := windup_progress()
	for i in _telegraphs.size():
		var node := _telegraphs[i]
		node.visible = winding and i == current
		if node.visible:
			TelegraphMesh.set_progress(node, progress)
			if node.top_level:
				# Daire, düşmanın değil nişan noktasının üstünde durur.
				node.global_position = Vector3(aim_point.x, 0.04, aim_point.z)
	if _projectile != null:
		_projectile.visible = winding
		if winding:
			# Mermi hazırlık boyunca nişan noktasına doğru bir yay çizer.
			var target := Vector3(aim_point.x, 0.2, aim_point.z)
			var at := _projectile_from.lerp(target, progress)
			at.y += sin(progress * PI) * 3.0
			_projectile.global_position = at

	if health != _shown_health:
		if _shown_health >= 0 and health < _shown_health:
			_flash_left = 0.1
		_shown_health = health
	if _flash_left > 0.0:
		_flash_left -= delta
	body.scale = _body_scale * (1.1 if _flash_left > 0.0 else 1.0) * _pose_scale(progress)
	var hover := _hover_height()
	if hover > 0.0:
		_hover_time += delta
		body.position.y = hover + sin(_hover_time * 3.2) * 0.12


## Vuruş anı: uyarı alanında kısa bir parlama.
func _show_impact() -> void:
	var strike := stats()
	# Vuruştan sonra sıradaki saldırıya geçilmiş olabilir; biten saldırıyı bul.
	var all := attacks()
	if all.size() > 1:
		strike = all[posmod(attack_index - 1, all.size())]
	var at := global_position
	var size := strike.strike_range
	if strike.shape == EnemyStats.Shape.CIRCLE:
		at = Vector3(aim_point.x, 0.0, aim_point.z)
	else:
		at += Vector3(facing.x, 0.0, facing.z) * strike.strike_range * 0.55
		size = strike.strike_range * 0.6
	_impact.global_position = Vector3(at.x, 0.07, at.z)
	_impact.set_meta(&"size", size)
	_impact_left = IMPACT_SECONDS
	_impact.visible = true


func _update_impact(delta: float) -> void:
	if _impact_left <= 0.0:
		return
	_impact_left -= delta
	if _impact_left <= 0.0 or not active:
		_impact_left = 0.0
		_impact.visible = false
		return
	var t := 1.0 - _impact_left / IMPACT_SECONDS
	var size: float = _impact.get_meta(&"size", 1.0)
	var grow := size * lerpf(0.5, 1.0, t)
	_impact.scale = Vector3(grow, 1.0, grow)
	var mat := _impact.mesh.surface_get_material(0) as StandardMaterial3D
	mat.albedo_color.a = 0.8 * (1.0 - t)
