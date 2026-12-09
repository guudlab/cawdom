class_name StartCountdown
extends Control
## Av başlarken ekranın ortasındaki 3-2-1 geri sayımı ve "BAŞLA!".
##
## Her rakam "Şeker" düğmeleriyle aynı dilde yuvarlak bir madalyonda atlayarak
## gelir (altında koyu dudak, beyaz rakam, rol renginde dış çizgi) ve arkasında
## bir halka dışa doğru sönerek açılır. Renk 3'te kırmızıdan 1'de sarıya döner;
## sayım bitince yeşil "BAŞLA!" kurdelesi patlar ve kaybolur. Her rakamda tık sesi ve hafif titreşim, "BAŞLA!"da güçlü bir ses
## ve orta titreşim vardır.
##
## Yalnızca gösterir: sayımı sunucu yürütür (HuntDirector.start_tick); bu düğüm
## yalnızca kalan rakamı alır. Dokunuşları engellemez. "Efektleri azalt"
## açıkken atlama ve halka olmadan yalnızca belirip kaybolur.

const DISC: float = 180.0
const LIP: float = 12.0
const BORDER: float = 8.0
const POP_SECONDS: float = 0.42
const GO_SECONDS: float = 1.1
const RING_SECONDS: float = 0.6
## Ekran yüksekliğine göre madalyonun merkezi: kamera oyuncuyu ortaladığı için
## biraz yukarıda durur ki kahramanın üstünü fazla örtmesin.
const CENTER_Y: float = 0.33

## Şu an gösterilen rakam (0: "BAŞLA!", -1: gizli). Testler ve araçlar okur.
var shown: int = -1
## Rakam değişimi sayısı (testler için).
var pops: int = 0

var _stage: Control
var _disc: Control
var _number: Label
var _go: PanelContainer
var _go_style: StyleBoxFlat
var _go_text: Label
var _ring: Control
var _ring_t: float = 1.0
var _role: ButtonSkin.Role = ButtonSkin.Role.DANGER
var _tween: Tween
var _ring_tween: Tween


func _init() -> void:
	name = "StartCountdown"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_stage.add_child(_ring)

	_disc = Control.new()
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.custom_minimum_size = Vector2(DISC, DISC + LIP)
	_disc.size = _disc.custom_minimum_size
	_disc.pivot_offset = Vector2(DISC, DISC) * 0.5
	_disc.draw.connect(_draw_disc)
	_stage.add_child(_disc)

	_number = Ui.text("3", 136, Color.WHITE, true)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.size = Vector2(DISC, DISC)
	_number.position = Vector2(0.0, -4.0)
	_disc.add_child(_number)

	_go_style = Ui.box(ButtonSkin.color(ButtonSkin.Role.POSITIVE, "bottom"),
			ButtonSkin.color(ButtonSkin.Role.POSITIVE, "edge"), 30.0, 6.0)
	_go_style.shadow_color = ButtonSkin.color(ButtonSkin.Role.POSITIVE, "lip")
	_go_style.shadow_size = 1
	_go_style.shadow_offset = Vector2(0.0, LIP)
	_go = Ui.panel(Ui.padded(_go_style, 46, 2, 46, 6))
	_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go_text = Ui.text("BAŞLA!", 96, Color.WHITE, true)
	Ui.outline(_go_text, 16, ButtonSkin.color(ButtonSkin.Role.POSITIVE, "edge"))
	_go.add_child(_go_text)
	_stage.add_child(_go)

	resized.connect(_layout)


## Kalan rakamı gösterir (3, 2, 1). Rakam değişmediyse bir şey yapmaz.
func show_number(value: int) -> void:
	if value == shown:
		return
	shown = value
	pops += 1
	_role = _role_for(value)
	_number.text = str(value)
	Ui.outline(_number, 18, ButtonSkin.color(_role, "edge"))
	_disc.visible = true
	_go.visible = false
	visible = true
	_layout()
	_disc.queue_redraw()
	Sfx.play(&"countdown_tick")
	Haptics.tap()
	_pop(_disc, 0.0)
	_burst()


## Sayım bitti: "BAŞLA!" kurdelesi patlar, sonra her şey kaybolur.
func show_go() -> void:
	if shown == 0:
		return
	shown = 0
	pops += 1
	_role = ButtonSkin.Role.POSITIVE
	_disc.visible = false
	_go.visible = true
	visible = true
	_layout()
	Sfx.play(&"countdown_go")
	Haptics.bump()
	_pop(_go, GO_SECONDS)
	_burst()


