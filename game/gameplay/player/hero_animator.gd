class_name HeroAnimator
extends Node
## Kahraman modelinin animasyonlarını oyuncunun durumuna göre seçer.
##
## Yalnızca görseldir: oyun durumunu okur, hiçbir şeyi değiştirmez. Sunucu
## otoriter simülasyon bu düğümden etkilenmez.

const LOOPING: Array[StringName] = [&"idle", &"run"]
const BLEND: float = 0.1
## Bu hızın (m/sn) üstünde koşu animasyonu başlar; koşarken STOP_SPEED_THRESHOLD
## altına inince durur. Arada fark olmazsa hız eşiğin çevresinde gidip
## gelirken koşu ve bekleme kare kare yer değiştirir (titreme).
const RUN_SPEED_THRESHOLD: float = 0.6
const STOP_SPEED_THRESHOLD: float = 0.3
## Ölçülen hızın yumuşatılması (1/sn): konum tick'lerle değiştiği için kare
## kare ölçülen hız zıplar (ör. iki tick'in bir karede işlendiği kare).
const SPEED_EASE: float = 18.0
## Bundan hızlı "hareket" ışınlanmadır (yeniden doğuş), koşu sayılmaz (m/sn).
const TELEPORT_SPEED: float = 40.0
## Modelin kendi "attack" klibinden oynatılacak bölüm: [başlangıç oranı, bitiş
## oranı, hız]. Meshy klipleri uzun (okçununki 6 sn); oyunda ~0,9 sn sürmeli.
## Şövalyenin klibi önce bir tur döner, sonra baş üstünden çapraz keser: normal
## saldırı yalnızca kesişi (0,6-0,85), Dönen Darbe tüm klibi oynar.
const ATTACK_SECTIONS: Dictionary = {
	"hero_knight": [0.6, 0.85, 1.2],
	"hero_archer": [0.12, 0.5, 2.6],
	"hero_mage": [0.05, 0.65, 1.3],
	# KayKit klipleri kısa: balta baştan aşağı iner, bıçaklar hızlı keser.
	"hero_barbarian": [0.15, 0.72, 1.35],
	"hero_shadow": [0.08, 0.7, 2.2],
}
## Hareketli güçlerin kendi klibi ("skill") bu hızla oynar: sıçrayış havada
## kaldığı süreye, atılış kısa hamleye sığsın.
const SKILL_CLIP_SPEEDS: Dictionary = {
	SkillStats.Shape.LEAP: 2.0,
	SkillStats.Shape.DASH: 2.6,
}
## Koşarken saldırı klibi en az bu kadar oynar, sonra koşu devralır.
const ATTACK_MOVE_LOCK: float = 0.3
## Uzun kliplerin oynatma hızı (Meshy "Stand Up" 6,6 sn sürer).
const SPEEDS: Dictionary = {&"revive": 2.6, &"down": 1.2}
## Dönen Darbe'de saldırı klibinin tamamı (kendi içinde bir tur döner).
const SPIN_SECTION: Array = [0.0, 1.0, 1.3]

@export var player: Player
@export var model: Node3D

var _anim: AnimationPlayer
var _last_position: Vector3 = Vector3.ZERO
var _last_attack_tick: int = -100000
var _last_skill_tick: int = -100000
## Okçu ve büyücünün yordamsal saldırı pozları (PLACEHOLDER, bkz. HeroPose).
var _pose: HeroPose
## Büyücünün asa parlaması (yalnızca asa taşıyan kahramanda).
var _glow: StaffGlow
## Şövalyenin Dönen darbe'de modeli kendi ekseninde döndürmesi.
const SPIN_SECONDS: float = 0.42
var _spin_left: float = 0.0
var _model_yaw: float = 0.0
var _was_downed: bool = false
var _locked_until_done: bool = false
var _last_health: int = 0
var _attack_started: float = -10.0
var _speed: float = 0.0
var _running: bool = false


func _ready() -> void:
	_anim = _find_animation_player(model)
	if _anim == null:
		set_process(false)
		return
	for anim_name: StringName in LOOPING:
		if _anim.has_animation(anim_name):
			_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_on_animation_finished)
	_last_position = player.position
	_last_attack_tick = player.last_attack_tick
	_last_skill_tick = player.last_skill_tick
	_pose = _add_pose(model)
	_model_yaw = model.rotation.y
	_last_health = player.health
	_was_downed = player.is_downed()
	_play(&"down" if _was_downed else &"idle")


func _process(delta: float) -> void:
	_update_spin(delta)
	var raw_speed := 0.0
	if delta > 0.0:
		raw_speed = player.position.distance_to(_last_position) / delta
	_last_position = player.position
	if raw_speed > TELEPORT_SPEED:
		raw_speed = 0.0
		_speed = 0.0
	_speed = VisualSmooth.ease_value(_speed, raw_speed, delta, SPEED_EASE)
	_running = _speed > (STOP_SPEED_THRESHOLD if _running else RUN_SPEED_THRESHOLD)

	var hurt := player.health < _last_health
	_last_health = player.health

	var downed := player.is_downed()
	if downed:
		if not _was_downed:
			_play(&"down", true)
		_was_downed = true
		return
	if _was_downed:
		_was_downed = false
		_play(&"revive", true)
		_locked_until_done = true

	if DodgeRules.is_dodging(player.dodge_tick, NetworkTime.tick):
		_locked_until_done = false
		_play(&"dodge")
		return

	if player.last_skill_tick != _last_skill_tick:
		_last_skill_tick = player.last_skill_tick
		if NetworkTime.tick - _last_skill_tick < player.skill_cooldown_ticks():
			if _on_skill():
				return

	if player.last_attack_tick != _last_attack_tick:
		_last_attack_tick = player.last_attack_tick
		if NetworkTime.tick - _last_attack_tick < player.weapon().cooldown_ticks:
			if _on_attack():
				return

	if _locked_until_done and _running and _anim.current_animation == &"attack" \
			and _now() - _attack_started > ATTACK_MOVE_LOCK:
		_locked_until_done = false
	if _locked_until_done:
		return
	if hurt:
		# Vurulma tepkisi kısa sürer ve saldırıyı ya da kaçınmayı kesmez.
		_play(&"hit", true)
		_locked_until_done = true
		return
	_play(&"run" if _running else &"idle")


