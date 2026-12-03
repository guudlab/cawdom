class_name SafeAreaMath
extends RefCounted
## Cihazın güvenli alanından (çentik, yuvarlak köşeler, ana ekran çizgisi)
## tasarım tuvalindeki kenar boşluklarını hesaplar. Saf fonksiyondur.

## Bir yan kenardaki boşluk tuval genişliğinin bu oranını aşamaz. Cihaz bozuk
## bir değer bildirirse arayüz ekranın ortasına sıkışmasın diye sınırlanır.
const MAX_SIDE_RATIO: float = 0.12
## Üst ve alt kenar için aynı sınır, tuval yüksekliğine göre.
const MAX_VERTICAL_RATIO: float = 0.1


## `screen` ekranın, `safe` güvenli alanın pikseli; `canvas` tasarım tuvalinin
## boyutudur. Dönen değer tuval biriminde boşluklardır: x sol, y üst, z sağ, w alt.
static func insets(screen: Vector2, safe: Rect2, canvas: Vector2) -> Vector4:
	if screen.x <= 0.0 or screen.y <= 0.0 or safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return Vector4.ZERO
	var scale := Vector2(canvas.x / screen.x, canvas.y / screen.y)
	return clamped(Vector4(
		safe.position.x * scale.x,
		safe.position.y * scale.y,
		(screen.x - safe.end.x) * scale.x,
		(screen.y - safe.end.y) * scale.y), canvas)


## Boşlukları sıfır ile izin verilen en büyük değer arasına çeker.
static func clamped(raw: Vector4, canvas: Vector2) -> Vector4:
	var side := maxf(canvas.x, 0.0) * MAX_SIDE_RATIO
	var vertical := maxf(canvas.y, 0.0) * MAX_VERTICAL_RATIO
	return Vector4(
		clampf(raw.x, 0.0, side),
		clampf(raw.y, 0.0, vertical),
		clampf(raw.z, 0.0, side),
		clampf(raw.w, 0.0, vertical))
