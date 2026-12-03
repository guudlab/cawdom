class_name ProgressionRules
extends RefCounted
## Kahraman seviyesi ve deneyim (XP) kuralları. Saf hesap: durum tutmaz.
## Sayılar `res://data/progression.json` dosyasından gelir.
##
## Her kahramanın (Şövalye, Okçu, Büyücü) kendi XP toplamı vardır; seviye bu
## toplamdan hesaplanır, ayrıca saklanmaz. Böylece eğri değişirse kayıtlar
## bozulmaz.


static func _cfg() -> Dictionary:
	return GameData.table("progression")


static func max_level() -> int:
	return int(_cfg().get("max_level", 30))


## `level` seviyesinden bir sonrakine geçmek için gereken XP.
static func xp_to_next(level: int) -> int:
	var cfg := _cfg()
	var first := float(cfg.get("xp_first_level", 100))
	var growth := float(cfg.get("xp_growth", 1.15))
	return int(round(first * pow(growth, maxi(level, 1) - 1)))


## 1. seviyeden `level` seviyesine ulaşmak için gereken toplam XP.
static func total_xp_for_level(level: int) -> int:
	var total := 0
	for l in range(1, clampi(level, 1, max_level())):
		total += xp_to_next(l)
	return total


## Toplam XP'nin karşılık geldiği seviye (1 ile en yüksek seviye arası).
static func level_for_xp(xp: int) -> int:
	var level := 1
	var needed := 0
	while level < max_level():
		needed += xp_to_next(level)
		if xp < needed:
			break
		level += 1
	return level


## Seviye içindeki ilerleme: [bu seviyede kazanılan XP, sonraki seviye için gereken].
## En yüksek seviyede [0, 0] döner.
static func level_progress(xp: int) -> Array[int]:
	var level := level_for_xp(xp)
	if level >= max_level():
		return [0, 0]
	return [maxi(xp, 0) - total_xp_for_level(level), xp_to_next(level)]


## Seviyenin can ve hasara verdiği çarpan (1. seviyede 1.0).
static func stat_multiplier(level: int) -> float:
	var bonus := float(_cfg().get("stat_bonus_per_level", 0.03))
	return 1.0 + bonus * (clampi(level, 1, max_level()) - 1)


## Seviyeye göre büyütülmüş can ya da hasar (tam sayıya yuvarlanır).
static func scaled(value: int, level: int) -> int:
	return int(round(float(value) * stat_multiplier(level)))


## Seviyeyle açılan toplam yetenek puanı.
static func skill_points(level: int) -> int:
	var every := maxi(int(_cfg().get("levels_per_skill_point", 2)), 1)
	return clampi(level, 1, max_level()) / every


## Bir avın verdiği XP. Yenilen av da en az `defeat_min` verir; zor avlar
## cezalandırıcı olmasın.
static func hunt_xp(victory: bool, waves_cleared: int, boss_defeated: bool) -> int:
	var table: Dictionary = _cfg().get("hunt_xp", {})
	var xp := int(table.get("per_wave", 0)) * maxi(waves_cleared, 0)
	if victory:
		xp += int(table.get("victory", 0))
		if boss_defeated:
			xp += int(table.get("boss", 0))
	else:
		xp = maxi(xp, int(table.get("defeat_min", 0)))
	return xp
