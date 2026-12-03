class_name Haptics
extends RefCounted
## Dokunsal geri bildirim (titreşim). Yalnızca telefonda ve ayarlardan açıksa
## çalışır; masaüstünde ve ekransız süreçte hiçbir şey yapmaz.
##
## Üç kademe vardır; kademeler arası fark hissedilsin diye hem süre hem şiddet
## değişir.


## Düğmeye dokunma, kaçınma: en hafif tık.
static func tap() -> void:
	_vibrate(10, 0.35)


## Vuruşun isabet etmesi, yetenek, hasar alma.
static func bump() -> void:
	_vibrate(18, 0.65)


## Yere düşme, av sonu: en güçlü.
static func thud() -> void:
	_vibrate(36, 1.0)


static func _vibrate(duration_ms: int, amplitude: float) -> void:
	if not LocalProfile.haptics or not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(duration_ms, amplitude)
