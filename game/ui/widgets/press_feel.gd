class_name PressFeel
extends RefCounted
## Düğmelere dokunma tepkisi ekler: basınca hafifçe küçülür, bırakınca
## yaylanarak geri gelir; dokunuş sesi ve hafif titreşim verir.
##
## Düğmenin davranışına dokunmaz; yalnızca `scale` ile oynar. Kap (Container)
## içindeki düğmeler yeniden yerleşirken ölçeği sıfırlanır; geçiş sürdüğü için
## bir sonraki karede yine doğru değeri alır. "Efektleri azalt" açıksa ölçek
## oynamaz, ses ve titreşim kalır.

const PRESS_SCALE: float = 0.95
const PRESS_SECONDS: float = 0.06
const RELEASE_SECONDS: float = 0.24
const TWEEN_META: StringName = &"press_feel_tween"


## `sound` SfxCatalog'daki bir addır; boş verilirse düğme ses çıkarmaz.
static func attach(button: BaseButton, sound: StringName = &"ui_tap", press_scale: float = PRESS_SCALE) -> void:
	button.button_down.connect(_down.bind(button, press_scale))
	button.button_up.connect(_up.bind(button))
	if sound != &"":
		button.pressed.connect(_pressed.bind(sound))


static func _down(button: BaseButton, press_scale: float) -> void:
	if LocalProfile.reduce_effects:
		return
	button.pivot_offset = button.size * 0.5
	_restart(button).tween_property(button, "scale", Vector2.ONE * press_scale, PRESS_SECONDS)


static func _up(button: BaseButton) -> void:
	if button.scale.is_equal_approx(Vector2.ONE) and not _running(button):
		return
	_restart(button).tween_property(button, "scale", Vector2.ONE, RELEASE_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _pressed(sound: StringName) -> void:
	Sfx.play(sound)
	Haptics.tap()


static func _running(button: BaseButton) -> bool:
	var tween := button.get_meta(TWEEN_META, null) as Tween
	return tween != null and tween.is_valid() and tween.is_running()


static func _restart(button: BaseButton) -> Tween:
	var old := button.get_meta(TWEEN_META, null) as Tween
	if old != null and old.is_valid():
		old.kill()
	var tween := button.create_tween()
	button.set_meta(TWEEN_META, tween)
	return tween
