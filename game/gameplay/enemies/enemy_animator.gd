class_name EnemyAnimator
extends Node
## Düşman modelinin animasyonlarını yapay zekâ durumuna göre seçer: bekleme,
## yürüme, saldırıya hazırlanma, vuruş, toparlanma, vurulma ve ölüm.
##
## Yalnızca görseldir: eşitlenen durumu okur, hiçbir şeyi değiştirmez. Kliplerin
## hızı, arketipin hazırlık ve toparlanma sürelerine uyacak şekilde ayarlanır;
## böylece animasyon ile yerdeki uyarı alanı aynı anda biter.

const LOOPING: Array[StringName] = [&"idle", &"walk"]
const BLEND: float = 0.12

var _enemy: AiEnemy
var _anim: AnimationPlayer
var _state: int = -1
var _shown_health: int = -1
var _dead: bool = false
var _hit_left: float = 0.0
## Eğitim Avı: saldırı hazırlığı donduysa (AiEnemy.windup_hold) klip de durur.
var _held: bool = false


func _init(enemy: AiEnemy, model: Node3D) -> void:
	_enemy = enemy
	_anim = _find_animation_player(model)


func _ready() -> void:
	if _anim == null:
		set_process(false)
		return
	for anim_name: StringName in LOOPING:
		var clip := _clip(anim_name)
		if _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_on_finished)


func _process(delta: float) -> void:
	if not _enemy.active:
		_state = -1
		_shown_health = -1
		_dead = false
		return
	var health := _enemy.health
	if health <= 0:
		if not _dead:
			_dead = true
			_play(&"die", 0.05)
		return
	if _dead or _shown_health < 0:
		# Yeni doğdu: baştan başla.
		_dead = false
		_state = -1
	var was_hit := _shown_health >= 0 and health < _shown_health
	_shown_health = health

	var state := _enemy.state
	var held := state == EnemyBrain.State.WINDUP and _enemy.windup_hold >= 0 \
			and _enemy.windup_ticks_left() <= _enemy.stats().windup_ticks - _enemy.windup_hold
	if held != _held:
		_held = held
		if held:
			_anim.pause()
		elif state == EnemyBrain.State.WINDUP:
			_anim.play()
	if state != _state:
		_state = state
		_hit_left = 0.0
		match state:
			EnemyBrain.State.WINDUP:
				_play_timed(&"windup", _seconds(_enemy.stats().windup_ticks))
			EnemyBrain.State.RECOVER:
				_play(&"strike", 0.04)
			EnemyBrain.State.CHASE:
				_play(&"walk")
			_:
				_play(&"idle")
		return

	# Vurulma tepkisi yalnızca saldırmıyorken oynar; saldırı animasyonu okunaklı kalmalı.
	if was_hit and (state == EnemyBrain.State.CHASE or state == EnemyBrain.State.IDLE):
		_play(&"hit", 0.04)
		_hit_left = 0.2
	elif _hit_left > 0.0:
		_hit_left -= delta
		if _hit_left <= 0.0:
			_play(&"walk" if state == EnemyBrain.State.CHASE else &"idle")


func _on_finished(anim_name: StringName) -> void:
	if anim_name == _clip(&"strike") and _state == EnemyBrain.State.RECOVER and not _dead:
		var left := _seconds(_enemy.stats().recover_ticks) - _length(&"strike")
		_play_timed(&"recover", maxf(left, 0.2))


func _seconds(ticks: int) -> float:
	return float(ticks) / float(Balance.TICKRATE)


## Mantıksal adın (idle, walk, windup...) bu modeldeki klip adı. Hazır
## modellerin klip adları farklıdır; düşman `clip_names()` ile eşler.
func _clip(anim_name: StringName) -> StringName:
	return _enemy.clip_names().get(anim_name, anim_name)


func _length(anim_name: StringName) -> float:
	var clip := _clip(anim_name)
	return _anim.get_animation(clip).length if _anim.has_animation(clip) else 0.0


## Klibi, verilen sürede bitecek hızda oynatır.
func _play_timed(anim_name: StringName, duration: float) -> void:
	var length := _length(anim_name)
	if length <= 0.0:
		return
	_anim.play(_clip(anim_name), BLEND, length / maxf(duration, 0.05))


func _play(anim_name: StringName, blend: float = BLEND) -> void:
	var clip := _clip(anim_name)
	if _anim.has_animation(clip):
		_anim.play(clip, blend)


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