## Geri sayım görünmeden kapanır (ör. oyuncu avdan çıktı).
func hide_now() -> void:
	shown = -1
	if _tween != null:
		_tween.kill()
	if _ring_tween != null:
		_ring_tween.kill()
	visible = false


## 3 kırmızı, 2 turuncu, 1 sarı: "BAŞLA!" yeşiline yaklaşan trafik ışığı.
static func _role_for(value: int) -> ButtonSkin.Role:
	match value:
		1:
			return ButtonSkin.Role.NEUTRAL
		2:
			return ButtonSkin.Role.PRIMARY
		_:
			return ButtonSkin.Role.DANGER


## Rakam ya da kurdele atlayarak gelir; `fade_after` > 0 ise o kadar sonra söner.
func _pop(target: Control, fade_after: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	modulate.a = 1.0
	target.rotation = 0.0
	if LocalProfile.reduce_effects:
		target.scale = Vector2.ONE
		target.modulate.a = 0.0
		_tween.tween_property(target, "modulate:a", 1.0, 0.12)
	else:
		target.modulate.a = 1.0
		target.scale = Vector2(1.9, 1.9)
		target.rotation = deg_to_rad(-8.0)
		_tween.set_parallel(true)
		_tween.tween_property(target, "scale", Vector2.ONE, POP_SECONDS) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(target, "rotation", 0.0, POP_SECONDS) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.set_parallel(false)
	if fade_after > 0.0:
		_tween.tween_interval(maxf(fade_after - POP_SECONDS - 0.3, 0.0))
		_tween.set_parallel(true)
		_tween.tween_property(self, "modulate:a", 0.0, 0.3)
		if not LocalProfile.reduce_effects:
			_tween.tween_property(target, "scale", Vector2(1.25, 1.25), 0.3) \
					.set_ease(Tween.EASE_IN)
		_tween.set_parallel(false)
		_tween.tween_callback(func() -> void:
			visible = false
			shown = -1)


## Madalyonun arkasında dışa açılıp sönen halka.
func _burst() -> void:
	if LocalProfile.reduce_effects:
		_ring_t = 1.0
		_ring.queue_redraw()
		return
	if _ring_tween != null:
		_ring_tween.kill()
	_ring_t = 0.0
	_ring_tween = create_tween()
	_ring_tween.tween_method(func(t: float) -> void:
		_ring_t = t
		_ring.queue_redraw(), 0.0, 1.0, RING_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _draw_disc() -> void:
	var r := DISC * 0.5
	var c := Vector2(r, r)
	# Altta koyu dudak (düğmelerdeki gibi), sonra kenar ve parlak yüz.
	_disc.draw_circle(c + Vector2(0.0, LIP), r, ButtonSkin.color(_role, "edge"))
	_disc.draw_circle(c + Vector2(0.0, LIP * 0.5), r - BORDER * 0.5, ButtonSkin.color(_role, "lip"))
	_disc.draw_circle(c, r, ButtonSkin.color(_role, "edge"))
	_disc.draw_circle(c, r - BORDER, ButtonSkin.color(_role, "bottom"))
	# Üst yarıda açık renkli parlaklık (şeker yüzeyi).
	_disc.draw_circle(c + Vector2(0.0, -r * 0.16), r - BORDER - r * 0.14, ButtonSkin.color(_role, "top"))
	_disc.draw_circle(c + Vector2(-r * 0.36, -r * 0.42), r * 0.12, Color(1, 1, 1, 0.55))


func _draw_ring() -> void:
	if _ring_t >= 1.0:
		return
	var center := _ring.size * 0.5
	var radius := lerpf(DISC * 0.5, DISC * 1.15, _ring_t)
	var color := ButtonSkin.color(_role, "top")
	color.a = (1.0 - _ring_t) * 0.85
	_ring.draw_arc(center, radius, 0.0, TAU, 64, color, lerpf(18.0, 3.0, _ring_t), true)


func _layout() -> void:
	var center := Vector2(size.x * 0.5, size.y * CENTER_Y)
	_disc.position = center - Vector2(DISC, DISC) * 0.5
	_ring.size = Vector2(DISC, DISC) * 2.6
	_ring.position = center - _ring.size * 0.5
	_go.reset_size()
	var go_size := _go.get_combined_minimum_size()
	_go.size = go_size
	_go.pivot_offset = go_size * 0.5
	_go.position = center - go_size * 0.5
