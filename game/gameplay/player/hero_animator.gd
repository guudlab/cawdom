class_name HeroAnimator
extends Node
## Kahraman modelinin animasyonlarını oyuncunun durumuna göre seçer.
##
## Yalnızca görseldir: oyun durumunu okur, hiçbir şeyi değiştirmez. Sunucu
## otoriter simülasyon bu düğümden etkilenmez.

const LOOPING: Array[StringName] = [&"idle", &"run"]
const BLEND: float = 0.1
## Bu hızın (m/sn) üstünde koşu animasyonu oynar.
const RUN_SPEED_THRESHOLD: float = 0.6

@export var player: Player
@export var model: Node3D

var _anim: AnimationPlayer
var _last_position: Vector3 = Vector3.ZERO
var _last_attack_tick: int = -100000
var _was_downed: bool = false
var _locked_until_done: bool = false
var _last_health: int = 0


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
	_last_health = player.health
	_was_downed = player.is_downed()
	_play(&"down" if _was_downed else &"idle")


func _process(delta: float) -> void:
	var speed := 0.0
	if delta > 0.0:
		speed = player.position.distance_to(_last_position) / delta
	_last_position = player.position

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

	if player.last_attack_tick != _last_attack_tick:
		_last_attack_tick = player.last_attack_tick
		if NetworkTime.tick - _last_attack_tick < Balance.ATTACK_COOLDOWN_TICKS:
			_play(&"attack_1", true)
			_locked_until_done = true
			return

	if _locked_until_done:
		return
	if hurt:
		# Vurulma tepkisi kısa sürer ve saldırıyı ya da kaçınmayı kesmez.
		_play(&"hit", true)
		_locked_until_done = true
		return
	_play(&"run" if speed > RUN_SPEED_THRESHOLD else &"idle")


func _play(anim_name: StringName, restart: bool = false) -> void:
	if not _anim.has_animation(anim_name):
		return
	if restart:
		_anim.stop()
	elif _anim.current_animation == anim_name:
		return
	_anim.play(anim_name, BLEND)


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
