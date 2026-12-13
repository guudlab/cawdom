extends SceneTree
## cover_preview.gd başlatıcısı: oyunu açar, asıl betiği (autoload'lar
## derlemede tanınsın diye) çalışma anında yükler.


func _initialize() -> void:
	(load("res://ui/studio_intro.gd") as Script).set("skip", true)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	root.add_child.call_deferred((load("res://tools/cover_preview.gd") as GDScript).new())
