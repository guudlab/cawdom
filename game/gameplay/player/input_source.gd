class_name InputSource
extends RefCounted
## Girdi kaynağı arayüzü. Klavye, dokunmatik joystick (Faz 1) ve test botu
## aynı arayüzü uygular; PlayerInput hangisinin kullanıldığını bilmez.

## Joystick vektörü (x: sağ, y: ekranın altı). Uzunluk en fazla 1.
func get_movement() -> Vector2:
	return Vector2.ZERO


## Saldırı düğmesi basılı mı?
func get_attack() -> bool:
	return false


## Kaçınma düğmesi basılı mı?
func get_dodge() -> bool:
	return false


## Yetenek düğmesi basılı mı?
## Elle nişan yönü (x, y = dünyada x, z). Sıfır: otomatik hedefleme.
func get_aim() -> Vector2:
	return Vector2.ZERO


func get_skill() -> bool:
	return false
