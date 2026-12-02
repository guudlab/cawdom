class_name MovementRules
extends RefCounted
## Hareket kuralları. Sahneye ve motora bağlı durum içermez; aynı girdi her
## zaman aynı sonucu verir. İstemci tahmini ve sunucu simülasyonu bu yüzden
## birebir aynı kodu çalıştırır.

## Bir tick'lik hareketi uygular ve yeni konumu döndürür.
## `input` joystick vektörüdür (x: sağ, y: aşağı/ekranın altı). Uzunluğu 1 ile
## sınırlanır; böylece değiştirilmiş bir istemci daha hızlı koşamaz.
static func step(
	position: Vector3,
	input: Vector2,
	speed: float,
	delta: float,
	half_extent: float
) -> Vector3:
	var direction := sanitize_input(input)
	var next := position + Vector3(direction.x, 0.0, direction.y) * speed * delta
	next.x = clampf(next.x, -half_extent, half_extent)
	next.z = clampf(next.z, -half_extent, half_extent)
	next.y = 0.0
	# Haritadaki engeller (kaya, ağaç, kulübe) içinden geçilemez.
	return ArenaMap.resolve(next, Balance.PLAYER_RADIUS)


## Girdiyi güvenli hale getirir: geçersiz sayıları sıfırlar, uzunluğu 1 ile
## sınırlar.
static func sanitize_input(input: Vector2) -> Vector2:
	if not input.is_finite():
		return Vector2.ZERO
	return input.limit_length(1.0)


## Karakterin baktığı yön. Girdi yoksa mevcut yön korunur.
static func facing(current: Vector3, input: Vector2) -> Vector3:
	var direction := sanitize_input(input)
	if direction.length_squared() < 0.0001:
		return current
	return Vector3(direction.x, 0.0, direction.y).normalized()
