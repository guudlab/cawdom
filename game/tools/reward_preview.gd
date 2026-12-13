extends SceneTree
## Geliştirme aracı: ortak ödül açılışını (ChestOpening) örnek ödüllerle oynatır
## ve kartlara kendiliğinden dokunur. Titreşimler videoda görünsün diye sağ üstte
## bir "titreşim" etiketi yanıp söner. Dışa aktarılan oyuna girmez.
##
## Video (Movie Maker):
##   xvfb-run godot --path game --resolution 1280x720 --fixed-fps 30 \
##       --write-movie /tmp/odul.avi -s tools/reward_preview.gd
## Sonda krallıktaki toplama gibi altınlar sol üstteki sayaca uçar.
## Tek kare: -- --shot=/tmp/odul.png --at=4.0

var _shot: String = ""
var _at: float = -1.0
var _elapsed: float = 0.0
var _opening: Control
var _buzz: Label
var _buzz_left: float = 0.0
var _steps: Array = []
var _end: float = 20.0
var _chip: Label
var _bg: TextureRect


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--at="):
			_at = float(arg.substr(5))
	var bg := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color("4f7fd6"))
	gradient.set_color(1, Color("2b3f8a"))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_to = Vector2(0, 1)
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	_bg = bg
	_opening = (load("res://ui/lobby/chest_opening.gd") as GDScript).new()
	root.add_child(_opening)
	_buzz = Label.new()
	_buzz.add_theme_font_size_override("font_size", 26)
	_buzz.add_theme_color_override("font_color", Color.WHITE)
	_buzz.add_theme_color_override("font_outline_color", Color("1d1633"))
	_buzz.add_theme_constant_override("outline_size", 8)
	_buzz.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_buzz.position = Vector2(1280 - 330, 18)
	_buzz.modulate.a = 0.0
	root.add_child(_buzz)
	(load("res://audio/haptics.gd") as GDScript).set("listener", _on_buzz)
	# Krallıktaki toplama gibi: altınlar sayaca uçar (RewardFx.fly_icons).
	_chip = Label.new()
	_chip.text = "🪙 12.480"
	_chip.add_theme_font_size_override("font_size", 30)
	_chip.position = Vector2(40, 24)
	root.add_child(_chip)
	var sample: Array = [
		{"type": "gold", "amount": 1250},
		{"type": "materials", "materials": {"diken_lifi": 6, "yosun_kabugu": 3}},
		{"type": "item", "item": {"template": "kilic_dev", "rarity": "epic"}},
		{"type": "costume", "id": "sovalye_altin"},
	]
	# [saniye, iş]
	_steps = [
		[0.3, func() -> void: _opening.show_cards("ELMAS SANDIK", "diamond", sample)],
		[1.6, func() -> void: _tap()],
		[2.1, func() -> void: _tap()],
		[2.6, func() -> void: _tap()],
		[4.0, func() -> void: _tap()],
		[5.6, func() -> void: _tap()],
		[7.3, func() -> void: _tap()],
		[10.0, func() -> void: _tap()],
		[13.4, func() -> void: _opening.close()],
		[13.8, func() -> void: _opening.show_cards("Sezon Yolu · Kademe 12", "",
				[{"type": "item", "item": {"template": "yay_altin", "rarity": "rare"}}])],
		[17.4, func() -> void: _opening.close()],
		[17.8, func() -> void:
			var fx: GDScript = load("res://ui/widgets/reward_fx.gd")
			var icons: GDScript = load("res://ui/theme/item_icons.gd")
			fx.call("fly_icons", _bg, icons.call("named", "coin"), Vector2(640, 420),
					_chip.get_global_rect().get_center(), 7, _chip)],
	]


func _on_buzz(kind: String) -> void:
	_buzz.text = "📳 titreşim: " + kind
	_buzz.modulate.a = 1.0
	_buzz_left = 0.35


func _tap() -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	_opening._gui_input(press)


func _process(delta: float) -> bool:
	_elapsed += delta
	while not _steps.is_empty() and _elapsed >= float(_steps[0][0]):
		(_steps.pop_front()[1] as Callable).call()
	if _buzz_left > 0.0:
		_buzz_left -= delta
		if _buzz_left <= 0.0:
			_buzz.modulate.a = 0.25
	if _shot != "" and _at >= 0.0 and _elapsed >= _at:
		root.get_texture().get_image().save_png(_shot)
		quit()
	if _elapsed >= _end:
		quit()
	return false
