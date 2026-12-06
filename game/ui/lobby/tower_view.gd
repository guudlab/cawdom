class_name TowerView
extends Control
## Karga Kulesi penceresindeki kule resmi: gece göğünde üst üste dizili taş
## katlar. Geçilen katlarda yeşil, sıradakinde sarı, boss katlarında kırmızı
## sancak asılıdır; kilitli katlar gölgededir. Seçili kahraman sıradaki katın
## önünde durur, boss katının etiketinde o katın bossu görünür. Kule sonsuz
## olduğu için tepesi bulutların içinde kaybolur; 1. kat görünüyorsa altında
## çimen ada vardır.
##
## Kat ve bulut resimleri CC0 modellerden üretilmiştir (bkz. UiArt). Yalnızca
## gösterir; kayıt TowerRules'tadır.

const SIZE: Vector2 = Vector2(360, 496)
## Gösterilen kat sayısı (sıradakinin 3 üstünden 2 altına).
const FLOORS: int = 6
## İki kat arası (piksel). Kat resminde (288x256) bir katın yüksekliği 147
## pikseldir (bkz. render_ui_art.gd); resim bu orana göre küçültülür.
const PITCH: float = 82.0
const SPRITE: Vector2 = Vector2(288, 256) * (PITCH / 147.0)
const TOWER_X: float = 96.0
const TAG_X: float = 186.0
const TAG_SIZE: Vector2 = Vector2(160, 50)
const SKY_TOP: Color = Color("2a2068")
const SKY_BOTTOM: Color = Color("6a4fc4")
const SHADE: Color = Color(0.7, 0.72, 0.96)
const BOSS_TINT: Color = Color(1.0, 0.74, 0.74)
const GREEN: Color = Color("3fae55")
const ORANGE: Color = Color("f29a1f")
const RED: Color = Color("e04a44")

var _scene: Control
var _hop: Tween


func _init() -> void:
	name = "TowerView"
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Köşeleri yuvarlak gökyüzü: içindeki her şey bu kutuya kırpılır.
	var sky := Panel.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.add_theme_stylebox_override("panel", Ui.box(SKY_TOP, SKY_TOP, 24.0, 0.0))
	sky.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var gradient := Gradient.new()
	gradient.set_color(0, SKY_TOP)
	gradient.set_color(1, SKY_BOTTOM)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 8
	texture.height = 128
	var back := TextureRect.new()
	back.texture = texture
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(back)
	var star_texture := load("res://assets/ui/rewards/star_gold.png") as Texture2D
	for spot: Vector3 in [Vector3(26, 34, 16), Vector3(230, 22, 12), Vector3(306, 96, 18), Vector3(18, 196, 12),
			Vector3(204, 150, 10), Vector3(318, 250, 12), Vector3(36, 330, 10), Vector3(250, 372, 14)]:
		var star := UiArt.picture(star_texture, Vector2(spot.z, spot.z))
		star.position = Vector2(spot.x, spot.y)
		star.modulate = Color(1, 1, 1, 0.75)
		sky.add_child(star)
	var clouds := DriftClouds.new([["cloud_a", 0.8, 0.3, 190.0, 5.0], ["cloud_b", 0.1, 0.62, 130.0, -4.0],
		["cloud_b", 0.7, 0.84, 150.0, 6.0]], 0.3)
	clouds.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.add_child(clouds)
	_scene = Control.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(_scene)

	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", Ui.box(Color.TRANSPARENT, Ui.INK, 24.0, 5.0))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)


