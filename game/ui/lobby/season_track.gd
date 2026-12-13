class_name SeasonTrack
extends Control
## Sezon Yolu'nun ödül yolu ("Sahne Vitrini", Kaan'ın seçimi 2026-12-13).
## Yandan kayan tek bir şerit:
##   - üstte Kraliyet sırası: ödül resimleri, kilitliyse küçük kilit,
##   - ortada ışık rayı (season_rail.gdshader): ilerlemeye kadar dolu, içinden
##     altın ışık akar; her basamakta numaralı bir ışık düğümü,
##   - altta ücretsiz sıra: ödül resmi kendi renginde bir ışık havuzunun
##     üstünde durur; alınabilirse hafifçe zıplar, yıldız kıvılcımları çıkar ve
##     altında yeşil "Al" belirir; alınmışsa soluk durur ve yeşil tik taşır.
## Kutu ve kart yoktur; derinliği ışık, gölge ve hareket verir. Efektleri azalt
## açıkken zıplama, kıvılcım ve akış durur, yalnızca durum renkleri kalır.

signal tier_pressed(track: String, tier: int)

## Basamaklar arası piksel.
const STEP: float = 196.0
## İlk basamağın soldan uzaklığı (sıra etiketlerine yer kalsın).
const START: float = 120.0
const FREE_SIDE: float = 96.0
const BIG_SIDE: float = 112.0
const ROYAL_SIDE: float = 78.0
const STAR: Texture2D = preload("res://assets/ui/icons/star_fill.svg")
const LOCK: Texture2D = preload("res://assets/ui/icons/lock_badge.svg")
const RAIL_SHADER: Shader = preload("res://ui/lobby/season_rail.gdshader")
const ICON_SHADER: Shader = preload("res://ui/lobby/season_icon.gdshader")
const OPEN_SECONDS: float = 0.9

var _state: Dictionary = {}
var _reached: int = 0
var _count: int = 0
var _scroll: ScrollContainer
var _strip: Control
var _rail: ColorRect
var _labels: Array[Control] = []
var _free: Dictionary = {}
var _royal: Dictionary = {}
var _progress: float = 0.0
var _reveal: float = 99999.0
var _time: float = 0.0
var _opened_at: float = -1.0
var _fill: Tween


func _init() -> void:
	name = "SeasonTrack"
	clip_contents = true
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_scroll)
	_strip = Control.new()
	_strip.name = "Strip"
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_strip)
	_rail = ColorRect.new()
	_rail.name = "Rail"
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = RAIL_SHADER
	_rail.material = material
	_strip.add_child(_rail)
	for entry: Array in [["RoyalLabel", "KRALİYET"], ["FreeLabel", "ÜCRETSİZ"]]:
		var chip := PageSkin.pill(null, entry[1], 17, 34.0)
		chip.name = entry[0]
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(chip)
		_labels.append(chip)
	resized.connect(_relayout)


