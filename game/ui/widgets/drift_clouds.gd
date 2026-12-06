class_name DriftClouds
extends Control
## Arka planda yavaşça süzülen bulutlar (Sezon Yolu ve Karga Kulesi gökyüzü).
## Bulutlar kutunun bir ucundan çıkınca öbür ucundan girer. "Efektleri azalt"
## açıksa yerinde durur.

## Her bulut: [resim adı, x oranı (0-1), y oranı (0-1), genişlik (piksel), hız (piksel/sn)].
var _clouds: Array[Dictionary] = []


func _init(layout: Array, alpha: float = 1.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry: Array in layout:
		var image := UiArt.texture(str(entry[0]))
		var width := float(entry[3])
		var rect := UiArt.picture(image, Vector2(width, width * image.get_height() / float(image.get_width())))
		rect.modulate = Color(1, 1, 1, alpha)
		add_child(rect)
		_clouds.append({"rect": rect, "x": float(entry[1]), "y": float(entry[2]), "speed": float(entry[4]), "placed": false})
	resized.connect(_place)


func _place() -> void:
	for cloud in _clouds:
		var rect := cloud["rect"] as TextureRect
		if not cloud["placed"]:
			rect.position.x = float(cloud["x"]) * size.x - rect.size.x * 0.5
			cloud["placed"] = size.x > 0.0
		rect.position.y = float(cloud["y"]) * size.y - rect.size.y * 0.5


func _process(delta: float) -> void:
	if not is_visible_in_tree() or LocalProfile.reduce_effects:
		return
	for cloud in _clouds:
		var rect := cloud["rect"] as TextureRect
		rect.position.x += float(cloud["speed"]) * delta
		if rect.position.x > size.x:
			rect.position.x = -rect.size.x
		elif rect.position.x < -rect.size.x:
			rect.position.x = size.x
