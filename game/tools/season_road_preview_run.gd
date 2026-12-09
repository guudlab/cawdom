extends SceneTree
## season_road_preview.gd başlatıcısı (autoload'lar derlemede tanınsın diye
## asıl betik çalışma anında yüklenir).


func _initialize() -> void:
	root.add_child.call_deferred((load("res://tools/season_road_preview.gd") as GDScript).new())
