class_name WaveBanner
extends Control
## Dalga kartı (Oyuncak Kutusu stili, "Boss Çubuğu"): krem kart, solunda büyük
## dalga numarası rozeti, ortada kısa durum yazısı ve bossa giden yol çubuğu
## (WaveTrail), sağ ucunda sıradaki bossun portresi. Boss gelirken kart
## kızarır, rozet kırmızı olur ve portre sallanır.
##
## Yalnızca gösterir; değerleri GameHud verir.

const CARD_WIDTH: float = 340.0
const CARD_HEIGHT: float = 76.0
const CARD_TOP: float = 8.0
const BADGE: float = 78.0
const BADGE_OUT: float = 14.0
const PORTRAIT: float = 76.0
const PORTRAIT_OUT: float = 20.0
const OUTLINE: float = 4.0
const HOT_TEXT: Color = Color("c22a20")
const HOT_CARD: Color = Color("ffd2c2")

var title: Label
var unit: Label
var left_label: Label
var trail: WaveTrail
var portrait: UiPortrait
## Boss sıradaysa true: kart uyarı rengine geçer.
var hot: bool = false
## Bu avda boss yoksa (Av Yolu'nun bossuz noktası) portre yerine bitiş yıldızı çizilir.
var boss_ahead: bool = true:
	set(value):
		if boss_ahead != value:
			boss_ahead = value
			portrait.visible = value
			queue_redraw()

