class_name BossEnemy
extends AiEnemy
## İlk boss (Diken Kral). İki saldırıyı sırayla kullanır: önündeki geniş yaya
## vuran darbe ve uzaktaki oyuncunun bulunduğu noktada patlayan diken alanı.
## Canı oyuncu sayısına göre artar (bkz. HuntRules.boss_health_scale).
##
## İki aşamalı: canı yarıya inince öfkelenir (EnemyStats.enraged): daha hızlı
## yürür, daha kısa hazırlanır, biraz daha sert vurur ve kızıl parlar. Aşama
## eşitlenen candan hesaplanır, ayrıca eşitleme gerekmez.

## Saldırıların arayüzde gösterilen adları (`attacks()` sırasıyla).
const ATTACK_NAMES: Array[String] = ["DİKEN DARBESİ", "DİKEN PATLAMASI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.boss_slam(), EnemyStats.boss_burst()]


var _enraged_attacks: Array[EnemyStats] = []
var _shown_enraged: bool = false
var _glow: OmniLight3D


func is_enraged() -> bool:
	return active and EnemyStats.is_enraged(health, max_health())


func stats() -> EnemyStats:
	if not is_enraged():
		return super.stats()
	if _enraged_attacks.is_empty():
		for attack in attacks():
			_enraged_attacks.append(EnemyStats.enraged(attack))
	return _enraged_attacks[posmod(attack_index, _enraged_attacks.size())]


func max_health() -> int:
	# Öfke eşiği ölçeklenmiş candan hesaplanır; temel can tek kaynaktır.
	return scaled_max_health if scaled_max_health > 0 else super.stats().max_health


func _process(delta: float) -> void:
	super._process(delta)
	var enraged := is_enraged()
	if enraged == _shown_enraged:
		return
	_shown_enraged = enraged
	if DisplayServer.get_name() == "headless":
		return
	if _glow == null:
		_glow = OmniLight3D.new()
		_glow.light_color = Color("ff5a2a")
		_glow.light_energy = 2.2
		_glow.omni_range = 4.5
		_glow.position = Vector3(0.0, 1.6, 0.0)
		add_child(_glow)
	_glow.visible = enraged
	if enraged:
		if FxBursts.current != null:
			FxBursts.current.burst(FxBursts.Kind.EMBER, global_position + Vector3(0.0, 1.4, 0.0), 2.4)
		CameraShake.add(0.5)
		Sfx.play(&"boss_warning")


func display_name() -> String:
	return "Diken Kral"


## Bölüm verisindeki boss türü (bkz. chapters.json `boss_kind`).
func kind() -> String:
	return "bramble_king"


## Saldırıların arayüzdeki adları (`attacks()` sırasıyla).
func attack_names() -> Array[String]:
	return ATTACK_NAMES


## Hazırlanmakta olduğu saldırının adı.
func attack_name() -> String:
	var names := attack_names()
	return names[posmod(attack_index, names.size())]