## `best`: bu hafta geçilen en yüksek kat. `chests`: sandığı alınmayı bekleyen katlar.
func show_floors(best: int, chests: Array) -> void:
	if _hop != null:
		_hop.kill()
	for child in _scene.get_children():
		_scene.remove_child(child)
		child.queue_free()
	var next := best + 1
	var top := maxi(next + FLOORS - 3, FLOORS)
	var lowest := top - FLOORS + 1
	var base_y := SIZE.y - SPRITE.y + 18.0
	if lowest == 1:
		var ground := UiArt.sprite("tower_ground", Vector2(330, 220))
		ground.position = Vector2(TOWER_X - 165.0, base_y - 42.0)
		_scene.add_child(ground)
	# Alttan üste dizilir: üstteki kat alttakinin çatısını örter.
	var tags: Array[Control] = []
	var hero: Control = null
	for index in FLOORS:
		var floor_number := lowest + index
		var y := base_y - index * PITCH
		var middle := y + SPRITE.y * 0.66
		var boss := TowerRules.is_boss_floor(floor_number)
		var cleared := floor_number < next
		var current := floor_number == next
		var segment := UiArt.sprite("tower_floor", SPRITE)
		segment.position = Vector2(TOWER_X - SPRITE.x * 0.5, y)
		if not cleared and not current:
			segment.modulate = BOSS_TINT if boss else SHADE
		_scene.add_child(segment)
		var banner_name := ""
		if cleared:
			banner_name = "banner_green"
		elif boss:
			banner_name = "banner_red"
		elif current:
			banner_name = "banner_yellow"
		if banner_name != "":
			var banner := UiArt.sprite(banner_name, Vector2(42, 56))
			banner.position = Vector2(TOWER_X - 21.0, middle - 32.0)
			_scene.add_child(banner)
		if current:
			hero = _hero(Vector2(TOWER_X - 100.0, middle - 50.0))
		tags.append(_tag(floor_number, next, chests.has(floor_number), Vector2(TAG_X, middle - TAG_SIZE.y * 0.5)))
	if hero != null:
		_scene.add_child(hero)
	# Kulenin tepesi (ve zemin görünmüyorsa dibi) bulutların içinde.
	_scene.add_child(_cloud("cloud_a", Vector2(TOWER_X - 120.0, -62.0), 240.0))
	_scene.add_child(_cloud("cloud_b", Vector2(TOWER_X + 40.0, -40.0), 170.0))
	if lowest > 1:
		_scene.add_child(_cloud("cloud_a", Vector2(TOWER_X - 150.0, SIZE.y - 60.0), 260.0))
		_scene.add_child(_cloud("cloud_b", Vector2(TOWER_X + 30.0, SIZE.y - 44.0), 180.0))
	for tag in tags:
		_scene.add_child(tag)


func _cloud(art_name: String, at: Vector2, width: float) -> TextureRect:
	var image := UiArt.texture(art_name)
	var cloud := UiArt.picture(image, Vector2(width, width * image.get_height() / float(image.get_width())))
	cloud.position = at
	return cloud


## Sıradaki katın önünde duran seçili kahraman (hafifçe zıplar).
func _hero(at: Vector2) -> Control:
	var hero_id := HeroCatalog.id_of(LocalProfile.hero)
	var hero := UiArt.picture(Ui.portrait(hero_id + "_full"), Vector2(92, 92))
	hero.name = "Climber"
	hero.material = CostumeLook.portrait_material(CostumeRules.equipped_of(Backend.progress, hero_id))
	hero.position = at
	if not LocalProfile.reduce_effects:
		_hop = hero.create_tween().set_loops()
		_hop.tween_property(hero, "position:y", at.y - 6.0, 0.55).set_trans(Tween.TRANS_SINE)
		_hop.tween_property(hero, "position:y", at.y, 0.55).set_trans(Tween.TRANS_SINE)
	return hero


## Katın etiketi: numara ve durumu (geçildi, sıradaki, boss, sandık, kilitli).
func _tag(floor_number: int, next: int, has_chest: bool, at: Vector2) -> Control:
	var boss := TowerRules.is_boss_floor(floor_number)
	var cleared := floor_number < next
	var current := floor_number == next
	# Saydam olmamalı: UiModal koyu saydam kutuları krem karta çevirir.
	var fill := Color("3d3277")
	var line := Color(1, 1, 1, 0.28)
	if has_chest:
		fill = Ui.GOLD_DARK
		line = Ui.GOLD_LIGHT
	elif cleared:
		fill = GREEN
		line = Ui.INK
	elif current:
		fill = ORANGE
		line = Color.WHITE
	elif boss:
		fill = RED
		line = Ui.INK
	var style := Ui.box(fill, line, 16.0, 3.0)
	style.shadow_color = Color(Ui.INK, 0.45)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	var tag := Ui.panel(Ui.padded(style, 14, 0, 6, 2))
	tag.name = "Floor_%d" % floor_number
	tag.position = at
	tag.custom_minimum_size = TAG_SIZE
	tag.size = TAG_SIZE
	var row := Ui.hbox(4)
	tag.add_child(row)
	var words := "Kat %d" % floor_number
	var label := Ui.text(words, 23, Color.WHITE if (cleared or current or boss or has_chest) else Color(1, 1, 1, 0.8), true)
	Ui.outline(label, 5)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var picture: Control
	if has_chest:
		picture = UiArt.picture(RewardArt.chest_texture(TowerRules.chest_for(floor_number)), Vector2(46, 46))
	elif cleared:
		picture = Ui.icon_rect("check", 26.0)
	elif boss:
		var portrait := UiPortrait.new(40.0, Color.WHITE, 0.5, Color("5a1f2a"))
		portrait.set_texture(Ui.portrait("boss_" + TowerRules.boss_kind(floor_number)))
		picture = portrait
	elif current:
		picture = Ui.icon_rect("arrow_up", 26.0)
	else:
		picture = Ui.icon_rect("lock", 22.0, Color(1, 1, 1, 0.7))
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	if picture is TextureRect and not has_chest:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(6, 0)
		row.add_child(gap)
	return tag