var _card_style: StyleBoxFlat
## Bitiş yıldızı (doku çizimde RID ile kullanılır; silinmesin diye tutulur).
var _goal_star: Texture2D = Ui.icon("star_fill")
var _badge_role: ButtonSkin.Role = ButtonSkin.Role.PRIMARY
var _shown_portrait: String = ""
## Süren dalgada görülen en çok düşman (çubuğun dolgusu buna göre hesaplanır).
var _peak_key: int = -1
var _peak: int = 0
var _best: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(BADGE_OUT + CARD_WIDTH + PORTRAIT_OUT, CARD_TOP + CARD_HEIGHT + 10.0)

	_card_style = Ui.cream_card(22.0)
	_card_style.set_border_width_all(roundi(OUTLINE))
	_card_style.shadow_color = Color(Ui.INK, 0.5)
	_card_style.shadow_offset = Vector2(0.0, 6.0)

	var text_left := BADGE_OUT + BADGE - 8.0
	left_label = Ui.text("", Ui.TEXT_MIN, Ui.INK, true)
	left_label.position = Vector2(text_left, CARD_TOP + 7.0)
	left_label.size = Vector2(WaveTrail.WIDTH, 26.0)
	left_label.clip_text = true
	add_child(left_label)
	trail = WaveTrail.new()
	trail.position = Vector2(text_left, CARD_TOP + 38.0)
	trail.size = trail.custom_minimum_size
	add_child(trail)

	# Kartı ve rozetin yüzünü _draw çizer; rozetin üstünde numara ve "DALGA" yazısı.
	title = Ui.text("", 42, Color.WHITE, true)
	Ui.outline(title, 9, ButtonSkin.EDGE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(0.0, 2.0)
	title.size = Vector2(BADGE, 50.0)
	add_child(title)
	unit = Ui.text("DALGA", 14, Ui.INK, true)
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unit.position = Vector2(0.0, 47.0)
	unit.size = Vector2(BADGE, 18.0)
	add_child(unit)

	portrait = UiPortrait.new(PORTRAIT, Ui.LIME, 0.5, Color("3b2440"))
	portrait.position = _portrait_center() - Vector2(PORTRAIT, PORTRAIT) * 0.5
	portrait.size = Vector2(PORTRAIT, PORTRAIT)
	portrait.pivot_offset = portrait.size * 0.5
	add_child(portrait)


## Rozetteki numara ve altındaki kısa ad ("DALGA" ya da "KAT").
func set_number(number: int, unit_name: String) -> void:
	var content := str(number)
	if content != title.text:
		title.text = content
		var length := content.length()
		title.add_theme_font_size_override(&"font_size", 42 if length <= 1 else (34 if length == 2 else 26))
	unit.text = unit_name


## Çubuğun ucundaki bossun portresi (dosya adı, bkz. Ui.portrait).
func set_boss_portrait(portrait_name: String) -> void:
	if portrait_name == _shown_portrait:
		return
	_shown_portrait = portrait_name
	portrait.set_texture(Ui.portrait(portrait_name))


## Boss sıradayken kartı uyarı haline geçirir.
func set_hot(value: bool) -> void:
	if value == hot:
		return
	hot = value
	_card_style.bg_color = HOT_CARD if hot else Color("fff8e8")
	_badge_role = ButtonSkin.Role.DANGER if hot else ButtonSkin.Role.PRIMARY
	left_label.add_theme_color_override(&"font_color", HOT_TEXT if hot else Ui.INK)
	portrait.set_ring(Ui.RED if hot else Ui.LIME)
	if not hot:
		portrait.rotation = 0.0
		portrait.scale = Vector2.ONE
	queue_redraw()


## Süren dalganın ne kadarının bittiğini (0..1) kalan düşman sayısından bulur.
## `key` dalgayı tanıtır; değişince sayım baştan başlar. Dalganın toplamı,
## o dalgada bir arada görülen en çok düşmandır; dolgu geri gitmez.
func wave_fill(key: int, enemies_left: int, fighting: bool) -> float:
	if key != _peak_key:
		_peak_key = key
		_peak = 0
		_best = 0.0
	if not fighting:
		return _best
	_peak = maxi(_peak, enemies_left)
	if _peak > 0:
		_best = maxf(_best, 1.0 - float(enemies_left) / float(_peak))
	return _best


func _process(_delta: float) -> void:
	if not hot or not is_visible_in_tree():
		return
	if LocalProfile.reduce_effects:
		portrait.rotation = 0.0
		portrait.scale = Vector2.ONE
		return
	var time := Time.get_ticks_msec() / 1000.0
	portrait.rotation = deg_to_rad(-6.0) * sin(time * TAU * 1.6)
	portrait.scale = Vector2.ONE * (1.06 + 0.04 * sin(time * TAU * 0.8))
	queue_redraw()


func _badge_center() -> Vector2:
	return Vector2(BADGE * 0.5, BADGE * 0.5)


func _portrait_center() -> Vector2:
	return Vector2(BADGE_OUT + CARD_WIDTH + PORTRAIT_OUT - PORTRAIT * 0.5 - OUTLINE,
		CARD_TOP + CARD_HEIGHT * 0.5)


func _draw() -> void:
	draw_style_box(_card_style, Rect2(BADGE_OUT, CARD_TOP, CARD_WIDTH, CARD_HEIGHT))

	# Portrenin arkası: sert gölge, mürekkep halkası ve (boss sıradaysa) nabız.
	var boss := _portrait_center()
	var boss_radius := PORTRAIT * 0.5 * portrait.scale.x
	if not boss_ahead:
		# Bitiş: altın yüzlü yuvarlak rozet ve yıldız (bu avın sonunda boss yok).
		var goal := PORTRAIT * 0.5 - 6.0
		draw_circle(boss + Vector2(0.0, 4.0), goal + OUTLINE, Color(Ui.INK, 0.55), true, -1.0, true)
		draw_circle(boss, goal + OUTLINE, Ui.INK, true, -1.0, true)
		draw_circle(boss, goal, Ui.GOLD_LIGHT, true, -1.0, true)
		if _goal_star != null:
			draw_texture_rect(_goal_star, Rect2(boss - Vector2(20, 20), Vector2(40, 40)), false, Color.WHITE)
	elif hot:
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 0.8)
		if LocalProfile.reduce_effects:
			beat = 0.5
		draw_circle(boss, boss_radius + OUTLINE + 4.0 + 4.0 * beat, Color(Ui.RED, 0.45 - 0.2 * beat), true, -1.0, true)
	if boss_ahead:
		draw_circle(boss + Vector2(0.0, 4.0), boss_radius + OUTLINE, Color(Ui.INK, 0.55), true, -1.0, true)
		draw_circle(boss, boss_radius + OUTLINE, Ui.INK, true, -1.0, true)

	# Numara rozeti: alt kalınlık, mürekkep çizgisi, iki tonlu yüz ve parlaklık.
	var center := _badge_center()
	var radius := BADGE * 0.5 - OUTLINE
	draw_circle(center + Vector2(0.0, 4.0), radius + OUTLINE, ButtonSkin.color(_badge_role, "lip"), true, -1.0, true)
	draw_arc(center + Vector2(0.0, 4.0), radius + OUTLINE - 1.0, 0.0, TAU, 48, Ui.INK, 2.0, true)
	draw_circle(center, radius + OUTLINE, Ui.INK, true, -1.0, true)
	draw_circle(center, radius, ButtonSkin.color(_badge_role, "bottom"), true, -1.0, true)
	var lift := radius * 0.14
	draw_circle(center - Vector2(0.0, lift), radius - lift, ButtonSkin.color(_badge_role, "top"), true, -1.0, true)
	draw_circle(center + Vector2(-radius * 0.38, -radius * 0.46), radius * 0.17, Color(1, 1, 1, 0.45), true, -1.0, true)
