class_name BossCallout
extends Control
## Boss anları: boss dalgası başlarken ekranı yatay kesen koyu bant, sağdan
## kayan boss portresi ve büyük adı ("giriş"); boss yenilince altın bant ve
## "YENİLDİ" yazısı ("zafer"). Yaklaşık 2,6 saniye görünür ve kendiliğinden
## kaybolur.
##
## Yalnızca gösterir: hiçbir oyun durumunu değiştirmez, dokunuşları engellemez.
## "Efektleri azalt" açıkken kayma ve büyüme olmadan yalnızca belirip kaybolur.

enum Style { INTRO, DEFEAT }

const BAND_HEIGHT: float = 176.0
const SHOW_SECONDS: float = 2.6
const SLIDE_SECONDS: float = 0.35
const FADE_SECONDS: float = 0.35
const PORTRAIT_SIZE: float = 150.0

var _band: Panel
var _band_style: StyleBoxFlat
var _row: HBoxContainer
var _portrait: UiPortrait
var _title: Label
var _sub: Label
var _tween: Tween
## Son gösterilen an (testler ve tekrar engeli için).
var shown_style: int = -1
var shown_count: int = 0


func _init() -> void:
	name = "BossCallout"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_band = Panel.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_preset(Control.PRESET_CENTER)
	_band_style = StyleBoxFlat.new()
	_band_style.border_width_top = 6
	_band_style.border_width_bottom = 6
	_band.add_theme_stylebox_override(&"panel", _band_style)
	add_child(_band)

	_row = Ui.hbox(26)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(_row)
	_portrait = UiPortrait.new(PORTRAIT_SIZE, Ui.LIME, 0.3, Color("3b2440"))
	_portrait.set_texture(Ui.portrait("boss_bramble_king"))
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_portrait)
	var words := Ui.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_child(words)
	_title = Ui.text("", 64, Ui.GOLD, true)
	Ui.outline(_title, 14, ButtonSkin.EDGE)
	words.add_child(_title)
	_sub = Ui.text("", 26, Ui.CREAM)
	Ui.outline(_sub, 8, ButtonSkin.EDGE)
	words.add_child(_sub)
	resized.connect(_layout)


## Boss girişini gösterir. `portrait`: portre dosyasının adı (bkz. Ui.portrait).
func show_intro(boss_name: String, subtitle: String, portrait: String = "boss_bramble_king") -> void:
	_portrait.set_texture(Ui.portrait(portrait))
	_show(Style.INTRO, boss_name.to_upper(), subtitle)


## Boss yenilince gösterir. `saved_text`: bölümün kurtulduğunu söyleyen alt yazı.
func show_defeat(boss_name: String, saved_text: String, portrait: String = "boss_bramble_king") -> void:
	_portrait.set_texture(Ui.portrait(portrait))
	_show(Style.DEFEAT, "%s YENİLDİ!" % boss_name.to_upper(), saved_text)


func _show(style: int, title: String, subtitle: String) -> void:
	shown_style = style
	shown_count += 1
	var intro := style == Style.INTRO
	_band_style.bg_color = Color(Ui.NIGHT, 0.86) if intro else Color(Color("5a3a10"), 0.82)
	_band_style.border_color = Ui.RED if intro else Ui.GOLD
	_title.text = title
	_title.add_theme_color_override(&"font_color", Ui.RED.lightened(0.15) if intro else Ui.GOLD)
	_sub.text = subtitle
	_portrait.set_gray(not intro)
	visible = true
	_layout()

	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	modulate.a = 0.0
	if LocalProfile.reduce_effects:
		_row.position.x = _row_home()
		_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	else:
		_row.position.x = _row_home() + size.x * 0.6
		_band.scale = Vector2(1.0, 0.2)
		_tween.set_parallel(true)
		_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS * 0.6)
		_tween.tween_property(_band, "scale:y", 1.0, SLIDE_SECONDS) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_row, "position:x", _row_home(), SLIDE_SECONDS * 1.3) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.set_parallel(false)
	_tween.tween_interval(SHOW_SECONDS - FADE_SECONDS * 2.0)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(func() -> void: visible = false)


func _layout() -> void:
	_band.size = Vector2(size.x, BAND_HEIGHT)
	_band.position = Vector2(0.0, size.y * 0.36 - BAND_HEIGHT * 0.5)
	_band.pivot_offset = _band.size * 0.5
	_row.size = _row.get_combined_minimum_size()
	_row.position = Vector2(_row_home(), (BAND_HEIGHT - _row.size.y) * 0.5)


func _row_home() -> float:
	return (size.x - _row.get_combined_minimum_size().x) * 0.5
