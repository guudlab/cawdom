class_name FxDirector
extends Node3D
## Dövüş olaylarını görsel efekte çevirir: vurulan düşmanda kıvılcım ve beyaz
## parlama, buz tutunca buz kırığı, tutuşunca kor, ölünce duman, oyuncu hasar
## alınca kırmızı kıvılcım ve (yerel oyuncuysa) hafif kamera sarsıntısı.
##
## Olayları CombatWatch'tan alır. Silahların ve özel güçlerin kendi efektleri
## (kılıç hilali, ok, ateş topu, meteor) PlayerVisual ve WeaponFx'tedir.
## Yalnızca görseldir; hiçbir oyun durumunu değiştirmez.

## Yanma hasarı bu değerden küçük ya da eşitse vuruş kıvılcımı yerine kor çıkar.
const BURN_HIT_MAX: int = Balance.BURN_DAMAGE
const HURT_SHAKE: float = 0.35
const DOWN_SHAKE: float = 0.6
const BOSS_DEATH_SHAKE: float = 1.0

var _bursts: FxBursts


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_bursts = FxBursts.new()
	_bursts.name = "Bursts"
	add_child(_bursts)


func listen(watch: CombatWatch) -> void:
	watch.enemy_damaged.connect(_on_enemy_damaged)
	watch.enemy_died.connect(_on_enemy_died)
	watch.enemy_status_gained.connect(_on_enemy_status_gained)
	watch.player_damaged.connect(_on_player_damaged)
	watch.player_downed.connect(_on_player_downed)
	watch.player_revived.connect(_on_player_revived)


## Odaya girerken ve çıkarken çağrılır.
func reset() -> void:
	CameraShake.reset()


func _on_enemy_damaged(enemy: Enemy, amount: int) -> void:
	if _bursts == null:
		return
	var at := _chest(enemy)
	var burning := enemy.status_flags & Element.FLAG_BURNING != 0
	if burning and amount <= BURN_HIT_MAX:
		_bursts.burst(FxBursts.Kind.EMBER, at, 0.8)
		_flash(enemy, 0.35)
		return
	var big := amount >= Balance.SKILL_DAMAGE
	_bursts.burst(FxBursts.Kind.HIT_BIG if big else FxBursts.Kind.HIT, at, 1.0 + enemy.radius() * 0.3)
	_flash(enemy, 1.0)


func _on_enemy_died(enemy: Enemy) -> void:
	if _bursts == null:
		return
	_bursts.burst(FxBursts.Kind.SMOKE, _chest(enemy), 0.8 + enemy.radius())
	if enemy is BossEnemy:
		# Boss yenildi: büyük patlama, parçalar, toz ve herkeste güçlü sarsıntı.
		var at := _chest(enemy)
		_bursts.burst(FxBursts.Kind.FLASH, at, 2.4)
		_bursts.burst(FxBursts.Kind.EXPLOSION, at, 2.0)
		_bursts.burst(FxBursts.Kind.DEBRIS, at, 1.8)
		_bursts.burst(FxBursts.Kind.DUST, enemy.global_position + Vector3(0.0, 0.1, 0.0), 2.2)
		CameraShake.add(BOSS_DEATH_SHAKE)
		Haptics.thud()


func _on_enemy_status_gained(enemy: Enemy, gained: int) -> void:
	if _bursts == null:
		return
	if gained & Element.FLAG_CHILLED:
		_bursts.burst(FxBursts.Kind.FROST, _chest(enemy), 1.0 + enemy.radius() * 0.5)
	if gained & Element.FLAG_BURNING:
		_bursts.burst(FxBursts.Kind.EMBER, _chest(enemy), 1.0 + enemy.radius() * 0.5)


func _on_player_damaged(player: Player, _amount: int) -> void:
	if _bursts != null:
		_bursts.burst(FxBursts.Kind.HIT, player.global_position + Vector3(0.0, 0.9, 0.0), 0.8)
	if player.is_local():
		CameraShake.add(HURT_SHAKE)


func _on_player_downed(player: Player) -> void:
	if _bursts != null:
		_bursts.burst(FxBursts.Kind.DUST, player.global_position + Vector3(0.0, 0.1, 0.0), 0.8)
	if player.is_local():
		CameraShake.add(DOWN_SHAKE)


func _on_player_revived(player: Player) -> void:
	if _bursts != null:
		_bursts.burst(FxBursts.Kind.FROST, player.global_position + Vector3(0.0, 0.8, 0.0), 1.2)


func _flash(enemy: Enemy, strength: float) -> void:
	var fx := enemy.get_node_or_null(^"StatusFx") as StatusFx
	if fx != null:
		fx.flash(strength)


## Kıvılcımların çıkacağı nokta: gövdenin ortası, kameraya biraz yakın.
func _chest(enemy: Enemy) -> Vector3:
	var r := enemy.radius()
	return enemy.global_position + Vector3(0.0, 0.5 + r * 0.8, 0.25)
