class_name StatusRules
extends RefCounted
## Durum etkilerinin (yanma, üşüme) kuralları. Saf fonksiyondur; yalnızca sunucu
## çalıştırır. Bir düşmanın durumu, etkinin bittiği tick ile tutulur
## (`burn_until`, `chill_until`); süresi dolan etki kendiliğinden kalkar.


## Etkinin bittiği tick: yeni vuruş süreyi yeniler, üst üste eklemez.
static func refresh(_until: int, tick: int, duration: int) -> int:
	return tick + duration


static func is_active(until: int, tick: int) -> bool:
	return tick < until


## Bu tick'te yanma hasarı verilmeli mi? Yanma başladıktan sonra her
## BURN_INTERVAL_TICKS'te bir vurur; ilk vuruş bir aralık sonra, son vuruş
## yanmanın bittiği tick'tedir (toplam BURN_TICKS / BURN_INTERVAL_TICKS vuruş).
static func burn_ticks_now(burn_start: int, burn_until: int, tick: int) -> bool:
	if tick > burn_until or tick <= burn_start:
		return false
	return (tick - burn_start) % Balance.BURN_INTERVAL_TICKS == 0


## Üşüyen düşmanın hız çarpanı.
static func speed_scale(chill_until: int, tick: int, chill_factor: float) -> float:
	return chill_factor if is_active(chill_until, tick) else 1.0


## Eşitlenen bit maskesi (görsel için).
static func flags(burn_until: int, chill_until: int, tick: int) -> int:
	var result := 0
	if is_active(burn_until, tick):
		result |= Element.FLAG_BURNING
	if is_active(chill_until, tick):
		result |= Element.FLAG_CHILLED
	return result
