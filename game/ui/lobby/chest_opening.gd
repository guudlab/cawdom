class_name ChestOpening
extends Control
## Oyundaki bütün ödül açılışlarının ortak ekranı (Sezon Yolu, görevler, günün
## sandığı, kule, günlük av, kupa yolu...). Sahne görünüşü: mor ışıklı sahne,
## dış çizgisiz kartlar, beyaz ön yüz; nadirliği ışık ve renkli çerçeve anlatır.
## Akış ("Tek Sahne"):
##   1. Sandık yukarıdan düşer, yere çarpıp ezilir (hafif titreşim).
##   2. Oyuncu sandığa ya da ekrana dokundukça sandık sarsılır; her dokunuş
##      öncekinden sert. 3. dokunuşta sandık patlar (flaş, halka, yıldızlar).
##   3. Kartlar sandığın ışığından tek tek sahnenin ortasına büyük gelir. Arka
##      yüzün kenar ışığı nadirliği önceden sezdirir.
##   4. Dokunuş kartı çevirir: patlama, yıldız serpintisi, nadir ve üstünde ışık
##      sütunu, destansı/efsanevide önce titreme ve hüzmeler, efsanevide altın
##      flaş ve sahne sarsıntısı. Titreşim nadirliğe göre güçlenir.
##   5. Kart biraz bekler, küçülüp alttaki sıraya oturur; sıradaki kart gelir.
## "Hepsini aç" kalanları hızlıca açar; hepsi açılınca "Tamam" belirir.
## Tek ödülde sandık yoktur: kart ortada belirir, kendiliğinden döner ve kalır.
## "Efektleri azalt" açıksa kartlar doğrudan sırada açılır, titreşim kalır.
##
## Ödülü göstermeden önce kayıt yazılmıştır (TestSave/backend); bu ekran
## yalnızca gösterir.

signal closed()
## Açılış sırasında sandığa dokunuldu (yalnızca içeride kullanılır).
signal _chest_tapped()

const CARD_SIZE: Vector2 = Vector2(200, 260)
## Ortadaki kartın büyüklüğü.
const BIG: float = 1.3
const ROW_GAP: float = 22.0
const ROW_SCALE: float = 0.56
const FLIP_SECONDS: float = 0.34
const CHEST_SIZE: float = 220.0
## Sandık açılmak için bu kadar dokunuş bekler.
const TAPS_TO_OPEN: int = 3
const SWEEP_SHADER: Shader = preload("res://ui/widgets/card_sweep.gdshader")
const BEAM_SHADER: Shader = preload("res://ui/lobby/reward_beam.gdshader")
const HALO_SHADER: Shader = preload("res://ui/lobby/card_halo.gdshader")
const STAR: Texture2D = preload("res://assets/ui/icons/star_fill.svg")
## Kart arkasındaki Cawdom simgesi (taçlı kuzgun maskesi).
const SYMBOL: Texture2D = preload("res://assets/ui/icons/cawdom_symbol.svg")
const RADIUS: float = 18.0
## Ön yüzdeki nadirlik çerçevesinin kalınlığı.
const BORDER: float = 6.0
## Ön yüzün renkli üst bölümü (üstten ve yanlardan WINDOW_INSET içeride).
const WINDOW_INSET: float = 16.0
## Renkli bölümün üst köşeleri (içeride kaldığı için kartınkinden küçük).
const WINDOW_HEIGHT: float = 142.0
const WINDOW_RADIUS: float = 12.0
## Kartın altındaki yumuşak gölge.
const SHADOW: Color = Color(0.06, 0.02, 0.18, 0.55)
## Kartın arka yüzü (koyu mor plaka).
const BACK: Array = [Color("6a4be0"), Color("3d2499"), Color("231360")]
## Kartın ön yüzü: beyaz.
const FRONT: Array = [Color("ffffff"), Color("f3f1fa"), Color("d6d1e6")]
## Sahnenin ışığı (ortadan kenara).
const STAGE: Array = [Color("5a3aa8"), Color("2a1860"), Color("0e0824")]
## Nadirliğe göre ışık rengi.
const GLOW: Dictionary = {
	"common": Color(1.0, 0.93, 0.72),
	"rare": Color(0.45, 0.8, 1.0),
	"epic": Color(0.78, 0.5, 1.0),
	"legendary": Color(1.0, 0.78, 0.25),
}

enum Phase { IDLE, ARRIVING, WAITING, FLIPPING, HOLDING }

