class_name ChestOpening
extends Control
## Sandık açılışı (ve Sezon Yolu'ndan tek ödül alınca gösterilen kart). Sandık
## sallanır, kartlar arka yüzleriyle dizilir; her dokunuş sıradaki kartı
## çevirir. "Hepsini aç" hepsini çevirir; hepsi açılınca "Tamam" kapatır.
##
## Ödülü göstermeden önce kayıt yazılmıştır (TestSave/backend); bu ekran
## yalnızca gösterir.

signal closed()

const CARD_SIZE: Vector2 = Vector2(180, 228)
const CARD_GAP: int = 18
const FLIP_SECONDS: float = 0.22
const CHEST_SIZE: float = 200.0

var _title: Label
var _hint: Label
var _rays: SunRays
var _chest: TextureRect
var _row: HBoxContainer
var _all_button: Button
var _done_button: Button
var _cards: Array[Dictionary] = []
var _shown: Array[Control] = []
var _revealed: int = 0


func _init() -> void:
	name = "ChestOpening"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(Ui.NIGHT, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_rays = SunRays.new(Color(1.0, 0.92, 0.6, 0.22), 520.0)
	_rays.count = 16
	_rays.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rays.offset_top = 150.0
	_rays.offset_bottom = 300.0
	add_child(_rays)

	var column := Ui.vbox(6)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 20.0
	column.offset_bottom = -24.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = Ui.text("", 52, Color.WHITE, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_title, 10)
	column.add_child(_title)
	var hint_box := Ui.panel(Ui.padded(Ui.dark_box(20.0, 0.9), 18, 4, 18, 6))
	hint_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(hint_box)
	_hint = Ui.text("", 20, Color.WHITE)
	hint_box.add_child(_hint)
	_chest = TextureRect.new()
	_chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest.custom_minimum_size = Vector2(CHEST_SIZE, CHEST_SIZE * 0.78)
	_chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest.pivot_offset = Vector2(CHEST_SIZE * 0.5, CHEST_SIZE * 0.7)
	column.add_child(_chest)
	_row = Ui.hbox(CARD_GAP)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_row)

	var buttons := Ui.hbox(16)
	buttons.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	buttons.offset_right = -40.0
	buttons.offset_bottom = -24.0
	add_child(buttons)
	_all_button = Ui.button("Hepsini aç", ButtonSkin.Role.QUIET, 24)
	_all_button.name = "RevealAll"
	_all_button.custom_minimum_size = Vector2(190, Ui.TOUCH_MIN)
	_all_button.pressed.connect(_reveal_all)
	buttons.add_child(_all_button)
	_done_button = Ui.button("Tamam", ButtonSkin.Role.POSITIVE, 28)
	_done_button.name = "Done"
	_done_button.custom_minimum_size = Vector2(190, Ui.TOUCH_MIN)
	_done_button.pressed.connect(close)
	buttons.add_child(_done_button)


## `chest_id` boşsa sandık çizilmez (tek ödül).
func show_cards(title: String, chest_id: String, cards: Array) -> void:
	_cards.clear()
	for card: Variant in cards:
		if card is Dictionary:
			_cards.append(card)
	_title.text = title
	_chest.visible = chest_id != ""
	if chest_id != "":
		_chest.texture = RewardArt.chest_texture(chest_id)
	for child in _row.get_children():
		child.queue_free()
	_shown.clear()
	_revealed = 0
	for card in _cards:
		var back := _card_back()
		_row.add_child(back)
		_shown.append(back)
	visible = true
	_update_buttons()
	if chest_id != "" and not LocalProfile.reduce_effects:
		var shake := create_tween()
		for i in 4:
			shake.tween_property(_chest, "rotation", 0.08 * (1 if i % 2 == 0 else -1), 0.07)
		shake.tween_property(_chest, "rotation", 0.0, 0.07)
	Sfx.play(&"ui_open")
	# Tek kart doğrudan açılır.
	if _cards.size() == 1:
		_reveal_next()


func close() -> void:
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func revealed_count() -> int:
	return _revealed


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _revealed < _cards.size():
			_reveal_next()
		accept_event()


func _reveal_all() -> void:
	while _revealed < _cards.size():
		_reveal_next()


func _reveal_next() -> void:
	if _revealed >= _cards.size():
		return
	var index := _revealed
	_revealed += 1
	Sfx.play(&"coin")
	var back := _shown[index]
	var front := _card_front(_cards[index])
	front.pivot_offset = CARD_SIZE * 0.5
	back.pivot_offset = CARD_SIZE * 0.5
	if LocalProfile.reduce_effects:
		_swap(index, front)
	else:
		var tween := create_tween()
		tween.tween_property(back, "scale:x", 0.0, FLIP_SECONDS * 0.5)
		tween.tween_callback(func() -> void:
			_swap(index, front)
			front.scale.x = 0.0)
		tween.tween_property(front, "scale:x", 1.0, FLIP_SECONDS * 0.5)
	_update_buttons()


func _swap(index: int, front: Control) -> void:
	var back := _shown[index]
	_row.add_child(front)
	_row.move_child(front, back.get_index())
	back.queue_free()
	_shown[index] = front


func _update_buttons() -> void:
	var left := _cards.size() - _revealed
	_all_button.visible = left > 1
	_done_button.visible = left == 0
	if left > 0:
		_hint.text = "%d ödülün %d'i açıldı · dokun, sıradakini aç" % [_cards.size(), _revealed]
	else:
		_hint.text = "%d ödül hesabına eklendi" % _cards.size()


func _card_back() -> Control:
	var box := Ui.box(Color("6a8ff0"), Ui.INK, 22.0, 6.0)
	box.bg_color = Color("7a7ff0")
	box.shadow_color = Ui.INK
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, 8)
	var card := Ui.panel(box)
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var star := Ui.icon_rect("star", 86.0)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_child(star)
	return card


func _card_front(card: Dictionary) -> Control:
	var rarity := RewardArt.rarity(card)
	var colors: Array = ItemIcons.TILE_COLORS.get(rarity, ItemIcons.TILE_COLORS["common"])
	var box := Ui.box(Color("fff8e8"), Ui.INK, 22.0, 6.0)
	box.shadow_color = Ui.INK
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, 8)
	if rarity != "common":
		box.border_color = (colors[1] as Color).darkened(0.25)
	var panel := Ui.panel(Ui.padded(box, 8, 12, 8, 10))
	panel.custom_minimum_size = CARD_SIZE
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := Ui.vbox(4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	var texts := RewardArt.card_text(card)
	var pill := Ui.panel(Ui.padded(Ui.box(colors[1], Ui.INK, 10.0, 3.0), 10, 0, 10, 2))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill_text := Ui.text(texts[0], 17, Color.WHITE, true)
	Ui.outline(pill_text, 4)
	pill.add_child(pill_text)
	column.add_child(pill)
	var picture := RewardArt.picture(card, 112.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var detail := Ui.text(texts[1], 19 if texts[1].length() > 14 else 24, Ui.INK, true)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(CARD_SIZE.x - 16, 0)
	column.add_child(detail)
	return panel

