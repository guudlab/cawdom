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
	button.text = text(setting)
	# Açık ayar yeşil, kapalı ayar gri durur; durum yazıyı okumadan da anlaşılır.
	Ui.set_button_role(button, ButtonSkin.Role.POSITIVE if value(setting) else ButtonSkin.Role.QUIET)