var _title: Label
var _hint: Label
var _backdrop: Control
var _rays: SunRays
var _stage: Control
var _chest_holder: Control
var _chest: TextureRect
var _chest_burst: RewardBurst
var _all_button: Button
var _done_button: Button
var _flash: ColorRect
var _rewards: Array[Dictionary] = []
## Her ödülün kartı: holder, face, back, front, aura, beam, rays, hint, picture, detail.
var _cards: Array[Dictionary] = []
var _revealed: int = 0
var _current: int = -1
var _phase: Phase = Phase.IDLE
## Açılış sürerken (düşüş, sarsıntı, patlama) dokunuş kart çevirmez.
var _busy: bool = false
## "Hepsini aç": gelen kart kendiliğinden döner, bekleme kısalır.
var _fast: bool = false
## Kart gelirken dokunulduysa gelince hemen döner.
var _flip_on_arrive: bool = false
## Hepsi açıldı, kartlar ortada özet sırası oldu.
var _gathered: bool = false
var _run: int = 0
var _taps: int = 0
var _waiting_taps: bool = false
var _shake: Tween
var _wobble: Tween
var _stage_shake: float = 0.0
var _time: float = 0.0
var _dot: Texture2D


func _init() -> void:
	name = "ChestOpening"
	# Pencereler (UiModal) z_index 10 ile çizilir; sandık açılışı onların
	# üstünde durmalı, yoksa açık pencerenin arkasında kalır ve dokunuşları
	# pencere yutar (Canavar Defteri ödülünde ekran donmuş gibi kalıyordu).
	z_index = UiModal.Z_INDEX + 10
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

	_backdrop = Control.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray(STAGE)
	var light := GradientTexture2D.new()
	light.gradient = gradient
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.45)
	light.fill_to = Vector2(1.1, 1.1)
	var back := TextureRect.new()
	back.texture = light
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(back)
	_rays = SunRays.new(Color(1, 0.95, 0.85, 0.045), 760.0)
	_rays.count = 18
	_rays.glow = 0.0
	_rays.spin = 0.015
	_backdrop.add_child(_rays)
	var motes := CPUParticles2D.new()
	motes.name = "Motes"
	_dot = _soft_dot()
	motes.texture = _dot
	motes.amount = 14
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.direction = Vector2(0, -1)
	motes.spread = 15.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 40.0
	motes.initial_velocity_max = 90.0
	motes.scale_amount_min = 0.06
	motes.scale_amount_max = 0.14
	motes.color = Color(0.9, 0.8, 1.0, 0.5)
	_backdrop.add_child(motes)

	_stage = Control.new()
	_stage.name = "Stage"
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_chest_holder = Control.new()
	_chest_holder.name = "ChestHolder"
	_chest_holder.size = Vector2(CHEST_SIZE, CHEST_SIZE)
	_chest_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_chest_holder)
	_chest_burst = RewardBurst.new(GLOW["legendary"], 300.0)
	_chest_burst.size = Vector2(CHEST_SIZE, CHEST_SIZE)
	_chest_holder.add_child(_chest_burst)
	_chest = TextureRect.new()
	_chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest.size = Vector2(CHEST_SIZE, CHEST_SIZE)
	_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest.pivot_offset = Vector2(CHEST_SIZE * 0.5, CHEST_SIZE * 0.85)
	_chest_holder.add_child(_chest)

	var top := Ui.vbox(2)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 22.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_title = PageSkin.text("", 46)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_title)
	_hint = PageSkin.text("", Ui.TEXT_MIN, PageSkin.TEXT_SOFT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_hint)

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


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


