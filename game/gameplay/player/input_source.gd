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
func get_skill() -> bool:
	return false


## Bu girdinin elle nişanı (x, y = dünyada x, z; uzunluk 0-1, menzil oranı).
## Sıfır: otomatik hedefleme. get_attack ve get_skill'den sonra okunur.
func get_aim() -> Vector2:
	return Vector2.ZERO


## Nişan göstergesi (yalnızca görsel): şu an basılı tutulup nişan alınan
## düğme ve nişanı. Ağa gönderilmez.
enum Preview { NONE, ATTACK, SKILL }


func preview_kind() -> int:
	return Preview.NONE


func preview_aim() -> Vector2:
	return Vector2.ZERO