## Basamakları gösterir. `state`: SeasonRules.state_of; `reached`: ulaşılan basamak.
func show_state(state: Dictionary, reached: int) -> void:
	_state = state
	var grew := reached > _reached and _count > 0
	var old := _reached
	_reached = reached
	if _count != SeasonRules.tier_count():
		_count = SeasonRules.tier_count()
		_build()
	_relayout()
	var target := _progress_x()
	if grew and is_visible_in_tree() and not LocalProfile.reduce_effects:
		# Yeni basamağa ulaşıldı: ray dolar, yeni düğüm ışıkla açılır.
		_progress = _tier_x(old)
		if _fill != null:
			_fill.kill()
		_fill = create_tween()
		_fill.tween_property(self, "_progress", target, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		for tier in range(old + 1, reached + 1):
			_fill.tween_callback(_flare.bind(tier))
	else:
		_progress = target
	_restyle()


## Sayfa açılınca: ray soldan çizilir, ödüller sırayla belirir.
func play_open() -> void:
	if LocalProfile.reduce_effects:
		_reveal = 99999.0
		return
	_opened_at = _time
	_reveal = 0.0
	for tier: int in _free:
		((_free[tier] as Dictionary)["holder"] as Control).scale = Vector2.ZERO
		((_royal[tier] as Dictionary)["holder"] as Control).scale = Vector2.ZERO
		(_free[tier] as Dictionary)["popped"] = false


## Kaydırmayı bu basamak ekranın solundan ikinci sıraya gelecek şekilde ayarlar.
func scroll_to_tier(tier: int, animate: bool = false) -> void:
	var target := int(maxf(0.0, _tier_x(tier) - STEP * 1.3))
	if animate and not LocalProfile.reduce_effects:
		create_tween().tween_property(_scroll, "scroll_horizontal", target, 0.4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_scroll.scroll_horizontal = target


## Ödül alınırken: resim sıkışır, parlar, ışık halkası ve yıldızlar saçılır.
## Döner: ödül resminin ortası (küresel), uçan simgeler oradan çıkar.
func celebrate(track: String, tier: int) -> Vector2:
	var node: Dictionary = (_free if track == "free" else _royal).get(tier, {})
	if node.is_empty():
		return get_global_rect().get_center()
	var icon := node["icon"] as TextureRect
	var center := icon.get_global_rect().get_center()
	Haptics.bump()
	if LocalProfile.reduce_effects:
		return center
	var holder := node["holder"] as Control
	var tint: Color = node["tint"]
	var material := icon.material as ShaderMaterial
	node["busy"] = true
	var take := node.get("take") as Control
	if take != null:
		take.visible = false
	var rest := icon.position
	var tween := icon.create_tween()
	tween.tween_property(icon, "scale", Vector2(1.22, 0.8), 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_burst(holder, icon.position + icon.size * 0.5, tint, 190.0)
		_spray(holder, icon.position + icon.size * 0.5, tint.lerp(Color.WHITE, 0.5), 28, 360.0))
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter("flash", v), 0.0, 1.0, 0.07)
	tween.parallel().tween_property(icon, "scale", Vector2(1.35, 1.35), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(icon, "position:y", rest.y - 34.0, 0.26).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter("flash", v), 1.0, 0.0, 0.22)
	tween.tween_callback(func() -> void:
		icon.position = rest
		node["busy"] = false
		_restyle())
	return center


## Kraliyet sırasında soldan sağa geçen parıltı (Kraliyet Yolu açılınca).
func shimmer() -> void:
	if LocalProfile.reduce_effects:
		return
	var index := 0
	for tier: int in _royal:
		var material := ((_royal[tier] as Dictionary)["icon"] as CanvasItem).material as ShaderMaterial
		var tween := create_tween()
		tween.tween_interval(0.05 * index)
		tween.tween_method(func(v: float) -> void: material.set_shader_parameter("shine", v), -0.4, 1.8, 0.55)
		index += 1


## Basamağın ücretsiz ödül resminin ortası (küresel; ipucu eli için).
func reward_global_position(tier: int) -> Vector2:
	var node: Dictionary = _free.get(tier, {})
	if node.is_empty():
		return get_global_rect().get_center()
	return (node["holder"] as Control).get_global_transform() * Vector2.ZERO


# --- Kurulum --------------------------------------------------------------------

func _tier_x(tier: int) -> float:
	return START + float(maxi(tier, 1) - 1) * STEP


## Rayın dolu kısmının ucu: ulaşılan basamak ile bir sonraki arasında YP oranı.
func _progress_x() -> float:
	if _reached <= 0:
		return START - 60.0 + 60.0 * _step_ratio()
	if _reached >= _count:
		return _tier_x(_count) + 40.0
	return _tier_x(_reached) + STEP * _step_ratio()


func _step_ratio() -> float:
	var step := SeasonRules.tier_progress(int(_state.get("points", 0)))
	return clampf(float(step[0]) / float(maxi(step[1], 1)), 0.0, 1.0)


func _rows() -> Array[float]:
	# [Kraliyet sırası, ray, ücretsiz sıra] dikey konumları.
	var rail_y := size.y * 0.5
	return [maxf(size.y * 0.2, 58.0), rail_y, rail_y + maxf(size.y * 0.25, 84.0)]


func _build() -> void:
	for dictionary: Dictionary in [_free, _royal]:
		for tier: int in dictionary:
			((dictionary[tier] as Dictionary)["holder"] as Node).queue_free()
			var knot: Variant = (dictionary[tier] as Dictionary).get("knot")
			if knot != null:
				(knot as Node).queue_free()
		dictionary.clear()
	for tier in range(1, _count + 1):
		_royal[tier] = _royal_node(tier)
		_free[tier] = _free_node(tier)


func _relayout() -> void:
	if _count == 0 or size.y <= 0.0:
		return
	var rows := _rows()
	_strip.custom_minimum_size = Vector2(_tier_x(_count) + STEP, size.y)
	_rail.size = Vector2(_tier_x(_count) + STEP, 60.0)
	_rail.position = Vector2(0.0, rows[1] - 30.0)
	(_rail.material as ShaderMaterial).set_shader_parameter("rail_size", _rail.size)
	for tier in range(1, _count + 1):
		var free: Dictionary = _free[tier]
		(free["holder"] as Control).position = Vector2(_tier_x(tier), rows[2])
		(free["knot"] as Control).position = Vector2(_tier_x(tier), rows[1])
		((_royal[tier] as Dictionary)["holder"] as Control).position = Vector2(_tier_x(tier), rows[0])
	_labels[0].position = Vector2(8.0, maxf(rows[0] - 66.0, 0.0))
	_labels[1].position = Vector2(8.0, rows[1] + 24.0)


func _free_node(tier: int) -> Dictionary:
	var reward := SeasonRules.reward(tier, "free")
	var texture := RewardArt.texture(reward)
	var tint := ShopFx.tint_of(texture, Color("ffd36b"))
	var holder := Control.new()
	holder.name = "Free%d" % tier
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(holder)
	var node := {"holder": holder, "tier": tier, "tint": tint, "track": "free"}
	var pool := ShopFx.glow(tint.lerp(Color.WHITE, 0.25))
	pool.size = Vector2(170, 170)
	pool.position = Vector2(-85, -85)
	holder.add_child(pool)
	node["pool"] = pool
	var shadow := ShopFx.glow(Color(0.15, 0.03, 0.12, 0.45))
	shadow.size = Vector2(110, 26)
	shadow.position = Vector2(-55, 40)
	holder.add_child(shadow)
	var kind := str(reward.get("type", ""))
	var big := kind == "costume" or (kind == "chest" and str(reward.get("chest", "")) != "wood")
	if big:
		var rays := SunRays.new(Color(1.0, 0.95, 0.75, 0.25), 120.0)
		holder.add_child(rays)
		node["rays"] = rays
	node["icon"] = _reward_button(holder, texture, BIG_SIDE if big else FREE_SIDE, "free", tier)
	var amount := PageSkin.text(RewardArt.short_label(reward), 22)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.size = Vector2(170, 30)
	amount.position = Vector2(-85, 46)
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(amount)
	node["amount"] = amount
	var take := Ui.button("Al", ButtonSkin.Role.POSITIVE, 26, &"ui_confirm")
	take.name = "Take"
	take.custom_minimum_size = Vector2(120, 54)
	take.size = take.custom_minimum_size
	take.pivot_offset = take.size * 0.5
	take.position = Vector2(-60, 44)
	take.mouse_filter = Control.MOUSE_FILTER_PASS
	take.pressed.connect(func() -> void: tier_pressed.emit("free", tier))
	holder.add_child(take)
	node["take"] = take
	var check := _check()
	check.position = Vector2(30, 26)
	holder.add_child(check)
	node["check"] = check
	node["sparkle"] = _sparkles(holder, 56.0)
	# Raydaki numaralı ışık düğümü.
	var knot := Control.new()
	knot.name = "Knot%d" % tier
	knot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(knot)
	var knot_glow := ShopFx.glow(Color(1.0, 0.9, 0.55))
	knot_glow.size = Vector2(74, 74)
	knot_glow.position = Vector2(-37, -37)
	knot.add_child(knot_glow)
	var number := PageSkin.text(str(tier), 24)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.size = Vector2(60, 40)
	number.position = Vector2(-30, -21)
	knot.add_child(number)
	node["knot"] = knot
	node["knot_glow"] = knot_glow
	return node


func _royal_node(tier: int) -> Dictionary:
	var reward := SeasonRules.reward(tier, "royal")
	var texture := RewardArt.texture(reward)
	var holder := Control.new()
	holder.name = "Royal%d" % tier
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(holder)
	var node := {"holder": holder, "tier": tier, "track": "royal",
		"tint": ShopFx.tint_of(texture, Color("ffd36b"))}
	var halo := ShopFx.glow(Color(1.0, 0.85, 0.45))
	halo.size = Vector2(130, 130)
	halo.position = Vector2(-65, -65)
	holder.add_child(halo)
	node["pool"] = halo
	node["icon"] = _reward_button(holder, texture, ROYAL_SIDE, "royal", tier)
	var lock := TextureRect.new()
	lock.texture = LOCK
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.size = Vector2(34, 34)
	lock.pivot_offset = lock.size * 0.5
	lock.rotation_degrees = 14.0
	lock.position = Vector2(16, -46)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(lock)
	node["lock"] = lock
	var amount := PageSkin.text(RewardArt.short_label(reward), 18, PageSkin.TEXT_SOFT)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.size = Vector2(150, 24)
	amount.position = Vector2(-75, 36)
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(amount)
	node["amount"] = amount
	var take := Ui.button("Al", ButtonSkin.Role.POSITIVE, 20, &"ui_confirm")
	take.name = "Take"
	take.custom_minimum_size = Vector2(96, 44)
	take.size = take.custom_minimum_size
	take.pivot_offset = take.size * 0.5
	take.position = Vector2(-48, 32)
	take.mouse_filter = Control.MOUSE_FILTER_PASS
	take.pressed.connect(func() -> void: tier_pressed.emit("royal", tier))
	holder.add_child(take)
	node["take"] = take
	var check := _check()
	check.scale = Vector2.ONE * 0.8
	check.position = Vector2(26, 22)
	holder.add_child(check)
	node["check"] = check
	node["sparkle"] = _sparkles(holder, 44.0)
	return node


## Ödül resmini taşıyan düz düğme (dokununca `tier_pressed`). Resmi döner.
func _reward_button(holder: Control, texture: Texture2D, side: float, track: String, tier: int) -> TextureRect:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	var touch := maxf(side, Ui.TOUCH_MIN)
	button.size = Vector2(touch, touch)
	button.position = -button.size * 0.5
	button.pressed.connect(func() -> void: tier_pressed.emit(track, tier))
	holder.add_child(button)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(side, side)
	icon.pivot_offset = icon.size * 0.5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = ICON_SHADER
	icon.material = material
	holder.add_child(icon)
	holder.move_child(button, holder.get_child_count() - 1)
	return icon


func _check() -> Control:
	var check := Control.new()
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := ShopFx.glow(Color("4fe07a"))
	disc.size = Vector2(66, 66)
	disc.position = Vector2(-33, -33)
	check.add_child(disc)
	var tick := Ui.icon_rect("check", 32.0, Color.WHITE)
	tick.position = Vector2(-16, -16)
	check.add_child(tick)
	return check


func _sparkles(holder: Control, radius: float) -> CPUParticles2D:
	var made := CPUParticles2D.new()
	made.texture = STAR
	made.amount = 10
	made.lifetime = 1.6
	made.preprocess = 1.6
	made.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	made.emission_sphere_radius = radius
	made.direction = Vector2(0, -1)
	made.spread = 20.0
	made.gravity = Vector2.ZERO
	made.initial_velocity_min = 16.0
	made.initial_velocity_max = 40.0
	made.scale_amount_min = 0.1
	made.scale_amount_max = 0.22
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	made.scale_amount_curve = curve
	made.color = Color(1.0, 0.97, 0.8)
	made.emitting = false
	holder.add_child(made)
	return made


# --- Durum ve hareket -------------------------------------------------------------

func _status(track: String, tier: int) -> String:
	if (_state.get("claimed_" + track, []) as Array).has(tier):
		return "claimed"
	if SeasonRules.can_claim(_state, tier, track):
		return "ready"
	return "locked"


func _restyle() -> void:
	var royal_open := bool(_state.get("royal", false))
	for tier: int in _free:
		_style(_free[tier], _status("free", tier), true)
		var royal: Dictionary = _royal[tier]
		_style(royal, _status("royal", tier), royal_open)
		(royal["lock"] as CanvasItem).visible = not royal_open
		var knot := (_free[tier] as Dictionary)["knot_glow"] as CanvasItem
		knot.modulate = Color.WHITE if tier <= _reached else Color(0.6, 0.45, 0.7, 0.45)


func _style(node: Dictionary, status: String, open: bool) -> void:
	node["status"] = status
	var icon := node["icon"] as TextureRect
	var claimed := status == "claimed"
	var ready := status == "ready"
	var royal := str(node["track"]) == "royal"
	var material := icon.material as ShaderMaterial
	material.set_shader_parameter("gray", 0.6 if claimed else (0.25 if royal and not open else (0.0 if ready else 0.15)))
	icon.modulate.a = 0.6 if claimed else 1.0
	(node["pool"] as CanvasItem).modulate.a = 1.0 if ready else (0.15 if claimed else (0.35 if royal else 0.4))
	(node["take"] as Control).visible = ready and not node.get("busy", false)
	(node["amount"] as Control).visible = not ready and not claimed
	(node["check"] as Control).visible = claimed
	(node["sparkle"] as CPUParticles2D).emitting = ready and not LocalProfile.reduce_effects
	if node.has("rays"):
		(node["rays"] as CanvasItem).visible = not claimed and not LocalProfile.reduce_effects


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _count == 0:
		return
	_time += delta
	var calm := LocalProfile.reduce_effects
	var material := _rail.material as ShaderMaterial
	material.set_shader_parameter("progress_x", _progress)
	material.set_shader_parameter("flow_speed", 0.0 if calm else 140.0)
	if _opened_at >= 0.0:
		var t := clampf((_time - _opened_at - 0.1) / OPEN_SECONDS, 0.0, 1.0)
		_reveal = _scroll.scroll_horizontal + (1.0 - pow(1.0 - t, 3.0)) * (size.x + 120.0)
		if t >= 1.0:
			_opened_at = -1.0
			_reveal = 99999.0
	material.set_shader_parameter("reveal_x", _reveal)
	var view_left := float(_scroll.scroll_horizontal) - STEP
	var view_right := view_left + size.x + STEP * 2.0
	for tier: int in _free:
		var x := _tier_x(tier)
		var free: Dictionary = _free[tier]
		var royal: Dictionary = _royal[tier]
		if not free.get("popped", true) and _reveal > x - 30.0:
			free["popped"] = true
			_pop(free["holder"], 0.0)
			_pop(royal["holder"], 0.06)
		if x < view_left or x > view_right:
			continue
		_animate(free, tier, calm, 7.0)
		_animate(royal, tier, calm, 4.0)


## Alınabilir ödül zıplar ve nefes alır; diğerleri yavaşça süzülür.
func _animate(node: Dictionary, tier: int, calm: bool, lift: float) -> void:
	if node.get("busy", false):
		return
	var icon := node["icon"] as TextureRect
	var status := str(node.get("status", "locked"))
	var rest := -icon.size * 0.5
	if calm or status == "claimed":
		icon.position = rest
		icon.scale = Vector2.ONE * (0.7 if status == "claimed" else 1.0)
		return
	var ready := status == "ready"
	icon.position = rest + Vector2(0.0, sin(_time * 2.2 + tier * 1.1) * (lift if ready else lift * 0.45))
	icon.scale = Vector2.ONE * (1.0 + 0.05 * sin(_time * 5.0) if ready else 0.92)


func _flare(tier: int) -> void:
	var node: Dictionary = _free.get(tier, {})
	if node.is_empty():
		return
	var holder := node["holder"] as Control
	_burst(holder, Vector2.ZERO, node["tint"], 160.0)
	_spray(holder, Vector2.ZERO, (node["tint"] as Color).lerp(Color.WHITE, 0.6), 16, 240.0)
	var take := node["take"] as Control
	take.scale = Vector2.ZERO
	take.create_tween().tween_property(take, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop(holder: Control, delay: float) -> void:
	var tween := holder.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(holder, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _burst(parent: Control, at: Vector2, color: Color, reach: float) -> void:
	var burst := RewardBurst.new(color, reach)
	burst.size = Vector2(reach * 2.0, reach * 2.0)
	burst.position = at - burst.size * 0.5
	parent.add_child(burst)
	burst.play()
	get_tree().create_timer(RewardBurst.SECONDS + 0.1).timeout.connect(burst.queue_free)


func _spray(parent: Control, at: Vector2, color: Color, count: int, speed: float) -> void:
	var made := CPUParticles2D.new()
	made.texture = STAR
	made.one_shot = true
	made.explosiveness = 0.95
	made.amount = count
	made.lifetime = 0.9
	made.position = at
	made.spread = 180.0
	made.gravity = Vector2(0, 260)
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.damping_min = 80.0
	made.damping_max = 160.0
	made.scale_amount_min = 0.12
	made.scale_amount_max = 0.3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	made.scale_amount_curve = fade
	made.angular_velocity_min = -220.0
	made.angular_velocity_max = 220.0
	made.color = color
	parent.add_child(made)
	made.emitting = true
	made.finished.connect(made.queue_free)
