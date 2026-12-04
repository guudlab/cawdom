class_name FpsMeter
extends RefCounted
## Telefonda performans ölçümü için: son birkaç saniyenin kare hızını tutar,
## ortalamasını ve en düşüğünü verir. Hedef 30 FPS (Faz 2 çıkış ölçütü).
## Yalnızca görseldir; ayarlardaki "Ağ ve FPS göstergeleri" açıkken görünür.

const WINDOW_SECONDS: int = 10
## Bundan uzun süren kare "takılma" sayılır (göz 0,1 saniyelik donmayı fark eder).
const HITCH_SECONDS: float = 0.1

var _samples: Array[float] = []
var _frames: int = 0
var _elapsed: float = 0.0
## Ölçüm başından beri takılma sayısı ve en uzunu (milisaniye).
var hitches: int = 0
var worst_hitch_ms: int = 0


## Her karede çağrılır. Her tam saniyede bir örnek (o saniyedeki kare sayısı)
## kaydeder. Kare takılma sayılacak kadar uzun sürdüyse true döner.
func frame(delta: float) -> bool:
	var hitch := delta > HITCH_SECONDS
	if hitch:
		hitches += 1
		worst_hitch_ms = maxi(worst_hitch_ms, roundi(delta * 1000.0))
	_frames += 1
	_elapsed += delta
	if _elapsed >= 1.0 - 0.0001:
		_samples.append(float(_frames) / _elapsed)
		if _samples.size() > WINDOW_SECONDS:
			_samples.pop_front()
		_frames = 0
		_elapsed = 0.0
	return hitch


func has_data() -> bool:
	return not _samples.is_empty()


func average() -> float:
	if _samples.is_empty():
		return 0.0
	var total := 0.0
	for s in _samples:
		total += s
	return total / float(_samples.size())


func lowest() -> float:
	if _samples.is_empty():
		return 0.0
	var low: float = _samples[0]
	for s in _samples:
		low = minf(low, s)
	return low


func reset() -> void:
	hitches = 0
	worst_hitch_ms = 0
	_samples.clear()
	_frames = 0
	_elapsed = 0.0
