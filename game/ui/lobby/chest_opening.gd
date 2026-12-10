class_name ChestOpening
extends Control
## Oyundaki bütün ödül açılışlarının ortak ekranı (Sezon Yolu, görevler, günün
## sandığı, kule, günlük av, kupa yolu...). Akış:
##   1. Sandık yukarıdan düşer, yere çarpıp ezilir (hafif titreşim).
##   2. Oyuncu sandığa ya da ekrana dokundukça sandık sarsılır; her dokunuş
##      öncekinden sert (titreşim de güçlenir). 3. dokunuşta sandık patlar.
##   3. Patlama: beyaz flaş, ışık halkası, sandık açılır (güçlü titreşim).
##   4. Kartlar sandıktan uçup arka yüzleriyle dizilir.
##   5. Her dokunuş sıradaki kartı çevirir: nadirlik renginde ışık halkası,
##      kartın üstünden çapraz parıltı geçer, titreşim nadirliğe göre güçlenir.
## "Hepsini aç" kalanları sırayla çevirir; hepsi açılınca "Tamam" belirir.
## Tek ödülde sandık yoktur: kart ortada belirir ve kendiliğinden döner.
## "Efektleri azalt" açıksa hareketler atlanır, titreşim kalır.
##
## Ödülü göstermeden önce kayıt yazılmıştır (TestSave/backend); bu ekran
## yalnızca gösterir.

signal closed()
## Açılış sırasında sandığa dokunuldu (yalnızca içeride kullanılır).
signal _chest_tapped()

const CARD_SIZE: Vector2 = Vector2(180, 228)
const CARD_GAP: int = 18
const FLIP_SECONDS: float = 0.22
const CHEST_SIZE: float = 200.0
const CHEST_AREA: float = 170.0
## Sandık açılmak için bu kadar dokunuş bekler.
const TAPS_TO_OPEN: int = 3
const SWEEP_SHADER: Shader = preload("res://ui/widgets/card_sweep.gdshader")
## Nadirliğe göre ışık rengi.
const GLOW: Dictionary = {
	"common": Color(1.0, 0.93, 0.72),
	"rare": Color(0.45, 0.8, 1.0),
	"epic": Color(0.78, 0.5, 1.0),
	"legendary": Color(1.0, 0.78, 0.25),
}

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
var _flash: ColorRect
var _chest_burst: RewardBurst
var _dim: ColorRect
## Açılış sürerken (düşüş, sarsıntı, patlama) dokunuş kart çevirmez.
var _busy: bool = false
var _run: int = 0
var _rays_home_y: float = 0.0
var _taps: int = 0
var _waiting_taps: bool = false
var _shake: Tween
var _wobble: Tween


func _init() -> void:
	name = "ChestOpening"
	# Pencereler (UiModal) z_index 10 ile çizilir; sandık açılışı onların
	# üstünde durmalı, yoksa açık pencerenin arkasında kalır ve dokunuşları
	# pencere yutar (Canavar Defteri ödülünde ekran donmuş gibi kalıyordu).
	z_index = UiModal.Z_INDEX + 10
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(Ui.NIGHT, 0.86)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_rays = SunRays.new(Color(1.0, 0.92, 0.6, 0.22), 520.0)
	_rays.count = 16
	_rays.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rays.offset_top = 150.0
	_rays.offset_bottom = 300.0
	add_child(_rays)
	_rays_home_y = _rays.position.y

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
	# Sandık kabın içinde serbestçe hareket eder (düşüş, sarsıntı).
	var chest_holder := Control.new()
	chest_holder.name = "ChestHolder"
	chest_holder.custom_minimum_size = Vector2(CHEST_SIZE, CHEST_AREA)
	chest_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chest_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(chest_holder)
	_chest_burst = RewardBurst.new(GLOW["legendary"], 260.0)
	_chest_burst.position = Vector2(0.0, 0.0)
	_chest_burst.size = Vector2(CHEST_SIZE, CHEST_AREA)
	chest_holder.add_child(_chest_burst)
	_chest = TextureRect.new()
	_chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest.size = Vector2(CHEST_SIZE, CHEST_AREA)
	_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest.pivot_offset = Vector2(CHEST_SIZE * 0.5, CHEST_AREA * 0.85)
	chest_holder.add_child(_chest)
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
	_done_button = Ui.button("Tamam", ButtonSkin.Role.PRIMARY, 28)
	_done_button.name = "Done"
	_done_button.custom_minimum_size = Vector2(190, Ui.TOUCH_MIN)
	_done_button.pressed.connect(close)
	buttons.add_child(_done_button)

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.9, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


