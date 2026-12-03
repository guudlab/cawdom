class_name SettingToggle
extends RefCounted
## Açık/kapalı ayar düğmesi: "Ses: Açık" gibi yazar; dokununca değeri çevirir,
## cihaza kaydeder ve yazısını günceller. Aynı ayar lobide ve oyun içi menüde
## durabildiği için düğme her göründüğünde güncel değeri yeniden okur.
##
## Ayarlar LocalProfile'da durur.

const SOUND: StringName = &"sound"
const MUSIC: StringName = &"music"
const HAPTICS: StringName = &"haptics"
const REDUCE_EFFECTS: StringName = &"reduce_effects"
const STATS: StringName = &"show_stats"
const COMPANION: StringName = &"companion"

const LABELS: Dictionary = {
	SOUND: "Ses",
	MUSIC: "Müzik",
	HAPTICS: "Titreşim",
	REDUCE_EFFECTS: "Efektleri azalt",
	STATS: "Ağ ve FPS göstergeleri",
	COMPANION: "Yapay zekâ takım arkadaşı",
}

## Satır biçiminde simgeleri (Kenney "Game Icons", CC0; bkz. assets/LICENSES-CC0.md).
const ICONS: Dictionary = {
	SOUND: "sound",
	MUSIC: "music",
	HAPTICS: "haptics",
	REDUCE_EFFECTS: "effects",
	STATS: "stats",
	COMPANION: "companion",
}
const ROW_ICON: float = 34.0


## Pencere içi ayar satırı: solda simge ve ad, sağda açma/kapama anahtarı.
## Satırın tamamına dokunulabilir. Renkleri pencere stilinden (WindowSkin) alır.
static func create_row(setting: StringName, label_override: String = "") -> Button:
	var button := Button.new()
	button.name = "Toggle" + String(setting).to_pascal_case()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal := Ui.padded(WindowSkin.card_box(20.0), 18, 6, 14, 6)
	var down := Ui.padded(WindowSkin.card_box(20.0), 18, 6, 14, 6)
	down.bg_color = down.bg_color.darkened(0.08)
	for state: String in ["normal", "hover", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override("pressed", down)
	button.add_theme_stylebox_override("hover_pressed", down)

	var row := Ui.hbox(14)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18.0
	row.offset_right = -14.0
	button.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/kenney/%s.png" % ICONS.get(setting, "gear")) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = WindowSkin.color("ink_soft")
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var title := label_override if label_override != "" else str(LABELS.get(setting, String(setting)))
	var label := Ui.text(title, 24, WindowSkin.color("ink"), false)
	label.name = "Label"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	var switch := SettingSwitch.new()
	switch.name = "Switch"
	row.add_child(switch)

	PressFeel.attach(button, &"ui_toggle", 0.98)
	button.set_meta(&"row", true)
	button.pressed.connect(_flip.bind(button, setting))
	button.visibility_changed.connect(_refresh.bind(button, setting))
	_refresh(button, setting)
	return button


static func create(setting: StringName) -> Button:
	var button := Ui.button("", ButtonSkin.Role.QUIET, 22, &"ui_toggle")
	button.name = "Toggle" + String(setting).to_pascal_case()
	button.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.pressed.connect(_flip.bind(button, setting))
	button.visibility_changed.connect(_refresh.bind(button, setting))
	_refresh(button, setting)
	return button


static func value(setting: StringName) -> bool:
	match setting:
		SOUND:
			return LocalProfile.sound
		MUSIC:
			return LocalProfile.music
		HAPTICS:
			return LocalProfile.haptics
		REDUCE_EFFECTS:
			return LocalProfile.reduce_effects
		STATS:
			return LocalProfile.show_stats
		COMPANION:
			return LocalProfile.companion
	return false


static func text(setting: StringName) -> String:
	return "%s: %s" % [LABELS.get(setting, String(setting)), "Açık" if value(setting) else "Kapalı"]


static func _flip(button: Button, setting: StringName) -> void:
	var on := not value(setting)
	match setting:
		SOUND:
			LocalProfile.sound = on
		MUSIC:
			LocalProfile.music = on
		HAPTICS:
			LocalProfile.haptics = on
		REDUCE_EFFECTS:
			LocalProfile.reduce_effects = on
		STATS:
			LocalProfile.show_stats = on
		COMPANION:
			LocalProfile.companion = on
	LocalProfile.save()
	_refresh(button, setting)
	# Açılan ayar kendini hemen duyurur: ses açılınca tık, titreşim açılınca titreme.
	if on and setting == SOUND:
		Sfx.play(&"ui_toggle")
	if on and setting == HAPTICS:
		Haptics.tap()


static func _refresh(button: Button, setting: StringName) -> void:
	if button.has_meta(&"row"):
		var on := value(setting)
		(button.find_child("Switch", true, false) as SettingSwitch).set_on(on)
		button.tooltip_text = text(setting)
		return
	button.text = text(setting)
	# Açık ayar yeşil, kapalı ayar gri durur; durum yazıyı okumadan da anlaşılır.
	Ui.set_button_role(button, ButtonSkin.Role.POSITIVE if value(setting) else ButtonSkin.Role.QUIET)
