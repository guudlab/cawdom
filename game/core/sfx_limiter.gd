class_name SfxLimiter
extends RefCounted
## Aynı sesin art arda çok sık çalınmasını engeller. Tek darbede üç düşmana
## vurulduğunda üç ses üst üste binip patlamasın, tek ses duyulsun diyedir.
## Saf mantıktır; saati dışarıdan alır.

const NEVER: int = -1000000000

var _last_ms: Dictionary[StringName, int] = {}


## `sound` şimdi çalınabilir mi? Çalınabiliyorsa zamanı kaydeder.
func allow(sound: StringName, now_ms: int, min_gap_ms: int) -> bool:
	var last: int = _last_ms.get(sound, NEVER)
	if now_ms - last < min_gap_ms:
		return false
	_last_ms[sound] = now_ms
	return true
