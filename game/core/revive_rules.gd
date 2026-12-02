class_name ReviveRules
extends RefCounted
## Takım arkadaşını kaldırma (revive) kuralları. Saf fonksiyondur; yalnızca
## sunucu çalıştırır, ilerleme istemcilere eşitlenir.


## Yardım eden, yere düşen oyuncuya yeterince yakın mı?
static func in_range(downed: Vector3, helper: Vector3) -> bool:
	var dx := downed.x - helper.x
	var dz := downed.z - helper.z
	return dx * dx + dz * dz <= Balance.PLAYER_REVIVE_RANGE * Balance.PLAYER_REVIVE_RANGE


## Bir tick ilerletir ve yeni ilerlemeyi döndürür. Yardım eden yakındaysa
## ilerleme artar, değilse geri akar. Ayakta olan oyuncunun ilerlemesi sıfırdır.
static func step(progress: int, is_downed: bool, helper_near: bool) -> int:
	if not is_downed:
		return 0
	if helper_near:
		return mini(progress + 1, Balance.PLAYER_REVIVE_TICKS)
	return maxi(progress - Balance.PLAYER_REVIVE_DECAY, 0)


static func is_complete(progress: int) -> bool:
	return progress >= Balance.PLAYER_REVIVE_TICKS
