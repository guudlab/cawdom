class_name BossCallout
extends Control
## Boss anları: boss dalgası başlarken ekranın ortasına hafif eğik bir krem
## poster kartı atlar; üstünde "BOSS GELİYOR" kurdelesi, içinde boss portresi,
## adı ve giriş sözü ("giriş"). Boss yenilince aynı kart altın "BOSS YENİLDİ"
## kurdelesi ve soluk portreyle gelir ("zafer"). Yaklaşık 2,6 saniye görünür
## ve kendiliğinden kaybolur.
##
## Yalnızca gösterir: hiçbir oyun durumunu değiştirmez, dokunuşları engellemez.
## "Efektleri azalt" açıkken atlama olmadan yalnızca belirip kaybolur.

enum Style { INTRO, DEFEAT }

const SHOW_SECONDS: float = 2.6
const POP_SECONDS: float = 0.35
const FADE_SECONDS: float = 0.35
const PORTRAIT_SIZE: float = 150.0
const TEXT_WIDTH: float = 300.0
const TILT_DEGREES: float = -2.0
const RIBBON_HEIGHT: float = 46.0
const SUB_COLOR: Color = Color("6b5a80")

var _poster: Control
var _card: PanelContainer
var _portrait: UiPortrait
var _title: Label
var _sub: Label
var _ribbon: PanelContainer
var _ribbon_style: StyleBoxFlat
var _ribbon_text: Label
var _tween: Tween
## Son gösterilen an (testler ve tekrar engeli için).
var shown_style: int = -1
var shown_count: int = 0


func _init() -> void:
	name = "BossCallout"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_poster = Control.new()
	_poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_poster)

	_card = Ui.panel(Ui.padded(Ui.cream_card(26.0), 22, 30, 30, 20))
	_poster.add_child(_card)
	var row := Ui.hbox(22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	# Portre: mürekkep çerçeveli yuvarlak kare.
	var frame := Ui.panel(Ui.padded(Ui.box(Ui.INK, Ui.INK, 26.0, 0.0), 5, 5, 5, 5))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	_portrait = UiPortrait.new(PORTRAIT_SIZE, Ui.LIME, 0.14, Color("3b2440"))
	frame.add_child(_portrait)
	var words := Ui.vbox(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_title = Ui.text("", 50, Ui.INK, true)
	words.add_child(_title)
	_sub = Ui.text("", 22, SUB_COLOR)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size.x = TEXT_WIDTH
	words.add_child(_sub)

	_ribbon_style = Ui.box(Ui.RED, Ui.INK, 12.0, 4.0)
	_ribbon_style.shadow_size = 1
	_ribbon_style.shadow_offset = Vector2(0.0, 4.0)
	_ribbon = Ui.panel(Ui.padded(_ribbon_style, 26, 0, 26, 2))
	_poster.add_child(_ribbon)
	_ribbon_text = Ui.text("", 28, Color.WHITE, true)
	Ui.outline(_ribbon_text, 7, ButtonSkin.EDGE)
	_ribbon.add_child(_ribbon_text)
	resized.connect(_layout)


## Boss girişini gösterir. `portrait`: portre dosyasının adı (bkz. Ui.portrait).
func show_intro(boss_name: String, subtitle: String, portrait: String = "boss_bramble_king") -> void:
	_portrait.set_texture(Ui.portrait(portrait))
	_show(Style.INTRO, "BOSS GELİYOR", boss_name, subtitle)


## Boss yenilince gösterir. `saved_text`: bölümün kurtulduğunu söyleyen alt yazı.
func show_defeat(boss_name: String, saved_text: String, portrait: String = "boss_bramble_king") -> void:
	_portrait.set_texture(Ui.portrait(portrait))
	_show(Style.DEFEAT, "BOSS YENİLDİ", boss_name, saved_text)


## Kartta yazanlar (testler için): kurdele, başlık, alt yazı.
func shown_texts() -> PackedStringArray:
	return PackedStringArray([_ribbon_text.text, _title.text, _sub.text])


func _show(style: int, ribbon: String, title: String, subtitle: String) -> void:
	shown_style = style
	shown_count += 1
	var intro := style == Style.INTRO
	_ribbon_text.text = ribbon
	_ribbon_style.bg_color = ButtonSkin.color(ButtonSkin.Role.DANGER if intro else ButtonSkin.Role.PRIMARY, "bottom")
	_ribbon_style.shadow_color = ButtonSkin.color(ButtonSkin.Role.DANGER if intro else ButtonSkin.Role.PRIMARY, "lip")
	_title.text = title
	_sub.text = subtitle
	_sub.visible = subtitle != ""
	_portrait.set_gray(not intro)
	_portrait.set_ring(Ui.LIME if intro else Ui.GOLD)
	visible = true
	_layout()

	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	modulate.a = 0.0
	_poster.rotation = deg_to_rad(TILT_DEGREES)
	if LocalProfile.reduce_effects:
		_poster.scale = Vector2.ONE
		_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	else:
		_poster.scale = Vector2(0.55, 0.55)
		_poster.rotation = deg_to_rad(TILT_DEGREES - 10.0)
		_tween.set_parallel(true)
		_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS * 0.6)
		_tween.tween_property(_poster, "scale", Vector2.ONE, POP_SECONDS) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_poster, "rotation", deg_to_rad(TILT_DEGREES), POP_SECONDS * 1.2) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.set_parallel(false)
	_tween.tween_interval(SHOW_SECONDS - FADE_SECONDS * 2.0)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(func() -> void: visible = false)


func _layout() -> void:
	_card.reset_size()
	var card_size := _card.get_combined_minimum_size()
	_card.size = card_size
	_card.position = Vector2.ZERO
	_ribbon.reset_size()
	var ribbon_size := _ribbon.get_combined_minimum_size()
	ribbon_size.y = RIBBON_HEIGHT
	_ribbon.size = ribbon_size
	_ribbon.position = Vector2((card_size.x - ribbon_size.x) * 0.5, -RIBBON_HEIGHT * 0.5)
	_poster.size = card_size
	_poster.pivot_offset = card_size * 0.5
	_poster.position = Vector2((size.x - card_size.x) * 0.5, size.y * 0.36 - card_size.y * 0.5)
