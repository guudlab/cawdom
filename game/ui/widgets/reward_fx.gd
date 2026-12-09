class_name RewardFx
extends RefCounted
## Ödül anları için ortak küçük efektler. Büyük açılış ekranı ChestOpening'dir;
## bunlar onun dışındaki anlık toplamalar içindir (ör. krallıkta kaynak toplama).


## `count` ikon `from`dan (küresel) eğri çizerek `to`ya (küresel) uçar. Her ikon
## varınca hafif titreşim ve para sesi; sonuncusu varınca `target` zıplar.
## Efektleri azalt açıksa uçuş olmaz, yalnızca bir titreşim ve ses çalar.
static func fly_icons(layer: Control, texture: Texture2D, from: Vector2, to: Vector2,
		count: int = 6, target: Control = null) -> void:
	Haptics.bump()
	if LocalProfile.reduce_effects or texture == null or layer == null:
		Sfx.play(&"coin")
		return
	var side := 44.0
	for i in count:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(side, side)
		icon.pivot_offset = icon.size * 0.5
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.z_index = 50
		layer.add_child(icon)
		var start := from + Vector2(randf_range(-36.0, 36.0), randf_range(-26.0, 18.0)) - icon.size * 0.5
		var end := to - icon.size * 0.5
		var lift := Vector2(randf_range(-90.0, 90.0), -randf_range(80.0, 150.0))
		icon.global_position = from - icon.size * 0.5
		icon.scale = Vector2(0.2, 0.2)
		var tween := icon.create_tween()
		tween.tween_interval(0.05 * i)
		# Önce balondan dışa saçılır, sonra eğriyle sayaca süzülür.
		tween.tween_property(icon, "global_position", start, 0.16).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(icon, "scale", Vector2(1.15, 1.15), 0.16).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(t: float) -> void:
			var a := start.lerp(start + lift, t)
			var b := (start + lift).lerp(end, t)
			icon.global_position = a.lerp(b, t), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "scale", Vector2(0.7, 0.7), 0.5)
		var last := i == count - 1
		tween.tween_callback(func() -> void:
			Sfx.play(&"coin", -4.0)
			if i % 2 == 0 or last:
				Haptics.tap()
			if last and target != null and is_instance_valid(target):
				punch(target)
			icon.queue_free())


## Kontrol kısa bir an büyüyüp yerine oturur (sayaç güncellendi hissi).
static func punch(control: Control, amount: float = 0.22) -> void:
	if LocalProfile.reduce_effects or control == null:
		return
	control.pivot_offset = control.size * 0.5
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE * (1.0 + amount), 0.08)
	tween.tween_property(control, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
