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
	for source in _sources:
		if source.get_attack():
			return true
	return false


func get_dodge() -> bool:
	for source in _sources:
		if source.get_dodge():
			return true
	return false


func get_skill() -> bool:
	for source in _sources:
		if source.get_skill():
			return true
	return false
