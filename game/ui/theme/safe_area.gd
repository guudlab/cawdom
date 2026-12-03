class_name SafeArea
extends RefCounted
## Arayüzün ekran kenarlarından ne kadar içeride duracağı (tasarım tuvali
## biriminde). Telefonun çentiği, yuvarlak köşeleri ve ana ekran çizgisi
## düğmelerin üstüne gelmesin diye cihazın güvenli alanından hesaplanır.
##
## GameUi açılışta ve pencere değişince `refresh` çağırır; ekranlar konumlarını
## buradaki değerlerden okur.

## Güvenli alan bildirmeyen cihazlardaki (masaüstü, eski telefonlar) alt boşluk.
const BOTTOM_PAD: float = 8.0

## Yan boşluklar hiçbir zaman `Ui.EDGE` değerinin altına inmez.
static var left: float = Ui.EDGE
static var right: float = Ui.EDGE
## Üst ve alt: cihazın bildirdiği ham değer (çoğu telefonda yatayda üst 0'dır).
static var top: float = 0.0
static var bottom: float = 0.0


## Değerleri yeniler; bir şey değiştiyse true döner. `override` verilirse
## (x sol, y üst, z sağ, w alt; tuval birimi) cihaz yerine o kullanılır; ekran
## görüntüsüyle kontrol içindir.
static func refresh(viewport: Viewport, override: Vector4 = Vector4.ZERO) -> bool:
	var canvas := viewport.get_visible_rect().size
	var raw := Vector4.ZERO
	if override != Vector4.ZERO:
		raw = SafeAreaMath.clamped(override, canvas)
	elif OS.has_feature("mobile"):
		raw = SafeAreaMath.insets(
			Vector2(DisplayServer.window_get_size()),
			Rect2(DisplayServer.get_display_safe_area()),
			canvas)
	var next := Vector4(maxf(Ui.EDGE, raw.x), raw.y, maxf(Ui.EDGE, raw.z), raw.w)
	if next.is_equal_approx(Vector4(left, top, right, bottom)):
		return false
	left = next.x
	top = next.y
	right = next.z
	bottom = next.w
	return true


## Üst kenardan `base` kadar içeride duran bir öğenin güvenli konumu.
static func top_margin(base: float) -> float:
	return base + top


## Alt kenardan en az `base` kadar, güvenli alanın da dışına taşmadan.
static func bottom_margin(base: float) -> float:
	return maxf(base, bottom + BOTTOM_PAD)


## Yan boşlukların `Ui.EDGE` üstündeki fazlası (sol, sağ). Kenara göre
## konumlanan ama kendi sabit boşluğu olan öğeler (dokunmatik kontroller) içindir.
static func extra() -> Vector2:
	return Vector2(left - Ui.EDGE, right - Ui.EDGE)