## `chest_id` boşsa sandık çizilmez (tek ödül).
func show_cards(title: String, chest_id: String, cards: Array) -> void:
	_run += 1
	_cards.clear()
	for card: Variant in cards:
		if card is Dictionary:
			_cards.append(card)
	_title.text = title
	var has_chest := chest_id != ""
	_chest.get_parent().visible = has_chest
	if has_chest:
		_chest.texture = RewardArt.chest_texture(chest_id)
		_chest_burst.color = GLOW.get(RewardArt.rarity({"type": "chest", "chest": chest_id}), GLOW["common"])
	for child in _row.get_children():
		child.queue_free()
	_shown.clear()
	_revealed = 0
	for card in _cards:
		var slot := Control.new()
		slot.custom_minimum_size = CARD_SIZE
		slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var burst := RewardBurst.new(GLOW.get(RewardArt.rarity(card), GLOW["common"]), 170.0)
		burst.name = "Burst"
		burst.size = CARD_SIZE
		slot.add_child(burst)
		var back := _card_back()
		back.size = CARD_SIZE
		back.pivot_offset = CARD_SIZE * 0.5
		slot.add_child(back)
		_row.add_child(slot)
		_shown.append(back)
	visible = true
	_update_buttons()
	Sfx.play(&"ui_open")
	if LocalProfile.reduce_effects:
		_dim.modulate.a = 1.0
		Haptics.bump()
		if _cards.size() == 1:
			_reveal_next()
		return
	_busy = true
	_all_button.visible = false
	_rays.position.y = _rays_home_y
	_play_intro(has_chest, _run)


