class_name PowerupRules
extends RefCounted
## Haritadaki geçici güçlendirmeler (saf kurallar). Oyuncu bir küreye
## değince süreli bir etki kazanır: Öfke (hasar), Kalkan (alınan hasar azalır),
## Dev (büyür; hasar artar, alınan hasar azalır), Rüzgâr (hızlanır).
## Etkiler oyuncunun `buffs` dizisinde bitiş tick'i olarak tutulur (tür sırasıyla).
##
## PLACEHOLDER: süreler ve oranlar ilk denemeliktir.

enum Kind { RAGE, SHIELD, GIANT, WIND }

const NAMES: Array[String] = ["Öfke", "Kalkan", "Dev", "Rüzgâr"]
const COLORS: Array[Color] = [Color("eb463c"), Color("468cf0"), Color("f0be32"), Color("50d28c")]
## Süre (tick, 30 tick = 1 sn).
const DURATION_TICKS: Array[int] = [360, 360, 300, 300]

const RAGE_DAMAGE: float = 0.5
const SHIELD_DEFENSE: float = 0.4
const GIANT_DAMAGE: float = 0.25
const GIANT_DEFENSE: float = 0.25
const GIANT_SCALE: float = 1.35
const WIND_SPEED: float = 0.35

## Küreye dokunma mesafesi (metre, oyuncu merkezinden).
const PICKUP_RADIUS: float = 1.1
## Aynı anda haritada en çok bu kadar küre olur.
const MAX_PICKUPS: int = 4
## Bırakılan küre bu kadar tick sonra kaybolur.
const PICKUP_LIFETIME_TICKS: int = 900


static func count() -> int:
	return NAMES.size()


## Liste: önce türlerin bitiş tick'leri, sonra başlangıç tick'leri (2 x tür sayısı).
static func empty() -> PackedInt32Array:
	var list := PackedInt32Array()
	list.resize(count() * 2)
	list.fill(-1)
	return list


## Etki alındığı tick'ten sonra başlar ve bitişe kadar sürer. Başlangıç da
## saklanır: istemci ve sunucu geçmiş tick'leri yeniden hesaplarken (rollback)
## güçlendirme alınmadan önceki tick'lere hız eklenmez, tahmin şaşmaz.
static func is_active(buffs: PackedInt32Array, kind: int, tick: int) -> bool:
	if kind < 0 or kind >= count() or buffs.size() < count() * 2:
		return false
	return buffs[kind] > tick and buffs[count() + kind] < tick


## Kalan süre (tick); etkin değilse 0.
static func remaining(buffs: PackedInt32Array, kind: int, tick: int) -> int:
	return maxi(0, buffs[kind] - tick) if kind >= 0 and kind < buffs.size() else 0


## Etkiyi verir; aynı tür etkin ise süre baştan başlar (üst üste eklenmez).
## Etkinken yeniden alınırsa başlangıç değişmez: arada kesinti olmamıştır.
static func granted(buffs: PackedInt32Array, kind: int, tick: int) -> PackedInt32Array:
	var list := buffs.duplicate() if buffs.size() == count() * 2 else empty()
	if not is_active(list, kind, tick):
		list[count() + kind] = tick
	list[kind] = tick + DURATION_TICKS[kind]
	return list


## Verdiği hasarın çarpanı.
static func damage_scale(buffs: PackedInt32Array, tick: int) -> float:
	var scale := 1.0
	if is_active(buffs, Kind.RAGE, tick):
		scale += RAGE_DAMAGE
	if is_active(buffs, Kind.GIANT, tick):
		scale += GIANT_DAMAGE
	return scale


## Aldığı hasarın çarpanı (Kalkan ve Dev çarpılarak birleşir).
static func taken_scale(buffs: PackedInt32Array, tick: int) -> float:
	var scale := 1.0
	if is_active(buffs, Kind.SHIELD, tick):
		scale *= 1.0 - SHIELD_DEFENSE
	if is_active(buffs, Kind.GIANT, tick):
		scale *= 1.0 - GIANT_DEFENSE
	return scale


static func speed_scale(buffs: PackedInt32Array, tick: int) -> float:
	return 1.0 + WIND_SPEED if is_active(buffs, Kind.WIND, tick) else 1.0


## Karakterin görünen boyu.
static func body_scale(buffs: PackedInt32Array, tick: int) -> float:
	return GIANT_SCALE if is_active(buffs, Kind.GIANT, tick) else 1.0


## Dalga başında çıkan kürenin türü: bölüm ve dalgaya göre sırayla döner.
static func wave_kind(chapter: int, wave: int) -> int:
	return posmod(chapter + wave, count())


## Elit düşmanın bıraktığı kürenin türü (sırayla).
static func drop_kind(serial: int) -> int:
	return posmod(serial * 3 + 1, count())


## Haritadaki küre listesinden (x, tür, z, bitiş) dokunulan ilk kürenin sırası; yoksa -1.
static func touched(pickups: PackedVector4Array, position: Vector3, tick: int) -> int:
	for i in pickups.size():
		var p := pickups[i]
		if p.w > tick and Vector2(position.x - p.x, position.z - p.z).length() <= PICKUP_RADIUS:
			return i
	return -1
