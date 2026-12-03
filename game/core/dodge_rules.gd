class_name DodgeRules
extends RefCounted
## Kaçınma (dodge) kuralları. Saf fonksiyonlardır; istemci tahmini ve sunucu
## aynı kodu çalıştırır.

## Yeni bir kaçınma başlatılabilir mi?
static func can_start(last_dodge_tick: int, tick: int) -> bool:
	# Saat geri gittiyse (yeni oda) hazır sayılır; bkz. CombatRules.cooldown_ready.
	return tick < last_dodge_tick or tick - last_dodge_tick >= Balance.DODGE_COOLDOWN_TICKS


## Bu tick'te karakter kaçınma hareketinin içinde mi?
static func is_dodging(dodge_tick: int, tick: int) -> bool:
	var elapsed := tick - dodge_tick
	return elapsed >= 0 and elapsed < Balance.DODGE_TICKS


## Bu tick'te karakter hasar almaz mı?
static func is_invulnerable(dodge_tick: int, tick: int) -> bool:
	var elapsed := tick - dodge_tick
	return elapsed >= 0 and elapsed < Balance.DODGE_IFRAME_TICKS


## Kaçınma yönü: girdi varsa girdi yönü, yoksa bakılan yön.
static func direction(input: Vector2, facing: Vector3) -> Vector3:
	var clean := MovementRules.sanitize_input(input)
	if clean.length_squared() < 0.0001:
		return facing
	return Vector3(clean.x, 0.0, clean.y).normalized()