func _play_intro(has_chest: bool, run: int) -> void:
	# Kartlar önce gizli; sandık patlayınca uçarak gelir.
	for back in _shown:
		back.modulate.a = 0.0
	_dim.modulate.a = 0.0
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(0.4, 0.4)
	_title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_dim, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(_title, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(_title, "scale", Vector2.ONE, 0.42) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if has_chest:
		await _chest_sequence(run)
		if run != _run:
			return
	else:
		await get_tree().create_timer(0.15).timeout
		if run != _run:
			return
	_deal_cards(has_chest)
	# Işık sandığın yerinden kartların arkasına kayar.
	var rays_target := _row.get_global_rect().get_center().y - _rays.get_global_rect().size.y * 0.5
	var slide := create_tween()
	slide.tween_property(_rays, "global_position:y", rays_target, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Kartlar uçarken dokunmak çevirmeye başlayabilir.
	_busy = false
	_update_buttons()
	await get_tree().create_timer(0.09 * _cards.size() + 0.3).timeout
	if run != _run:
		return
	if _cards.size() == 1 and _revealed == 0:
		_reveal_next()


## Düşüş, dokunuşla sarsıntılar ve patlama. Bitince döner.
func _chest_sequence(run: int) -> void:
	_taps = 0
	_update_tap_hint()
	_chest.position = Vector2(0.0, -420.0)
	_chest.scale = Vector2.ONE
	_chest.rotation = 0.0
	_chest.modulate = Color.WHITE
	var fall := create_tween()
	fall.tween_property(_chest, "position:y", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		Haptics.tap()
		Sfx.play(&"chest_land"))
	fall.tween_property(_chest, "scale", Vector2(1.22, 0.78), 0.07)
	fall.tween_property(_chest, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await fall.finished
	if run != _run:
		return
	# Oyuncu sandığa (ya da ekranın herhangi bir yerine) dokundukça sandık
	# sarsılır; her dokunuş öncekinden sert. TAPS_TO_OPEN'inci dokunuşta patlar.
	_taps = 0
	_waiting_taps = true
	_update_tap_hint()
	_start_idle_wobble()
	while _taps < TAPS_TO_OPEN:
		await _chest_tapped
		if run != _run:
			return
	_waiting_taps = false
	if _shake != null and _shake.is_valid():
		await _shake.finished
		if run != _run:
			return
	# Patlama.
	Haptics.thud()
	Sfx.play(&"chest_burst")
	_chest_burst.play()
	_flash.color.a = 0.5
	var flash := create_tween()
	flash.tween_property(_flash, "color:a", 0.0, 0.28)
	_rays.scale = Vector2(0.2, 0.2)
	_rays.modulate.a = 0.0
	var pop := create_tween()
	# Sandık ışığa dönüşüp kaybolur; kartlar o ışıktan çıkar.
	pop.tween_property(_chest, "scale", Vector2(1.35, 1.35), 0.12).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(_chest, "modulate", Color(3.0, 3.0, 3.0, 1.0), 0.12)
	pop.parallel().tween_property(_rays, "modulate:a", 1.0, 0.2)
	pop.parallel().tween_property(_rays, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_chest, "scale", Vector2(1.7, 1.7), 0.22).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(_chest, "modulate", Color(3.0, 3.0, 3.0, 0.0), 0.22)
	await get_tree().create_timer(0.1).timeout


## Kartlar sandığın ağzından (sandık yoksa ortadan) uçup yerlerine konar.
func _deal_cards(from_chest: bool) -> void:
	for index in _shown.size():
		var back := _shown[index]
		var slot := back.get_parent() as Control
		var start := Vector2.ZERO
		if from_chest:
			var chest_center := _chest.get_global_rect().get_center()
			start = chest_center - slot.global_position - CARD_SIZE * 0.5
		back.position = start
		back.scale = Vector2(0.25, 0.25)
		back.rotation = randf_range(-0.6, 0.6)
		var delay := 0.09 * index
		var fly := create_tween()
		back.set_meta("fly", fly)
		fly.tween_interval(delay)
		fly.tween_callback(func() -> void:
			Sfx.play(&"card_flip", -6.0)
			if index % 2 == 0:
				Haptics.tap())
		fly.tween_property(back, "modulate:a", 1.0, 0.08)
		fly.parallel().tween_property(back, "position", Vector2.ZERO, 0.34) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(back, "scale", Vector2.ONE, 0.34) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(back, "rotation", 0.0, 0.3)
		if not from_chest:
			back.position = Vector2.ZERO


## Bir dokunuş: sandık sarsılır, titreşim ve ses her seferinde güçlenir.
func _tap_chest() -> void:
	if _taps >= TAPS_TO_OPEN:
		return
	_taps += 1
	if _wobble != null and _wobble.is_valid():
		_wobble.kill()
	if _shake != null and _shake.is_valid():
		_shake.kill()
	var power := float(_taps) / float(TAPS_TO_OPEN)
	_chest.rotation = 0.0
	_shake = create_tween()
	_shake.tween_property(_chest, "scale", Vector2.ONE * (1.0 + 0.09 * power), 0.06)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		_shake.tween_property(_chest, "rotation", (0.05 + 0.1 * power) * side, 0.04)
	_shake.tween_property(_chest, "rotation", 0.0, 0.05)
	if _taps < TAPS_TO_OPEN:
		# Biraz şişkin kalır: her dokunuşta sandık "dolup taşmaya" yaklaşır.
		_shake.tween_property(_chest, "scale", Vector2.ONE * (1.0 + 0.04 * power), 0.12)
		_shake.tween_callback(_start_idle_wobble)
	if _taps == TAPS_TO_OPEN:
		Haptics.bump()
	else:
		Haptics.tap()
	Sfx.play(&"chest_shake", -4.0 + 2.0 * float(_taps - 1))
	_update_tap_hint()
	_chest_tapped.emit()


## Dokunuş beklerken sandık ara ara hafifçe kıpırdar ("beni aç").
func _start_idle_wobble() -> void:
	if not _waiting_taps or LocalProfile.reduce_effects:
		return
	if _wobble != null and _wobble.is_valid():
		_wobble.kill()
	_wobble = create_tween().set_loops()
	_wobble.tween_interval(0.9)
	_wobble.tween_property(_chest, "rotation", 0.06, 0.06)
	_wobble.tween_property(_chest, "rotation", -0.06, 0.08)
	_wobble.tween_property(_chest, "rotation", 0.0, 0.06)


func _update_tap_hint() -> void:
	var left := TAPS_TO_OPEN - _taps
	if left > 0:
		_hint.text = "Sandığa dokun, aç! · %d" % left
	else:
		_hint.text = "Açılıyor..."


func close() -> void:
	_run += 1
	_busy = false
	_waiting_taps = false
	# Dokunuş bekleyen açılış varsa uyandır; _run değiştiği için kendini bitirir.
	_chest_tapped.emit()
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func revealed_count() -> int:
	return _revealed


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _waiting_taps:
			_tap_chest()
		elif not _busy and _revealed < _cards.size():
			_reveal_next()
		accept_event()


func _reveal_all() -> void:
	if _busy:
		return
	var run := _run
	while _revealed < _cards.size():
		_reveal_next()
		await get_tree().create_timer(0.16).timeout
		if run != _run:
			return


func _reveal_next() -> void:
	if _revealed >= _cards.size():
		return
	var index := _revealed
	_revealed += 1
	var card := _cards[index]
	var rarity := RewardArt.rarity(card)
	Sfx.play(&"card_flip")
	Sfx.play(&"reward_shine" if rarity == "epic" or rarity == "legendary" else &"coin")
	Haptics.reward(rarity)
	var back := _shown[index]
	if back.has_meta("fly"):
		# Daha uçarken dokunulduysa uçuşu bitir.
		(back.get_meta("fly") as Tween).kill()
		back.position = Vector2.ZERO
		back.rotation = 0.0
		back.scale = Vector2.ONE
		back.modulate.a = 1.0
	var slot := back.get_parent() as Control
	var front := _card_front(card)
	front.size = CARD_SIZE
	front.pivot_offset = CARD_SIZE * 0.5
	if rarity == "epic" or rarity == "legendary":
		var rays := SunRays.new(Color(GLOW[rarity], 0.32), 170.0)
		rays.count = 12
		rays.size = CARD_SIZE
		slot.add_child(rays)
		slot.move_child(rays, 0)
	var sweep := _sweep_overlay()
	front.add_child(sweep)
	if LocalProfile.reduce_effects:
		_swap(index, front)
		_update_buttons()
		return
	var tween := create_tween()
	tween.tween_property(back, "scale", Vector2(0.0, 1.08), FLIP_SECONDS * 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_swap(index, front)
		front.scale = Vector2(0.0, 1.08)
		(slot.get_node("Burst") as RewardBurst).play())
	tween.tween_property(front, "scale", Vector2(1.14, 1.14), FLIP_SECONDS * 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(front, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_sweep.bind(sweep, rarity))
	if str(card.get("type", "")) == "gold":
		_count_up(front, int(card.get("amount", 0)))
	_update_buttons()


func _swap(index: int, front: Control) -> void:
	var back := _shown[index]
	back.get_parent().add_child(front)
	back.queue_free()
	_shown[index] = front


## Kartın üstüne binen parıltı katmanı (bkz. card_sweep.gdshader).
func _sweep_overlay() -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "Sweep"
	overlay.color = Color.WHITE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SWEEP_SHADER
	material.set_shader_parameter("card_size", CARD_SIZE)
	material.set_shader_parameter("progress", 0.0)
	overlay.material = material
	return overlay


## Parıltı bir kez geçer; destansı ve efsanevide birkaç saniyede bir tekrar eder.
func _sweep(overlay: ColorRect, rarity: String) -> void:
	if not is_instance_valid(overlay):
		return
	var material := overlay.material as ShaderMaterial
	var tween := overlay.create_tween()
	if rarity == "epic" or rarity == "legendary":
		tween.set_loops()
	tween.tween_method(func(value: float) -> void:
		material.set_shader_parameter("progress", value), 0.0, 1.0, 0.6).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(2.2)


## Altın kartındaki "+N" sayısı sıfırdan sayarak gelir.
func _count_up(front: Control, amount: int) -> void:
	var label := front.find_child("Detail", true, false) as Label
	if label == null or amount <= 0:
		return
	var tween := label.create_tween()
	tween.tween_method(func(value: float) -> void:
		label.text = "+" + Ui.number(int(value)), 0.0, float(amount), 0.55).set_ease(Tween.EASE_OUT)


func _update_buttons() -> void:
	var left := _cards.size() - _revealed
	_all_button.visible = left > 1 and not _busy
	var was_done := _done_button.visible
	_done_button.visible = left == 0
	if left == 0 and not was_done and not LocalProfile.reduce_effects:
		_done_button.pivot_offset = _done_button.custom_minimum_size * 0.5
		_done_button.scale = Vector2(0.3, 0.3)
		var pop := create_tween()
		pop.tween_interval(0.35)
		pop.tween_property(_done_button, "scale", Vector2.ONE, 0.3) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	detail.name = "Detail"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(CARD_SIZE.x - 16, 0)
	column.add_child(detail)
	return panel

