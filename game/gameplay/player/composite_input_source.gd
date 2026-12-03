class_name CompositeInputSource
extends InputSource
## Birden fazla girdi kaynağını birleştirir (ör. klavye + dokunmatik). Hareket
## vektörleri toplanır ve 1 ile sınırlanır; saldırı herhangi biri basılıysa
## basılıdır.

var _sources: Array[InputSource] = []


func _init(sources: Array[InputSource]) -> void:
	_sources = sources


func get_movement() -> Vector2:
	var total := Vector2.ZERO
	for source in _sources:
		total += source.get_movement()
	return total.limit_length(1.0)


func get_attack() -> bool:
	# Hepsi okunur: dokunmatik kaynak atışı okununca tüketir.
	var any := false
	for source in _sources:
		any = source.get_attack() or any
	return any


func get_dodge() -> bool:
	for source in _sources:
		if source.get_dodge():
			return true
	return false


func get_skill() -> bool:
	# Hepsi okunur: dokunmatik kaynak atışı okununca tüketir.
	var any := false
	for source in _sources:
		any = source.get_skill() or any
	return any


## İlk sıfır olmayan nişan. get_attack/get_skill'den sonra okunmalıdır
## (dokunmatik kaynak nişanı atışla birlikte verir).
func get_aim() -> Vector2:
	for source in _sources:
		var aim := source.get_aim()
		if aim != Vector2.ZERO:
			return aim
	return Vector2.ZERO


func preview_kind() -> int:
	for source in _sources:
		var kind := source.preview_kind()
		if kind != Preview.NONE:
			return kind
	return Preview.NONE


func preview_aim() -> Vector2:
	for source in _sources:
		if source.preview_kind() != Preview.NONE:
			return source.preview_aim()
	return Vector2.ZERO
