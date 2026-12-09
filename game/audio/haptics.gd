class_name Haptics
extends RefCounted
## Dokunsal geri bildirim (titreşim). Yalnızca telefonda ve ayarlardan açıksa
## çalışır; masaüstünde ve ekransız süreçte hiçbir şey yapmaz.
##
## Üç kademe vardır; kademeler arası fark hissedilsin diye hem süre hem şiddet
## değişir. Ödül anları için `reward` nadirliğe göre kısa bir desen çalar.

## Araçlar için (ör. tools/reward_preview.gd): her titreşimde (telefonda olmasa
## da) `kademe adı` ile çağrılır. Oyunda boştur.
static var listener: Callable = Callable()


## Düğmeye dokunma, kaçınma: en hafif tık.
static func tap() -> void:
	_vibrate(10, 0.35, "hafif")


## Vuruşun isabet etmesi, yetenek, hasar alma.
static func bump() -> void:
	_vibrate(18, 0.65, "orta")


## Yere düşme, av sonu: en güçlü.
static func thud() -> void:
	_vibrate(36, 1.0, "güçlü")


## Ödül kartı açıldı: nadirlik arttıkça desen uzar ve güçlenir.
## common: tık · rare: orta · epic: orta-orta · legendary: güçlü-orta-orta.
static func reward(rarity: String) -> void:
	match rarity:
		"legendary":
			pattern([[0, "thud"], [110, "bump"], [200, "bump"]])
		"epic":
			pattern([[0, "bump"], [120, "bump"]])
		"rare":
			bump()
		_:
			tap()


## Zamanlanmış titreşimler: her adım [ms gecikme, "tap"|"bump"|"thud"].
static func pattern(steps: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for step: Array in steps:
		var delay := int(step[0])
		var kind := str(step[1])
		if delay <= 0 or tree == null:
			_play(kind)
		else:
			tree.create_timer(delay / 1000.0).timeout.connect(_play.bind(kind))


static func _play(kind: String) -> void:
	match kind:
		"thud":
			thud()
		"bump":
			bump()
		_:
			tap()


static func _vibrate(duration_ms: int, amplitude: float, label: String) -> void:
	if listener.is_valid():
		listener.call(label)
	if not LocalProfile.haptics or not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(duration_ms, amplitude)