## `chest_id` boşsa sandık çizilmez (tek ödül).
func show_cards(title: String, chest_id: String, cards: Array) -> void:
	_run += 1
	_rewards.clear()
	for card: Variant in cards:
		if card is Dictionary:
			_rewards.append(card)
	_title.text = PageSkin.upper(title)
	for old in _cards:
		(old["holder"] as Node).queue_free()
	_cards.clear()
	_revealed = 0
	_current = -1
	_phase = Phase.IDLE
	_fast = false
	_gathered = false
	_flip_on_arrive = false
	_stage_shake = 0.0
	_stage.position = Vector2.ZERO
	var has_chest := chest_id != ""
	_chest_holder.visible = has_chest
	if has_chest:
		_chest.texture = RewardArt.chest_texture(chest_id)
		_chest_burst.color = GLOW.get(RewardArt.rarity({"type": "chest", "chest": chest_id}), GLOW["common"])
	for reward in _rewards:
		_cards.append(_make_card(reward))
	visible = true
	_layout()
	Sfx.play(&"ui_open")
	if LocalProfile.reduce_effects:
		# Hareket yok: kartlar arka yüzleriyle sırada durur, dokunuş çevirir.
		_backdrop.modulate.a = 1.0
		_chest_holder.visible = false
		for index in _cards.size():
			var holder := _cards[index]["holder"] as Control
			holder.visible = true
			_place(holder, index)
		Haptics.bump()
		_update_buttons()
		if _cards.size() == 1:
			_reveal_next()
		return
	_busy = true
	_update_buttons()
	_play_intro(has_chest, _run)