## Saldırı başladı. Kılıç modelin kendi vuruş animasyonunu oynatır; yay ve
## asa koşu ya da bekleme animasyonunun üstüne kol pozu ekler. Animasyon
## kilitlendiyse true döner.
func _on_attack() -> bool:
	if _anim.has_animation(&"attack"):
		_play_attack()
		if player.weapon().shape == WeaponStats.Shape.BLAST and _staff_glow() != null:
			_staff_glow().flash_attack()
		return true
	match player.weapon().shape:
		WeaponStats.Shape.LINE:
			_play_pose(HeroPose.Kind.BOW_SHOT)
		WeaponStats.Shape.BLAST:
			_play_pose(HeroPose.Kind.CAST)
			if _staff_glow() != null:
				_staff_glow().flash_attack()
		_:
			_play(&"attack_1", true)
			_locked_until_done = true
			return true
	return false


## Özel güç kullanıldı: Şövalye ikinci vuruş animasyonunu (varsa) oynatır,
## Okçu yaylım pozu, Büyücü iki kolu kaldırıp meteor çağırma pozu alır.
func _on_skill() -> bool:
	if player.skill().moves() and _anim.has_animation(&"skill"):
		_anim.stop()
		_anim.play(&"skill", BLEND, float(SKILL_CLIP_SPEEDS.get(player.skill().shape, 1.0)))
		_locked_until_done = true
		_attack_started = _now()
		return true
	if _anim.has_animation(&"attack") and player.skill().shape != SkillStats.Shape.NOVA:
		_play_attack()
		if player.skill().shape == SkillStats.Shape.METEOR and _staff_glow() != null:
			_staff_glow().flash_skill()
		return true
	match player.skill().shape:
		SkillStats.Shape.FAN:
			_play_pose(HeroPose.Kind.BOW_VOLLEY)
		SkillStats.Shape.METEOR:
			_play_pose(HeroPose.Kind.METEOR)
			if _staff_glow() != null:
				_staff_glow().flash_skill()
		_:
			# Dönen darbe: modelin saldırı klibi zaten bir tur döner; eski
			# modellerde ikinci vuruş oynarken model kendi ekseninde döner.
			if _anim.has_animation(&"attack"):
				_play_attack(SPIN_SECTION)
			else:
				_play(&"attack_2" if _anim.has_animation(&"attack_2") else &"attack_1", true)
				_spin_left = SPIN_SECONDS
			_locked_until_done = true
			return true
	return false


func _staff_glow() -> StaffGlow:
	if _glow == null and player.weapon().shape == WeaponStats.Shape.BLAST:
		_glow = StaffGlow.attach(model)
	return _glow


## Elde görünen silah değişti (ekipman): asa parlaması yeni ucun yerine geçer.
func weapon_changed() -> void:
	if _glow != null:
		_glow.fit_to_weapon()


## Modelin saldırı klibinin oyun için seçilen bölümünü oynatır (ATTACK_SECTIONS).
func _play_attack(section: Array = []) -> void:
	var length := _anim.get_animation(&"attack").length
	if section.is_empty():
		section = ATTACK_SECTIONS.get(HeroCatalog.id_of(player.hero), [0.0, 1.0, 1.0])
	_anim.stop()
	_anim.play_section(&"attack", length * float(section[0]), length * float(section[1]), BLEND, float(section[2]))
	_locked_until_done = true
	_attack_started = _now()


static func _now() -> float:
	return float(Time.get_ticks_msec()) * 0.001


## Dönüşte modelin yönü: hızlı başlayıp yavaşlayan bir tam tur.
func _update_spin(delta: float) -> void:
	if _spin_left <= 0.0:
		return
	_spin_left = maxf(_spin_left - delta, 0.0)
	var t := 1.0 - _spin_left / SPIN_SECONDS
	var eased := 1.0 - pow(1.0 - t, 2.0)
	model.rotation.y = _model_yaw + TAU * eased if _spin_left > 0.0 else _model_yaw


func _play_pose(kind: int) -> void:
	if _pose != null:
		_pose.play(kind)


func _add_pose(root: Node) -> HeroPose:
	var skeleton := _find_skeleton(root)
	if skeleton == null:
		return null
	var pose := HeroPose.new()
	skeleton.add_child(pose)
	return pose


func _find_skeleton(root: Node) -> Skeleton3D:
	if root == null:
		return null
	for child in root.get_children():
		if child is Skeleton3D:
			return child
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _play(anim_name: StringName, restart: bool = false) -> void:
	if not _anim.has_animation(anim_name):
		return
	if restart:
		_anim.stop()
	elif _anim.current_animation == anim_name:
		return
	_anim.play(anim_name, BLEND, float(SPEEDS.get(anim_name, 1.0)))


func _on_animation_finished(_anim_name: StringName) -> void:
	_locked_until_done = false


func _find_animation_player(root: Node) -> AnimationPlayer:
	if root == null:
		return null
	for child in root.get_children():
		if child is AnimationPlayer:
			return child
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
