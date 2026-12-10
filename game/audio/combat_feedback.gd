class_name CombatFeedback
extends Node
## Av sırasındaki olayları sese ve titreşime çevirir: savurma, isabet, hasar
## alma, yere düşme, kaldırılma, dalga başlangıcı, boss uyarısı, av sonu.
##
## Olayları CombatWatch'tan ve eşitlenen av durumundan (HuntDirector) alır.
## Yalnızca geri bildirimdir: hiçbir oyun durumunu değiştirmez.

## Başka oyuncuların sesleri bu kadar kısık çalar; ekranda kendi yaptığın öne çıksın.
const OTHERS_DB: float = -8.0
## Düşman bu kadar tick içinde ve bu oyuncunun menzilinde hasar aldıysa vuruşu
## yerel oyuncunun yaptığı varsayılır ve telefon titrer. İstemci kimin vurduğunu
## bilmez; bu yaklaşık bir eşleştirmedir.
const OWN_HIT_TICKS: int = 10
const OWN_HIT_MARGIN: float = 1.2

var roster: PlayerRoster
var hunt: HuntDirector

## Son görülen av evresi; -1 ise henüz bilinmiyor (ilk eşitlemede ses çalmaz).
var _phase: int = -1


func listen(watch: CombatWatch) -> void:
	watch.enemy_damaged.connect(_on_enemy_damaged)
	watch.enemy_died.connect(func(enemy: Enemy) -> void:
		Sfx.play(SfxCatalog.enemy_sound(_kind(enemy), "die")))
	watch.enemy_attacked.connect(func(enemy: Enemy) -> void:
		Sfx.play(SfxCatalog.enemy_sound(_kind(enemy), "attack")))
	watch.player_damaged.connect(_on_player_damaged)
	watch.player_downed.connect(_on_player_downed)
	watch.player_revived.connect(_on_player_revived)
	watch.player_attacked.connect(func(player: Player) -> void:
		Sfx.play(SfxCatalog.attack_sound(player.weapon().id), _gain(player)))
	watch.enemy_status_gained.connect(_on_enemy_status_gained)
	watch.player_used_skill.connect(_on_player_used_skill)
	watch.player_dodged.connect(_on_player_dodged)


## Odaya girerken ve çıkarken çağrılır: önceki odanın evresi yeni odada
## "değişiklik" sayılmasın.
func reset() -> void:
	_phase = -1


func _process(_delta: float) -> void:
	if hunt == null or not Session.is_active():
		return
	var phase := hunt.phase
	if phase == _phase:
		return
	var known := _phase >= 0
	_phase = phase
	if not known or LaunchOptions.training:
		return
	match phase:
		HuntRules.Phase.INTERMISSION:
			if hunt.is_boss_wave():
				Sfx.play(&"boss_warning")
				Haptics.bump()
		HuntRules.Phase.FIGHT:
			# İlk dalga geri sayımın "BAŞLA!" sesiyle gelir (bkz. StartCountdown).
			if hunt.wave > 0 or hunt.tower:
				Sfx.play(&"wave_start")
		HuntRules.Phase.VICTORY:
			Sfx.play(&"victory")
			Haptics.thud()
		HuntRules.Phase.DEFEAT:
			Sfx.play(&"defeat")
			Haptics.thud()


func _on_enemy_damaged(enemy: Enemy, amount: int) -> void:
	# Vuruşun kendisi (silahın sesi) ve düşmanın kendi tepkisi birlikte duyulur.
	Sfx.play(&"hit_strong" if amount >= Balance.SKILL_DAMAGE else &"hit")
	var own := SfxCatalog.enemy_sound(_kind(enemy), "hit")
	if own != &"hit":
		Sfx.play(own)
	if _is_own_hit(enemy):
		Haptics.bump()


## Ateş tutuşunca kısa çıtırtı, buz tutunca çatlama. Yanma her tick'te değil,
## yalnızca başlarken duyulur; sürekli çıtırtı kalabalık avda gürültü olurdu.
func _on_enemy_status_gained(_enemy: Enemy, gained: int) -> void:
	if gained & Element.FLAG_CHILLED:
		Sfx.play(&"freeze_hit")
	if gained & Element.FLAG_BURNING:
		Sfx.play(&"burn_tick")


func _on_player_damaged(player: Player, _amount: int) -> void:
	Sfx.play(&"hurt", _gain(player))
	if player.is_local() and not player.is_downed():
		Haptics.bump()


func _on_player_downed(player: Player) -> void:
	Sfx.play(&"down", _gain(player))
	if player.is_local():
		Haptics.thud()


func _on_player_revived(player: Player) -> void:
	Sfx.play(&"revive", _gain(player))
	if player.is_local():
		Haptics.bump()


func _on_player_used_skill(player: Player) -> void:
	Sfx.play(SfxCatalog.skill_sound(player.skill().id), _gain(player))
	if player.is_local():
		Haptics.bump()


func _on_player_dodged(player: Player) -> void:
	Sfx.play(&"dodge", _gain(player))
	if player.is_local():
		Haptics.tap()


func _kind(enemy: Enemy) -> String:
	var ai := enemy as AiEnemy
	return ai.kind() if ai != null else ""


func _gain(player: Player) -> float:
	return 0.0 if player.is_local() else OTHERS_DB


func _is_own_hit(enemy: Enemy) -> bool:
	if roster == null:
		return false
	var local := roster.local_avatar()
	if local == null:
		return false
	var tick := NetworkTime.tick
	var reach := 0.0
	if tick - local.last_skill_tick <= OWN_HIT_TICKS + local.skill().motion_ticks:
		var skill := local.skill()
		var radius := skill.radius * local.skill_area_scale()
		reach = radius if skill.shape == SkillStats.Shape.NOVA else skill.attack_range + radius
	elif tick - local.last_attack_tick <= OWN_HIT_TICKS:
		# Menzilli silahlarda isabet uzakta olur; menzil silahtan gelir.
		var weapon := local.weapon()
		reach = weapon.attack_range + (weapon.width if weapon.shape == WeaponStats.Shape.BLAST else 0.0)
	else:
		return false
	return local.global_position.distance_to(enemy.global_position) \
			<= reach + enemy.radius() + OWN_HIT_MARGIN