func _play_intro(has_chest: bool, run: int) -> void:
	_backdrop.modulate.a = 0.0
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(0.4, 0.4)
	_title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_backdrop, "modulate:a", 1.0, 0.22)
	tween.parallel().tween_property(_title, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(_title, "scale", Vector2.ONE, 0.42) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if has_chest:
		await _chest_sequence(run)
	else:
		await get_tree().create_timer(0.2).timeout
	if run != _run:
		return
	_busy = false
	_update_buttons()
	if not _cards.is_empty():
		_present(0)


## Düşüş, dokunuşla sarsıntılar ve patlama. Bitince döner.
func _chest_sequence(run: int) -> void:
	_taps = 0
	_update_tap_hint()
	var home := _chest_home()
	_chest_holder.position = home + Vector2(0.0, -size.y * 0.7)
	_chest.scale = Vector2.ONE
	_chest.rotation = 0.0
	_chest.modulate = Color.WHITE
	var fall := create_tween()
	fall.tween_property(_chest_holder, "position:y", home.y, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		Haptics.tap()
		Sfx.play(&"chest_land")
		_spray(_stage, _chest_center() + Vector2(0, 60), Color(0.9, 0.85, 1.0), 10, 220.0))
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
	# Patlama: sandık ışığa dönüşür, kartlar o ışıktan çıkar.
	Haptics.thud()
	Sfx.play(&"chest_burst")
	_chest_burst.play()
	var center := _chest_center()
	_spray(_stage, center, _chest_burst.color.lerp(Color.WHITE, 0.5), 40, 520.0)
	_flash_screen(Color(1.0, 1.0, 1.0), 0.6)
	_shake_stage(0.4)
	var pop := create_tween()
	pop.tween_property(_chest, "scale", Vector2(1.35, 1.35), 0.12).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(_chest, "modulate", Color(3.0, 3.0, 3.0, 1.0), 0.12)
	pop.tween_property(_chest, "scale", Vector2(1.7, 1.7), 0.22).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(_chest, "modulate", Color(3.0, 3.0, 3.0, 0.0), 0.22)
	await get_tree().create_timer(0.18).timeout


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
	_spray(_stage, _chest_center(), _chest_burst.color.lerp(Color.WHITE, 0.6), 4 + _taps * 4, 200.0)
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
	_phase = Phase.IDLE
	# Dokunuş bekleyen açılış varsa uyandır; _run değiştiği için kendini bitirir.
	_chest_tapped.emit()
	visible = false
	set_process(false)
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
		elif not _busy:
			_tap_card()
		accept_event()


## Kart dokunuşu: bekleyen kartı çevirir, açık kartı sıraya gönderip sıradakini getirir.
func _tap_card() -> void:
	if LocalProfile.reduce_effects:
		_reveal_next()
		return
	match _phase:
		Phase.WAITING:
			_flip_current()
		Phase.ARRIVING:
			_flip_on_arrive = true
		Phase.HOLDING:
			_advance()


## Sıradaki kartı çevirir (efektleri azalt açıkken sırada, hareketsiz).
func _reveal_next() -> void:
	if _revealed >= _cards.size():
		return
	if not LocalProfile.reduce_effects:
		_tap_card()
		return
	var card := _cards[_revealed]
	_revealed += 1
	_feedback(card)
	(card["back"] as CanvasItem).visible = false
	(card["front"] as CanvasItem).visible = true
	(card["aura"] as CanvasItem).modulate.a = 0.45
	_set_detail(card, true)
	_update_buttons()


func _reveal_all() -> void:
	if _busy:
		return
	if LocalProfile.reduce_effects:
		while _revealed < _cards.size():
			_reveal_next()
		return
	_fast = true
	_update_buttons()
	match _phase:
		Phase.WAITING:
			_flip_current()
		Phase.ARRIVING:
			_flip_on_arrive = true
		Phase.HOLDING:
			_advance()


# --- Tek sahne akışı ------------------------------------------------------------

## Kart sandığın ışığından sahnenin ortasına büyüyerek gelir, arka yüzü önde.
func _present(index: int) -> void:
	_current = index
	_phase = Phase.ARRIVING
	var card := _cards[index]
	var holder := card["holder"] as Control
	holder.visible = true
	holder.z_index = 5
	holder.position = _chest_center() - CARD_SIZE * 0.5
	holder.scale = Vector2(0.2, 0.2)
	holder.rotation = randf_range(-0.5, 0.5)
	holder.modulate.a = 0.0
	Sfx.play(&"card_flip", -6.0)
	Haptics.tap()
	var run := _run
	var tween := holder.create_tween()
	holder.set_meta("move", tween)
	tween.tween_property(holder, "modulate:a", 1.0, 0.08)
	tween.parallel().tween_property(holder, "position", _center() - CARD_SIZE * 0.5, 0.36) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(holder, "scale", Vector2.ONE * BIG, 0.36) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(holder, "rotation", 0.0, 0.32)
	tween.tween_callback(func() -> void:
		if run != _run or _current != index:
			return
		_phase = Phase.WAITING
		_update_buttons()
		if _fast or _flip_on_arrive or _cards.size() == 1:
			_flip_on_arrive = false
			_flip_current())
	_update_buttons()


func _flip_current() -> void:
	if _phase != Phase.WAITING and _phase != Phase.ARRIVING:
		return
	var index := _current
	var card := _cards[index]
	var holder := card["holder"] as Control
	_kill_move(holder)
	holder.position = _center() - CARD_SIZE * 0.5
	holder.scale = Vector2.ONE * BIG
	holder.rotation = 0.0
	holder.modulate.a = 1.0
	_phase = Phase.FLIPPING
	_revealed += 1
	_update_buttons()
	var run := _run
	_flip(card, _fast, func() -> void:
		if run != _run or _current != index:
			return
		_phase = Phase.HOLDING
		_update_buttons()
		if _cards.size() == 1:
			return
		var hold := 0.25 if _fast else (1.15 if _is_big(card) else 0.85)
		get_tree().create_timer(hold).timeout.connect(func() -> void:
			if run == _run and _current == index and _phase == Phase.HOLDING:
				_advance()))


## Açık kart küçülüp alttaki sıraya oturur; varsa sıradaki kart gelir.
func _advance() -> void:
	if _phase != Phase.HOLDING or _current < 0 or _cards.size() == 1:
		return
	var index := _current
	var card := _cards[index]
	var holder := card["holder"] as Control
	_phase = Phase.IDLE
	if index + 1 >= _cards.size():
		# Son kart: hepsi birlikte ortada, büyük bir sıra olarak durur.
		_current = -1
		_gather()
		_update_buttons()
		return
	var slot := _slot(index)
	var tween := holder.create_tween()
	holder.set_meta("move", tween)
	tween.tween_property(holder, "position", slot["position"], 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(holder, "scale", slot["scale"], 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(card["beam"], "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(card["rays"], "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(card["aura"], "modulate:a", 0.35, 0.3)
	tween.tween_callback(func() -> void:
		holder.z_index = 0
		_spray(holder, CARD_SIZE * 0.5, (card["color"] as Color).lerp(Color.WHITE, 0.5), 8, 160.0))
	_present(index + 1)


## Bütün kartlar açılınca sahnenin ortasında tek sıra olur (özet).
func _gather() -> void:
	_gathered = true
	for index in _cards.size():
		var card := _cards[index]
		var holder := card["holder"] as Control
		_kill_move(holder)
		var slot := _slot(index)
		var tween := holder.create_tween()
		holder.set_meta("move", tween)
		tween.tween_interval(0.04 * index)
		tween.tween_property(holder, "position", slot["position"], 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(holder, "scale", slot["scale"], 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(card["beam"], "modulate:a", 0.0, 0.2)
		tween.parallel().tween_property(card["rays"], "modulate:a", 0.0, 0.2)
		tween.parallel().tween_property(card["aura"], "modulate:a", 0.45 if _is_big(card) else 0.3, 0.3)
		tween.tween_callback(func() -> void: holder.z_index = 0)


## Çevirme: (destansı+ önce titrer) daralır, ön yüz açılır, ışıklar yanar.
func _flip(card: Dictionary, quick: bool, then: Callable) -> void:
	var face := card["face"] as Control
	var holder := card["holder"] as Control
	var big := _is_big(card) and not quick
	var tween := face.create_tween()
	if big:
		# Ön gerilim: kart titrer, kenar ışığı büyür.
		var hint := card["hint"] as CanvasItem
		tween.tween_method(func(v: float) -> void:
			face.rotation = sin(v * 40.0) * 0.06 * (1.0 - v)
			hint.modulate.a = 0.75 + v * 0.25, 0.0, 1.0, 0.45)
	tween.tween_property(face, "scale:x", 0.0, FLIP_SECONDS * 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		(card["back"] as CanvasItem).visible = false
		(card["front"] as CanvasItem).visible = true
		face.rotation = 0.0
		_feedback(card)
		_open_lights(card, holder, _is_big(card)))
	tween.tween_property(face, "scale:x", 1.0, FLIP_SECONDS * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(face, "scale:y", 1.0, FLIP_SECONDS * 0.7).from(1.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var picture := card["picture"] as Control
	picture.pivot_offset = picture.size * 0.5
	tween.parallel().tween_property(picture, "scale", Vector2.ONE, 0.36).from(Vector2(0.4, 0.4)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(then)


## Kartın açıldığı an: patlama, yıldızlar, hale, ışık sütunu, hüzmeler, flaş.
func _open_lights(card: Dictionary, holder: Control, big: bool) -> void:
	var color := card["color"] as Color
	var rarity := str(card["rarity"])
	_burst(holder, CARD_SIZE * 0.5, color, 230.0 if big else 170.0)
	_spray(holder, CARD_SIZE * 0.5, color.lerp(Color.WHITE, 0.4), 34 if big else 16, 420.0 if big else 280.0)
	(card["aura"] as CanvasItem).create_tween().tween_property(card["aura"], "modulate:a", 0.9 if big else 0.55, 0.2)
	if rarity != "common":
		(card["beam"] as CanvasItem).create_tween().tween_property(card["beam"], "modulate:a", 1.0, 0.25)
	if big:
		(card["rays"] as CanvasItem).create_tween().tween_property(card["rays"], "modulate:a", 1.0, 0.3)
		_shake_stage(0.6 if rarity == "legendary" else 0.35)
	if rarity == "legendary":
		_flash_screen(Color(1.0, 0.92, 0.6), 0.55)
	_sweep(card["sweep"] as ColorRect, rarity)
	_set_detail(card, false)


## Ses ve titreşim (nadirliğe göre).
func _feedback(card: Dictionary) -> void:
	var rarity := str(card["rarity"])
	Sfx.play(&"card_flip")
	Sfx.play(&"reward_shine" if rarity == "epic" or rarity == "legendary" else &"coin")
	Haptics.reward(rarity)


func _is_big(card: Dictionary) -> bool:
	return str(card["rarity"]) == "epic" or str(card["rarity"]) == "legendary"


func _kill_move(holder: Control) -> void:
	if holder.has_meta("move"):
		var tween := holder.get_meta("move") as Tween
		if tween != null and tween.is_valid():
			tween.kill()


func _update_buttons() -> void:
	var total := _cards.size()
	var left := total - _revealed
	# Son kart dönerken "Tamam" henüz çıkmaz; ödül görünür olunca belirir.
	var settling := _phase == Phase.FLIPPING
	_all_button.visible = left > 1 and not _busy and not _fast
	var was_done := _done_button.visible
	_done_button.visible = left == 0 and not _busy and not settling
	if _done_button.visible and not was_done and not LocalProfile.reduce_effects:
		_done_button.pivot_offset = _done_button.custom_minimum_size * 0.5
		_done_button.scale = Vector2(0.3, 0.3)
		var pop := create_tween()
		pop.tween_interval(0.35)
		pop.tween_property(_done_button, "scale", Vector2.ONE, 0.3) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _waiting_taps or (_busy and _taps < TAPS_TO_OPEN and _chest_holder.visible):
		return
	if left > 0 or settling:
		_hint.text = "%d / %d · dokun, kartı çevir" % [mini((_current if _current >= 0 else _revealed) + 1, total), total] if total > 1 else "Dokun, kartı çevir"
	elif total == 1:
		_hint.text = "Ödül hesabına eklendi"
	else:
		_hint.text = "%d ödül hesabına eklendi" % total


# --- Yerleşim -------------------------------------------------------------------

func _center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.47)


func _chest_home() -> Vector2:
	return _center() - Vector2(CHEST_SIZE, CHEST_SIZE) * 0.5


func _chest_center() -> Vector2:
	return _chest_holder.position + Vector2(CHEST_SIZE * 0.5, CHEST_SIZE * 0.6)


## Alttaki sıradaki yer: {position, scale}. Sağdaki düğmelere değmesin diye
## sıra iki yanda 260 px boşluk bırakır.
func _slot(index: int) -> Dictionary:
	var count := maxi(_cards.size(), 1)
	var width := CARD_SIZE.x * count + ROW_GAP * (count - 1)
	var summary := _gathered or LocalProfile.reduce_effects
	var scale: float
	var y: float
	if summary:
		# Özet: ortada, sığdığı kadar büyük (en çok 0.9).
		scale = minf(0.9, minf((size.x - 160.0) / width, (size.y - 300.0) / CARD_SIZE.y))
		y = size.y * 0.5 + 16.0
	else:
		scale = minf(ROW_SCALE, maxf(size.x - 520.0, 300.0) / width)
		y = size.y - 34.0 - CARD_SIZE.y * scale * 0.5
	var step := (CARD_SIZE.x + ROW_GAP) * scale
	var first := size.x * 0.5 - step * (count - 1) * 0.5
	var center := Vector2(first + step * index, y)
	return {"position": center - CARD_SIZE * 0.5, "scale": Vector2.ONE * scale}


func _place(holder: Control, index: int) -> void:
	var slot := _slot(index)
	holder.position = slot["position"]
	holder.scale = slot["scale"]


## Ekran boyu değişince duran kartlar ve sandık yerine oturur.
func _layout() -> void:
	if size.x <= 0.0:
		return
	_rays.position = _center()
	var motes := _backdrop.get_node_or_null("Motes") as CPUParticles2D
	if motes != null:
		motes.position = Vector2(size.x * 0.5, size.y + 10.0)
		motes.emission_rect_extents = Vector2(size.x * 0.5, 10.0)
	if _waiting_taps or not _busy:
		_chest_holder.position = _chest_home()
	for index in _cards.size():
		var holder := _cards[index]["holder"] as Control
		if not holder.visible:
			continue
		var moving := holder.has_meta("move") and (holder.get_meta("move") as Tween).is_valid() \
				and (holder.get_meta("move") as Tween).is_running()
		if moving:
			continue
		if index == _current and _phase != Phase.IDLE:
			holder.position = _center() - CARD_SIZE * 0.5
		elif LocalProfile.reduce_effects or index < _revealed:
			_place(holder, index)


# --- Kart -----------------------------------------------------------------------

func _make_card(reward: Dictionary) -> Dictionary:
	var rarity := RewardArt.rarity(reward)
	var tones := PageSkin.rarity(rarity)
	var glow_color: Color = GLOW.get(rarity, GLOW["common"])
	var holder := Control.new()
	holder.name = "Card"
	holder.size = CARD_SIZE
	holder.pivot_offset = CARD_SIZE * 0.5
	holder.visible = false
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(holder)
	var card := {"holder": holder, "reward": reward, "rarity": rarity, "color": glow_color}

	var beam := ColorRect.new()
	beam.name = "Beam"
	beam.size = Vector2(CARD_SIZE.x * 1.2, 700.0)
	beam.position = Vector2(-CARD_SIZE.x * 0.1, CARD_SIZE.y * 0.5 - 660.0)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var beam_material := ShaderMaterial.new()
	beam_material.shader = BEAM_SHADER
	beam_material.set_shader_parameter("tint", glow_color.lerp(Color.WHITE, 0.3))
	beam.material = beam_material
	beam.modulate.a = 0.0
	holder.add_child(beam)
	card["beam"] = beam
	var rays := SunRays.new(Color(glow_color.lerp(Color.WHITE, 0.4), 0.28), 240.0)
	rays.size = Vector2.ZERO
	rays.position = CARD_SIZE * 0.5
	rays.modulate.a = 0.0
	holder.add_child(rays)
	card["rays"] = rays
	# Kartın biçimini izleyen ışık (yuvarlak köşeli; ortası kartın altında kalır).
	var aura := _halo(glow_color, 34.0, Vector2.ZERO, 4.0)
	aura.name = "Aura"
	aura.modulate.a = 0.0
	holder.add_child(aura)
	card["aura"] = aura

	var face := Control.new()
	face.name = "Face"
	face.size = CARD_SIZE
	face.pivot_offset = CARD_SIZE * 0.5
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(face)
	card["face"] = face
	# Arka yüz: koyu mor plaka, ortada Cawdom simgesi, kenarında nadirlik ışığı.
	var back := Control.new()
	back.name = "Back"
	back.size = CARD_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(back)
	var hint := _halo(glow_color, 22.0, Vector2.ZERO, 2.0)
	hint.modulate.a = 0.0 if rarity == "common" else 0.75
	back.add_child(hint)
	card["hint"] = hint
	back.add_child(_halo(SHADOW, 16.0, Vector2(0, 10), -4.0))
	# Parlaklık bandı yok (ikinci bir kenar gibi görünüyordu); ışık ortadan yayılır.
	var back_plate := PageSkin.plate(BACK, RADIUS, 0.0, 0.0)
	back_plate.size = CARD_SIZE
	back_plate.set_glow(0.3)
	back.add_child(back_plate)
	var star := TextureRect.new()
	star.texture = SYMBOL
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.size = Vector2(112, 112)
	star.modulate = Color(1, 1, 1, 0.9)
	star.position = CARD_SIZE * 0.5 - Vector2(56, 60)
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(star)
	card["back"] = back

	# Ön yüz: beyaz kart; üstte nadirlik renginde resim penceresi (resim
	# pencereden yukarı taşar), altında nadirlik adı ve ödül.
	var front := Control.new()
	front.name = "Front"
	front.size = CARD_SIZE
	front.visible = false
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(front)
	front.add_child(_halo(SHADOW, 16.0, Vector2(0, 10), -4.0))
	var paper := PageSkin.plate(FRONT, RADIUS, 0.0, 0.0)
	paper.size = CARD_SIZE
	front.add_child(paper)
	# Renkli üst bölüm üstten ve yanlardan biraz içeride (çevresinde beyaz
	# kenar görünür), üst köşeleri kartla aynı merkezli, altı düz kesilir:
	# plaka daha uzundur, taşan alt köşeleri kırpılır.
	var window := Control.new()
	window.name = "Window"
	window.clip_contents = true
	window.position = Vector2(WINDOW_INSET, WINDOW_INSET)
	window.size = Vector2(CARD_SIZE.x - WINDOW_INSET * 2.0, WINDOW_HEIGHT)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(window)
	var tint := PageSkin.plate([tones[0], tones[1], tones[2]], WINDOW_RADIUS, 0.0, 0.0)
	tint.size = Vector2(CARD_SIZE.x - WINDOW_INSET * 2.0, WINDOW_HEIGHT + WINDOW_RADIUS * 2.0)
	tint.set_glow(0.35)
	window.add_child(tint)
	# Resim üst kenardan taşabilir; renkli bölüm hep beyaz kartın içinde kalır.
	var picture := RewardArt.picture(reward, 150.0)
	picture.size = Vector2(150, 150)
	picture.position = Vector2(CARD_SIZE.x * 0.5 - 75, -14)
	front.add_child(picture)
	card["picture"] = picture
	var texts := RewardArt.card_text(reward)
	# Nadirlik/tür adı: hap değil, nadirlik renginde aralıklı küçük yazı.
	var kind := Ui.text(PageSkin.upper(texts[0]), 15, (tones[2] as Color).darkened(0.1), true)
	kind.name = "Kind"
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kind.size = Vector2(CARD_SIZE.x, 20)
	kind.position = Vector2(0, WINDOW_INSET + WINDOW_HEIGHT + 8)
	front.add_child(kind)
	var line: String = texts[1]
	var detail := Ui.text(line, 24 if line.length() < 12 else 19, PageSkin.INK, true)
	detail.name = "Detail"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# İki satırlık adlar (kostüm, malzeme) birbirinden kopuk durmasın.
	detail.add_theme_constant_override("line_spacing", -8)
	detail.size = Vector2(CARD_SIZE.x - 24, 60)
	detail.position = Vector2(12, WINDOW_INSET + WINDOW_HEIGHT + 28)
	front.add_child(detail)
	card["detail"] = detail
	var sweep := _sweep_overlay()
	front.add_child(sweep)
	card["sweep"] = sweep
	card["front"] = front
	return card


## Kartla aynı biçimde (yuvarlak köşeli) yumuşak gölge ya da ışık
## (bkz. card_halo.gdshader). Kartın her yanından `blur * 2` taşar.
func _halo(color: Color, blur: float, offset: Vector2, grow: float = 0.0) -> ColorRect:
	var margin := Vector2.ONE * (blur * 2.0 + grow + 12.0) + offset.abs()
	var rect := ColorRect.new()
	rect.color = Color.WHITE
	rect.size = CARD_SIZE + margin * 2.0
	rect.position = -margin
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = HALO_SHADER
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("rect_size", rect.size)
	material.set_shader_parameter("card_size", CARD_SIZE)
	material.set_shader_parameter("radius", RADIUS)
	material.set_shader_parameter("blur", blur)
	material.set_shader_parameter("grow", grow)
	material.set_shader_parameter("offset", offset)
	rect.material = material
	return rect


## Altın kartındaki "+N" sayısı sıfırdan sayarak gelir.
func _set_detail(card: Dictionary, instant: bool) -> void:
	var reward := card["reward"] as Dictionary
	var label := card["detail"] as Label
	var amount := int(reward.get("amount", 0))
	if str(reward.get("type", "")) != "gold" or amount <= 0 or instant:
		return
	var tween := label.create_tween()
	tween.tween_method(func(value: float) -> void:
		label.text = "+" + Ui.number(int(value)), 0.0, float(amount), 0.6).set_ease(Tween.EASE_OUT)


## Kartın üstüne binen parıltı katmanı (bkz. card_sweep.gdshader).
func _sweep_overlay() -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "Sweep"
	overlay.color = Color.WHITE
	overlay.size = CARD_SIZE
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = SWEEP_SHADER
	material.set_shader_parameter("card_size", CARD_SIZE)
	material.set_shader_parameter("radius", RADIUS)
	material.set_shader_parameter("strength", 0.5)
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
	tween.tween_interval(0.15)
	tween.tween_method(func(value: float) -> void:
		material.set_shader_parameter("progress", value), 0.0, 1.0, 0.6).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(2.2)


# --- Efektler -------------------------------------------------------------------

func _flash_screen(color: Color, strength: float) -> void:
	_flash.color = Color(color, 0.0)
	var flash := create_tween()
	flash.tween_property(_flash, "color:a", strength, 0.05)
	flash.tween_property(_flash, "color:a", 0.0, 0.38)


## Sahne kısa bir süre sarsılır (azalan güçle).
func _shake_stage(amount: float) -> void:
	_stage_shake = maxf(_stage_shake, amount)
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if _stage_shake > 0.0:
		_stage_shake = maxf(_stage_shake - delta * 1.6, 0.0)
		var s := _stage_shake * _stage_shake
		_stage.position = Vector2(sin(_time * 53.0) * 14.0 * s, sin(_time * 71.0) * 9.0 * s)
	else:
		_stage.position = Vector2.ZERO
		set_process(false)


func _burst(parent: Control, at: Vector2, color: Color, reach: float) -> void:
	var burst := RewardBurst.new(color, reach)
	burst.size = Vector2(reach * 2.0, reach * 2.0)
	burst.position = at - burst.size * 0.5
	parent.add_child(burst)
	burst.play()
	get_tree().create_timer(RewardBurst.SECONDS + 0.1).timeout.connect(burst.queue_free)


## Dışa saçılan küçük beyaz yıldızlar (tek atımlık).
func _spray(parent: Control, at: Vector2, color: Color, count: int, speed: float) -> void:
	if LocalProfile.reduce_effects:
		return
	var made := CPUParticles2D.new()
	made.texture = _dot
	made.one_shot = true
	made.explosiveness = 0.95
	made.amount = count
	made.lifetime = 1.0
	made.position = at
	made.spread = 180.0
	made.gravity = Vector2(0, 300)
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.damping_min = 60.0
	made.damping_max = 140.0
	made.scale_amount_min = 0.1
	made.scale_amount_max = 0.24
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	made.scale_amount_curve = fade
	made.angular_velocity_min = -220.0
	made.angular_velocity_max = 220.0
	made.color = color
	made.z_index = 6
	parent.add_child(made)
	made.emitting = true
	made.finished.connect(made.queue_free)


static func _soft_dot() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 64
	texture.height = 64
	return texture
