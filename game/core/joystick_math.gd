class_name JoystickMath
extends RefCounted
## Sanal joystick hesabı. Saf fonksiyondur; arayüzden bağımsız test edilir.

## Parmağın joystick merkezine göre konumundan hareket vektörü üretir.
## Ölü bölgenin (dead zone) içinde sıfır döner; dışında 0-1 arasında yumuşak
## artar, yarıçapın ötesinde 1'de kalır.
static func vector(center: Vector2, touch: Vector2, radius: float, dead_zone: float) -> Vector2:
	if radius <= 0.0:
		return Vector2.ZERO
	var offset := touch - center
	var distance := offset.length()
	var dead := clampf(dead_zone, 0.0, 0.95) * radius
	if distance <= dead:
		return Vector2.ZERO
	var strength := clampf((distance - dead) / (radius - dead), 0.0, 1.0)
	return offset / distance * strength


## Basılı tutulan saldırı ya da güç düğmesinden kaydırarak nişan. Parmak
## düğme merkezinden `dead_distance` pikselden az uzaklaştıysa sıfır döner
## (otomatik hedefleme). Uzaklaştıysa yönü parmağın yönü, uzunluğu
## uzaklık / `max_distance` olur (en fazla 1): büyü ve meteor bu oranda menzile
## yakın düşer. Yön ekran düzleminde (x sağ, y aşağı).
static func aim(center: Vector2, touch: Vector2, dead_distance: float, max_distance: float) -> Vector2:
	var offset := touch - center
	if offset.length() <= maxf(dead_distance, 0.0) or max_distance <= 0.0:
		return Vector2.ZERO
	return (offset / max_distance).limit_length(1.0)


## Joystick topuzunun çizileceği nokta: parmağı izler ama yarıçapı aşmaz.
static func knob_position(center: Vector2, touch: Vector2, radius: float) -> Vector2:
	return center + (touch - center).limit_length(radius)
