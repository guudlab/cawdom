class_name HeroOutline
extends RefCounted
## Kahraman modelinin çevresine koyu, ince bir çizgi çizer (ters kabuk,
## material_overlay). Renkli zeminde kahramanın silüeti okunsun diye. Yalnızca
## görseldir; silah değişince yeniden uygulanır.
const OUTLINE: Material = preload("res://assets/shaders/hero_outline.tres")


static func apply(model: Node) -> void:
	if model == null:
		return
	if model is MeshInstance3D:
		(model as MeshInstance3D).material_overlay = OUTLINE
	for child in model.get_children():
		apply(child)
