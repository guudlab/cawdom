class_name PathNodeButton
extends BaseButton
## Av Yolu'nda tek bir nokta: büyük, yuvarlak, şeker görünüşlü düğme. Görünüşü
## noktanın türünden (av, sandık, boss) ve durumundan (geçildi, sıradaki,
## kilitli, ödül hazır, açıldı) gelir; durumu harita ekranı verir. Kendisi hiçbir
## kuralı değiştirmez, yalnızca `chosen` yayar.
##
## Çizim `_draw` ile yapılır ve yalnızca durum değişince yenilenir. Sıradaki
## noktadaki nabız halkası ve hazır sandığın sallanması tween'dir; ekran kapanınca
## durur. "Efektleri azalt" açıksa nabız ve sallanma oynamaz.

signal chosen(index: int)

const GREEN: Color = Color("4cc46a")
const GREEN_DARK: Color = Color("2f9a4c")
const LOCK: Color = Color("b8b1cb")
const LOCK_DARK: Color = Color("8c85a4")
const BOSS: Color = Color("d2476f")
const BOSS_DARK: Color = Color("8f2a4d")
const CLAIMED: Color = Color("cfc4a6")
const CLAIMED_DARK: Color = Color("a99c7b")
## Yüzün kalınlığı (alttaki koyu dudak) ve mürekkep çizgisi.
const LIP: float = 9.0
const OUTLINE: float = 5.0

## Çizimde kullanılan dokular. `_draw` dokuyu yalnızca RID ile kaydeder; başka
## bir yerde tutulmayan doku silinirse ekranda beyaz kare kalır. O yüzden burada tutulur.
static var _textures: Dictionary = {}

var index: int = 0
var kind: int = HuntPath.Kind.HUNT
var state: int = HuntPath.State.LOCKED
var diameter: float = HuntMapLayout.SIZE_HUNT

var _portrait: UiPortrait
var _pulse: Control
var _rays: SunRays
var _tag: PanelContainer
var _tag_label: Label
var _loops: Array[Tween] = []
var _pop: Tween


func _init(node_index: int = 0) -> void:
	index = node_index
	kind = HuntPath.kind(index)
	name = "PathNode%d" % (index + 1)
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	pressed.connect(func() -> void:
		pop()
		chosen.emit(index))
	PressFeel.attach(self, &"ui_tap", 0.94)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

	if kind == HuntPath.Kind.CHEST:
		_rays = SunRays.new(Color(1.0, 0.92, 0.55, 0.3), 120.0)
		_rays.name = "Rays"
		_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rays.show_behind_parent = true
		add_child(_rays)
	_pulse = Control.new()
	_pulse.name = "Pulse"
	_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse.show_behind_parent = true
	_pulse.visible = false
	_pulse.draw.connect(_draw_pulse)
	add_child(_pulse)
	if kind == HuntPath.Kind.BOSS:
		_portrait = UiPortrait.new(HuntMapLayout.SIZE_BOSS - 34.0, Ui.INK, 0.5, Color("3b2350"))
		_portrait.set_texture(Ui.portrait(HuntChapters.text(HuntPath.chapter_of(index), "boss_portrait",
				"boss_bramble_king")))
		_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_portrait)
		_tag = Ui.panel(Ui.padded(Ui.dark_box(16.0, 0.92), 14, 3, 14, 4))
		_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag_label = Ui.text(HuntPath.title(index), 19, Color.WHITE, true)
		_tag.add_child(_tag_label)
		add_child(_tag)
		_tag.resized.connect(_place_children)


## Durumu verir ve yeniden çizer. `current`: sıradaki av (büyük çizilir).
func set_state(new_state: int) -> void:
	state = new_state
	diameter = HuntMapLayout.node_size(kind, state == HuntPath.State.CURRENT)
	var outer := diameter + 60.0
	custom_minimum_size = Vector2(outer, outer)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	if _portrait != null:
		_portrait.set_gray(state == HuntPath.State.LOCKED)
		_portrait.modulate = Color(1, 1, 1, 0.75) if state == HuntPath.State.LOCKED else Color.WHITE
	if _rays != null:
		_rays.visible = state == HuntPath.State.REWARD
	_place_children()
	_restart_loops()
	queue_redraw()


## Merkezi verilen yere koyar.
func place(center: Vector2) -> void:
	position = center - size * 0.5


func center() -> Vector2:
	return position + size * 0.5


## Dokunuşta hafif büyüyüp geri gelir.
func pop(amount: float = 1.12) -> void:
	if LocalProfile.reduce_effects:
		return
	if _pop != null:
		_pop.kill()
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE * amount, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pop.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Döngüdeki animasyonları durdurur (ekran kapanınca).
func stop_loops() -> void:
	for tween in _loops:
		tween.kill()
	_loops.clear()
	_pulse.visible = false
	_pulse.scale = Vector2.ONE
	if _portrait != null:
		_portrait.position.y = _portrait_top()


