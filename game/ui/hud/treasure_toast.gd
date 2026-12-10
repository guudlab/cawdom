class_name TreasureToast
extends Control
## Av içinde Hazine Kargası bildirimi: üst ortada, dalga çubuğunun altında
## kısa süre görünen altın şerit. Karga belirince "kaçmadan yakala", yakalanınca
## kazanılan altın, kaçınca kısa bir not (bkz. TreasureCrowServer.event).
## Yalnızca görseldir.

const SHOW_SECONDS: Dictionary = {"spawn": 3.2, "caught": 3.4, "escaped": 2.2}
const TOP: float = 168.0

var _plate: PanelContainer
var _label: Label
var _left: float = 0.0
var _time: float = 0.0
var _bound: TreasureCrowServer


func _init() -> void:
	name = "TreasureToast"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = Ui.panel(Ui.padded(Ui.box(Color("ffcf4a"), Ui.INK, 26.0, 4.0), 18, 8, 24, 8))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.visible = false
	add_child(_plate)
	var row := Ui.hbox(12)
	_plate.add_child(row)
	var coin := TextureRect.new()
	coin.texture = RewardArt.gold_texture()
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(48, 48)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(coin)
	_label = Ui.text("", 28, Ui.INK, true)
	_label.name = "Text"
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_label)


## Bildirimi gösterir (`kind`: spawn, caught, escaped).
func show_event(kind: String, gold: int) -> void:
	match kind:
		"spawn":
			_label.text = "Hazine Kargası! Kaçmadan yakala"
		"caught":
			_label.text = "Yakalandı! Herkese +%s altın" % Ui.number(gold)
		"escaped":
			_label.text = "Hazine Kargası uçup gitti..."
		_:
			return
	_left = float(SHOW_SECONDS.get(kind, 2.5))
	_time = 0.0
	_plate.visible = true
	_plate.reset_size()
	if kind == "caught":
		Haptics.reward("rare")


func shown_text() -> String:
	return _label.text if _plate.visible else ""


func _process(delta: float) -> void:
	if _bound == null and TreasureCrowServer.current != null:
		_bound = TreasureCrowServer.current
		_bound.event.connect(show_event)
	if not _plate.visible:
		return
	_left -= delta
	_time += delta
	if _left <= 0.0:
		_plate.visible = false
		return
	var width := _plate.get_combined_minimum_size().x
	_plate.position = Vector2((size.x - width) * 0.5, SafeArea.top_margin(TOP))
	# Belirirken büyüyerek gelir, sonra hafifçe nabız atar; sonunda söner.
	var pop := minf(_time / 0.18, 1.0)
	var pulse := 1.0 + 0.04 * sin(_time * 9.0)
	_plate.pivot_offset = _plate.size * 0.5
	_plate.scale = Vector2.ONE * lerpf(0.6, 1.0, pop) * pulse
	_plate.modulate.a = clampf(_left / 0.3, 0.0, 1.0)
