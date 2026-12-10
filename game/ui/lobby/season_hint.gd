class_name SeasonHint
extends Control
## Lobide Sezon Yolu karosunu gösteren ipucu (Kaan, 2026-12-09): ilk oyunlardan
## sonra alınabilir bir Sezon Yolu ödülü varsa karonun etrafında altın ışık,
## karoya dokunan, aşağı yukarı sallanan bir el ve "Ödüllerin seni bekliyor!"
## balonu. Dokunmayı engellemez. Sezon Yolu bir kez açılınca
## (LocalProfile.season_hint_seen) bir daha gösterilmez.
## El resmi: Microsoft Fluent Emoji "backhand index pointing up", 3D, açık buğday
## ten (MIT), bkz. assets/LICENSES-CC0.md.

const HAND: Texture2D = preload("res://assets/ui/icons/tutorial_hand.png")
const HAND_SIDE: float = 116.0
## Resimde işaret parmağının ucu (resim boyutuna oranla).
const HAND_TIP: Vector2 = Vector2(0.39, 0.07)
const BOB: float = 14.0

var _target: Control
var _ring: Panel
var _hand: Control
var _bubble: PanelContainer
var _tail: Polygon2D
var _time: float = 0.0


func _init(target: Control) -> void:
	name = "SeasonHint"
	_target = target
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Karoların üstünde, bildirim rozetlerinin (5) altında: rozet parlak halkadan net görünür.
	z_index = 4

	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(5)
	style.border_color = Color("ffe27a")
	style.set_corner_radius_all(24)
	style.shadow_color = Color(1.0, 0.85, 0.35, 0.8)
	style.shadow_size = 16
	_ring.add_theme_stylebox_override("panel", style)
	add_child(_ring)

	_bubble = Ui.panel(Ui.padded(Ui.cream_card(18.0), 20, 8, 20, 10))
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Ui.text("Ödüllerin seni bekliyor!\nSezon Yolu'na dokun", 20, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.add_child(label)
	add_child(_bubble)
	_tail = Polygon2D.new()
	_tail.color = Ui.CREAM
	add_child(_tail)

	# El ve gölgesi birlikte sallanır; parmak ucu pivot noktasıdır.
	_hand = Control.new()
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hand)
	for i in 2:
		var hand := TextureRect.new()
		hand.texture = HAND
		hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hand.size = Vector2(HAND_SIDE, HAND_SIDE)
		hand.pivot_offset = HAND_TIP * HAND_SIDE
		# Parmak hafif sol üste, karonun ortasına bakar; el karonun altına sarkar.
		hand.rotation_degrees = -22.0
		hand.position = -hand.pivot_offset + (Vector2(6, 10) if i == 0 else Vector2.ZERO)
		if i == 0:
			hand.modulate = Color(0.1, 0.05, 0.2, 0.35)
		_hand.add_child(hand)


## Alınabilir Sezon Yolu ödülü varken ve ipucu daha önce görülmediyse gösterir.
func refresh(progress: Dictionary) -> void:
	if LocalProfile.season_hint_seen:
		visible = false
		return
	var season := SeasonRules.state_of(progress, LootRules.today_utc())
	visible = SeasonRules.claimable_count(season) > 0


func _process(delta: float) -> void:
	if not visible:
		return
	if LocalProfile.season_hint_seen or _target == null or not _target.is_visible_in_tree():
		visible = false
		return
	_time += delta
	var rect := get_global_transform().affine_inverse() * _target.get_global_rect()
	var hole := rect.grow(6.0)
	_ring.position = hole.position
	_ring.size = hole.size
	var pulse := 0.0 if LocalProfile.reduce_effects else 0.5 + 0.5 * sin(_time * 4.0)
	_ring.modulate.a = 0.65 + 0.35 * pulse
	var tip := Vector2(hole.position.x + hole.size.x * 0.6, hole.position.y + hole.size.y * 0.5)
	var bob := 0.0 if LocalProfile.reduce_effects else absf(sin(_time * 3.2)) * BOB
	_hand.position = tip + Vector2(bob, bob) * 0.7
	_bubble.reset_size()
	# Balon karonun sağ üstünde, boş çimende; kuyruğu ele doğru aşağı bakar.
	_bubble.position = Vector2(hole.end.x + 30.0, hole.position.y - _bubble.size.y - 46.0)
	var edge := _bubble.position + Vector2(36, _bubble.size.y - 4)
	_tail.polygon = PackedVector2Array([edge + Vector2(-12, 0), edge + Vector2(14, 0), edge + Vector2(-16, 20)])