func _restart_loops() -> void:
	stop_loops()
	if not is_visible_in_tree() or LocalProfile.reduce_effects:
		_pulse.visible = state == HuntPath.State.CURRENT
		_pulse.modulate.a = 0.6
		return
	if state == HuntPath.State.CURRENT:
		# Nabız: halka büyüyerek söner, kısa bir aradan sonra yeniden.
		_pulse.visible = true
		var pulse := create_tween().set_loops()
		pulse.tween_property(_pulse, "scale", Vector2.ONE * 1.28, 1.1).from(Vector2.ONE * 0.96) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		pulse.parallel().tween_property(_pulse, "modulate:a", 0.0, 1.1).from(0.85)
		pulse.tween_interval(0.35)
		_loops.append(pulse)
	elif state == HuntPath.State.REWARD:
		# Hazır sandık: hafifçe zıplar, alınana kadar dikkat çeker.
		var bob := create_tween().set_loops()
		bob.tween_property(self, "rotation", deg_to_rad(-4.0), 0.12)
		bob.tween_property(self, "rotation", deg_to_rad(4.0), 0.12)
		bob.tween_property(self, "rotation", 0.0, 0.1)
		bob.tween_interval(1.4)
		_loops.append(bob)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if is_visible_in_tree():
			_restart_loops()
		else:
			stop_loops()


func _portrait_top() -> float:
	return (size.y - _portrait.size.y) * 0.5 - LIP * 0.5 if _portrait != null else 0.0


func _place_children() -> void:
	_pulse.size = size
	_pulse.pivot_offset = size * 0.5
	if _rays != null:
		_rays.size = size
		_rays.radius = diameter * 1.05
	if _portrait != null:
		_portrait.position = Vector2((size.x - _portrait.size.x) * 0.5, _portrait_top())
	if _tag != null:
		_tag.position = Vector2((size.x - _tag.size.x) * 0.5, size.y * 0.5 + diameter * 0.5 + 2.0)


# --- Çizim ---

func _colors() -> Array:
	match state:
		HuntPath.State.COMPLETED:
			return [Color("ffcf4a"), Ui.GOLD_DARK] if kind == HuntPath.Kind.BOSS else [GREEN, GREEN_DARK]
		HuntPath.State.CURRENT:
			return [BOSS, BOSS_DARK] if kind == HuntPath.Kind.BOSS else [Ui.GOLD_LIGHT, Ui.GOLD_DARK]
		HuntPath.State.REWARD:
			return [Ui.GOLD_LIGHT, Ui.GOLD_DARK]
		HuntPath.State.CLAIMED:
			return [CLAIMED, CLAIMED_DARK]
	return [LOCK, LOCK_DARK]


func _draw() -> void:
	var c := size * 0.5 - Vector2(0.0, LIP * 0.5)
	var r := diameter * 0.5
	var colors: Array = _colors()
	var face: Color = colors[0]
	var lip: Color = colors[1]
	if is_pressed() or get_draw_mode() == DRAW_PRESSED:
		face = face.darkened(0.06)
	# Yerde gölge.
	_ellipse(c + Vector2(0.0, r + LIP - 2.0), Vector2(r * 0.95, r * 0.28), Color(Ui.INK, 0.28))
	if kind == HuntPath.Kind.BOSS:
		_draw_spikes(c, r, state)
	# Kalınlık (alt dudak), çizgi ve yüz.
	draw_circle(c + Vector2(0.0, LIP), r + OUTLINE, Ui.INK)
	draw_circle(c, r + OUTLINE, Ui.INK)
	draw_circle(c + Vector2(0.0, LIP), r, lip)
	draw_circle(c, r, face)
	# Üstte parlama: yüzün üst yarısında açık bir hilal.
	draw_circle(c + Vector2(0.0, -r * 0.08), r * 0.86, face.lightened(0.16))
	draw_circle(c + Vector2(0.0, r * 0.06), r * 0.82, face)
	_ellipse(c + Vector2(-r * 0.36, -r * 0.5), Vector2(r * 0.22, r * 0.11), Color(1, 1, 1, 0.55))
	if kind == HuntPath.Kind.BOSS:
		if state == HuntPath.State.COMPLETED:
			_badge(c + Vector2(r * 0.72, -r * 0.68), "check", GREEN)
		elif state == HuntPath.State.LOCKED:
			_badge(c + Vector2(r * 0.72, -r * 0.68), "lock", LOCK_DARK)
		return
	match kind:
		HuntPath.Kind.CHEST:
			var chest := str(HuntPath.node(index).get("chest", "gold"))
			var texture := _texture("chest_" + chest, func() -> Texture2D: return RewardArt.chest_texture(chest))
			if state == HuntPath.State.CLAIMED:
				texture = _texture("chest_open", func() -> Texture2D:
					return load("res://assets/ui/rewards/reward_chest_open.png") as Texture2D)
			var side := r * 1.5
			var tint := Color(0.55, 0.52, 0.62, 0.9) if state == HuntPath.State.LOCKED else Color.WHITE
			if texture != null:
				draw_texture_rect(texture, Rect2(c - Vector2(side, side) * 0.5 + Vector2(0, -2), Vector2(side, side)),
						false, tint)
			if state == HuntPath.State.LOCKED:
				_badge(c + Vector2(r * 0.72, -r * 0.68), "lock", LOCK_DARK)
			elif state == HuntPath.State.CLAIMED:
				_badge(c + Vector2(r * 0.72, -r * 0.68), "check", GREEN)
		_:
			var icon_name := "sword"
			var tint := Color.WHITE
			if state == HuntPath.State.COMPLETED:
				icon_name = "check"
			elif state == HuntPath.State.LOCKED:
				icon_name = "lock"
				tint = Color(Ui.INK, 0.55)
			_icon(c, icon_name, r * 0.95, tint, state != HuntPath.State.LOCKED)
			if state == HuntPath.State.COMPLETED:
				# Tamamlanma ödülü işareti: küçük altın yıldız.
				_star_badge(c + Vector2(r * 0.74, -r * 0.7))


