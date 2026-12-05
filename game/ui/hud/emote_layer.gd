class_name EmoteLayer
extends Control
## Hızlı ifadelerin ve Karga Yoldaş'ın ekrandaki izleri: kahramanın üstünde
## konuşma balonu, yerde nabız gibi atan renkli işaret halkası ve karga altın
## toplayınca "+3 altın" yazısı. Yalnızca görseldir; olayları EmoteServer ve
## CoinDrops bildirir.

const BUBBLE_SECONDS: float = 2.6
const PING_SECONDS: float = 3.0
const COIN_TEXT_SECONDS: float = 1.2

var roster: PlayerRoster

var _bubbles: Dictionary = {}  # slot -> {text, color, age}
var _pings: Array[Dictionary] = []
var _coin_texts: Array[Dictionary] = []
var _font: Font = Ui.font(true, true)
var _bubble_style: StyleBoxFlat = Ui.padded(Ui.box(Color.WHITE, Ui.INK, 18.0, 4.0), 16, 6, 16, 8)
var _coin_style: StyleBoxFlat = Ui.padded(Ui.box(Color("eafbe9"), Ui.INK, 14.0, 3.0), 12, 3, 12, 5)
var _connected: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not _connected and EmoteServer.current != null and CoinDrops.current != null:
		_connected = true
		EmoteServer.current.shown.connect(_on_emote)
		CoinDrops.current.collected.connect(_on_coin)
	for slot: int in _bubbles.keys():
		_bubbles[slot]["age"] += delta
		if _bubbles[slot]["age"] > BUBBLE_SECONDS:
			_bubbles.erase(slot)
	for list: Array[Dictionary] in [_pings, _coin_texts]:
		for entry in list:
			entry["age"] += delta
	_pings = _pings.filter(func(p: Dictionary) -> bool: return p["age"] < PING_SECONDS)
	_coin_texts = _coin_texts.filter(func(p: Dictionary) -> bool: return p["age"] < COIN_TEXT_SECONDS)
	queue_redraw()


func _on_emote(slot: int, emote: int, at: Vector3) -> void:
	_bubbles[slot] = {"text": EmoteServer.TEXTS[emote], "color": EmoteServer.COLORS[emote], "age": 0.0}
	if emote != EmoteServer.Emote.NICE:
		if _pings.size() >= 6:
			_pings.pop_front()
		_pings.append({"at": at, "color": EmoteServer.COLORS[emote], "age": 0.0})
	Sfx.play(&"ui_tap")


func _on_coin(slot: int, _at: Vector3, _gold: int) -> void:
	if roster == null or slot < 0 or slot >= roster.slots.size():
		return
	var local := roster.local_avatar()
	if local == null or local.slot != slot:
		return
	if _coin_texts.size() >= 4:
		_coin_texts.pop_front()
	_coin_texts.append({"slot": slot, "text": "+%d altın" % PetRules.coin_gold(), "age": 0.0})


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or roster == null or not Session.is_active():
		return
	for ping in _pings:
		_draw_ping(camera, ping)
	for slot: int in _bubbles:
		if slot < roster.slots.size() and roster.slots[slot].peer_id != 0:
			var entry: Dictionary = _bubbles[slot]
			_draw_bubble(camera, roster.slots[slot].global_position + Vector3(0, 3.1, 0),
					str(entry["text"]), float(entry["age"]), _bubble_style, 24, Ui.INK)
	for entry in _coin_texts:
		var slot: int = entry["slot"]
		if slot < roster.slots.size():
			var rise := float(entry["age"]) * 0.8
			_draw_bubble(camera, roster.slots[slot].global_position + Vector3(-1.2, 2.2 + rise, 0),
					str(entry["text"]), float(entry["age"]), _coin_style, 19, Ui.INK, COIN_TEXT_SECONDS)


func _draw_bubble(camera: Camera3D, world: Vector3, text: String, age: float, style: StyleBoxFlat,
		font_size: int, color: Color, life: float = BUBBLE_SECONDS) -> void:
	if camera.is_position_behind(world):
		return
	var at := camera.unproject_position(world)
	var pop := clampf(age / 0.14, 0.0, 1.0)
	var fade := clampf((life - age) / 0.3, 0.0, 1.0)
	var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box := Vector2(text_size.x + 32.0, text_size.y + 12.0) * lerpf(0.7, 1.0, pop)
	var rect := Rect2(at - Vector2(box.x * 0.5, box.y + 12.0), box)
	if fade < 1.0:
		var faded := style.duplicate() as StyleBoxFlat
		faded.bg_color.a = fade
		faded.border_color.a = fade
		style = faded
	draw_style_box(style, rect)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -14), at + Vector2(10, -14), at + Vector2(0, -2)]),
			Color(style.bg_color, fade))
	draw_string(_font, Vector2(rect.get_center().x - text_size.x * 0.5, rect.position.y + text_size.y * 0.82 + 4.0),
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, fade * pop))


## Yerdeki işaret: düzleştirilmiş halka, dışa doğru nabız atar.
func _draw_ping(camera: Camera3D, ping: Dictionary) -> void:
	var world: Vector3 = ping["at"] + Vector3(0, 0.05, 0)
	if camera.is_position_behind(world):
		return
	var center := camera.unproject_position(world)
	var edge := camera.unproject_position(world + Vector3(1.0, 0, 0))
	var scale := maxf(center.distance_to(edge), 8.0)
	var age: float = ping["age"]
	var fade := clampf((PING_SECONDS - age) / 0.6, 0.0, 1.0)
	var color: Color = ping["color"]
	draw_set_transform(center, 0.0, Vector2(1.0, 0.62))
	var pulse := fmod(age, 0.9) / 0.9
	draw_arc(Vector2.ZERO, scale * (0.6 + pulse * 0.9), 0.0, TAU, 40, Color(color, fade * (1.0 - pulse)), 5.0, true)
	draw_arc(Vector2.ZERO, scale * 0.7, 0.0, TAU, 40, Color(Ui.INK, fade), 9.0, true)
	draw_arc(Vector2.ZERO, scale * 0.7, 0.0, TAU, 40, Color(color, fade), 5.0, true)
	draw_circle(Vector2.ZERO, scale * 0.22, Color(color, fade * 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ok: işaretin üstünde aşağı bakan üçgen.
	var bob := sin(age * 7.0) * 5.0
	var tip := center + Vector2(0, -scale * 0.4 - 8.0 + bob)
	var tri := PackedVector2Array([tip + Vector2(-13, -22), tip + Vector2(13, -22), tip])
	draw_colored_polygon(tri, Color(color, fade))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(Ui.INK, fade), 3.0, true)
