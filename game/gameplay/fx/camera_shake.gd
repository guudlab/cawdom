class_name CameraShake
extends RefCounted
## Hafif kamera sarsıntısı. Efektler `add()` ile sarsıntı ekler, arena kamerası
## her karede `offset()` ile kaydırmayı alır. Sarsıntı kısa sürede söner.
##
## Yalnızca yerel oyuncuyu ilgilendiren anlarda kullanılır (kendi meteorun,
## dönen darbe, hasar alma); başkasının efekti ekranı sarsmaz. "Efektleri
## azalt" açıkken hiç sarsmaz.

## Sarsıntı 1,0 iken kameranın en fazla kayacağı mesafe (metre).
const MAX_OFFSET: float = 0.22
## Saniyede sönme miktarı.
const DECAY: float = 2.6

static var _trauma: float = 0.0
static var _time: float = 0.0


## 0..1 arası sarsıntı ekler (üst üste binerse 1'de kalır).
static func add(amount: float) -> void:
	if LocalProfile.reduce_effects:
		return
	_trauma = clampf(maxf(_trauma, amount), 0.0, 1.0)


static func reset() -> void:
	_trauma = 0.0


## Bu karenin kamera kaydırması. Sarsıntının karesiyle ölçeklenir: küçük
## sarsıntılar çok hafif, büyükler belirgin olur.
static func offset(delta: float) -> Vector3:
	if _trauma <= 0.0:
		return Vector3.ZERO
	_time += delta
	var strength := _trauma * _trauma * MAX_OFFSET
	_trauma = maxf(0.0, _trauma - DECAY * delta)
	if LocalProfile.reduce_effects:
		_trauma = 0.0
		return Vector3.ZERO
	# Farklı frekanslı sinüsler: rastgele gibi görünür ama titreşmez.
	return Vector3(
		sin(_time * 47.0) + 0.5 * sin(_time * 83.0),
		0.0,
		cos(_time * 53.0) + 0.5 * sin(_time * 71.0)) * (strength / 1.5)