## Boss çerçevesi: yüzün çevresinde taç dişleri.
func _draw_spikes(c: Vector2, r: float, at_state: int) -> void:
	var fill := Ui.GOLD if at_state != HuntPath.State.LOCKED else Color("a39cb8")
	var count := 12
	for i in count:
		var angle := TAU * float(i) / float(count) - PI * 0.5
		var dir := Vector2(cos(angle), sin(angle))
		var side := Vector2(-dir.y, dir.x)
		var base := c + dir * (r - 2.0)
		var tip := c + dir * (r + 22.0)
		var points := PackedVector2Array([base + side * 13.0, tip, base - side * 13.0])
		var outline := PackedVector2Array([base + side * 17.0, tip + dir * 6.0, base - side * 17.0])
		draw_colored_polygon(outline, Ui.INK)
		draw_colored_polygon(points, fill)


func _draw_pulse() -> void:
	var c := _pulse.size * 0.5 - Vector2(0.0, LIP * 0.5)
	var r := diameter * 0.5 + 10.0
	var color := Color("ff6f8e") if kind == HuntPath.Kind.BOSS else Ui.GOLD_LIGHT
	_pulse.draw_arc(c, r, 0.0, TAU, 48, Color(Ui.INK, 0.5), 12.0, true)
	_pulse.draw_arc(c, r, 0.0, TAU, 48, color, 7.0, true)


func _icon(c: Vector2, icon_name: String, side: float, tint: Color, shadow: bool) -> void:
	var texture := _texture(icon_name, func() -> Texture2D: return Ui.icon(icon_name))
	if texture == null:
		return
	var rect := Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side) * 0.9)
	rect.position += Vector2(side * 0.05, side * 0.05)
	if shadow:
		draw_texture_rect(texture, Rect2(rect.position + Vector2(0, 4), rect.size), false, Color(Ui.INK, 0.45))
	draw_texture_rect(texture, rect, false, tint)


func _badge(at: Vector2, icon_name: String, color: Color) -> void:
	draw_circle(at + Vector2(0, 3), 19.0, Ui.INK)
	draw_circle(at, 19.0, Ui.INK)
	draw_circle(at, 15.0, color)
	var texture := _texture(icon_name, func() -> Texture2D: return Ui.icon(icon_name))
	if texture != null:
		draw_texture_rect(texture, Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, Color.WHITE)


func _star_badge(at: Vector2) -> void:
	draw_circle(at + Vector2(0, 3), 17.0, Ui.INK)
	draw_circle(at, 17.0, Ui.INK)
	draw_circle(at, 13.5, Color("fff6dc"))
	var texture := _texture("star_fill", func() -> Texture2D: return Ui.icon("star_fill"))
	if texture != null:
		draw_texture_rect(texture, Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, Ui.GOLD)


func _ellipse(center_at: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		points.append(center_at + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


static func _texture(key: String, make: Callable) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = make.call()
	return _textures[key]


## Sınırlar: dokunma alanı yalnızca daire (kenardaki boşluk sayılmaz).
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= diameter * 0.5 + 14.0
