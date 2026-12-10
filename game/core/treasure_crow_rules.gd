class_name TreasureCrowRules
extends RefCounted
## Hazine Kargası (`res://data/treasure_crow.json`): normal avlarda bazen boss
## olmayan bir dalgada belirir, saldırmaz, en yakın oyuncudan kaçar ve süre
## dolunca uçup gider. Yakalanırsa odadaki her gerçek oyuncu bonus altın alır.
## Kararları sunucu verir (TreasureCrowServer); bunlar saf fonksiyonlardır.


static func table() -> Dictionary:
	return GameData.table("treasure_crow")


static func chance() -> float:
	return clampf(float(table().get("chance", 0.4)), 0.0, 1.0)


static func delay_ticks() -> int:
	return int(round(float(table().get("delay_seconds", 4)) * Balance.TICKRATE))


static func life_ticks() -> int:
	return maxi(1, int(round(float(table().get("seconds", 14)) * Balance.TICKRATE)))


static func max_health() -> int:
	return maxi(1, int(table().get("health", 70)))


static func speed() -> float:
	return float(table().get("speed", 4.4))


static func radius() -> float:
	return float(table().get("radius", 0.6))


## Yakalayınca her oyuncuya verilen altın.
static func gold() -> int:
	return maxi(0, int(table().get("gold", 150)))


## Bu avda karga gelecek mi; gelecekse hangi dalgada (yoksa -1). Yalnızca
## normal av; boss dalgaları ve ilk dalga hariç (oyuncu önce ısınsın).
## `roll` ve `pick` 0-1 arası rastgele sayılardır.
static func pick_wave(boss_waves: Array[int], wave_count: int, roll: float, pick: float) -> int:
	if roll >= chance():
		return -1
	var choices: Array[int] = []
	for wave in range(1, wave_count):
		if not boss_waves.has(wave):
			choices.append(wave)
	if choices.is_empty():
		return -1
	return choices[mini(int(pick * choices.size()), choices.size() - 1)]


## Kaçış yönü: en yakın oyuncudan uzağa, zamanla hafifçe kıvrılarak. Oyuncu
## yoksa düz ileri. `wobble` radyandır.
static func flee_direction(position: Vector3, players: Array[Vector3], wobble: float) -> Vector3:
	var nearest := Vector3.ZERO
	var best := INF
	for point in players:
		var d := Vector2(point.x - position.x, point.z - position.z).length_squared()
		if d < best:
			best = d
			nearest = point
	var away := Vector3(0.0, 0.0, -1.0)
	if best < INF:
		away = Vector3(position.x - nearest.x, 0.0, position.z - nearest.z)
		if away.length_squared() < 0.0001:
			away = Vector3(1.0, 0.0, 0.0)
	return away.normalized().rotated(Vector3.UP, wobble)
