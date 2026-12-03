class_name WindowFrame
extends PanelContainer
## Pencere gövdesi: köşeleri kesik, kenarı yüzeyli "low poly" çerçeve. Kenar
## bandının her yüzü ışığa göre ayrı tondadır (üst açık, yanlar orta, alt koyu);
## içi iki tonlu düz bir yüzeydir. Altta pencereye kalınlık veren bir kenar ve
## yumuşak bir gölge vardır. Renkler WindowSkin'den gelir.
##
## İçerik, çerçevenin içinde `margins` kadar boşlukla durur.

const SHADOW_OFFSET: float = 12.0


func _init(margins: Vector4 = Vector4(36, 40, 36, 30)) -> void:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = margins.x
	style.content_margin_top = margins.y
	style.content_margin_right = margins.z
	style.content_margin_bottom = margins.w + WindowSkin.DROP
	add_theme_stylebox_override(&"panel", style)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var body := Rect2(Vector2.ZERO, Vector2(size.x, size.y - WindowSkin.DROP))
	if body.size.x < 2.0 * WindowSkin.CHAMFER or body.size.y < 2.0 * WindowSkin.CHAMFER:
		return
	var chamfer := WindowSkin.CHAMFER
	var edge := WindowSkin.color("edge")

	# Gölge, alt kalınlık ve dış çizgi.
	draw_colored_polygon(octagon(body.grow(2.0), chamfer, Vector2(0, WindowSkin.DROP + SHADOW_OFFSET)),
			Color(0.02, 0.03, 0.08, 0.35))
	var outline := WindowSkin.OUTLINE
	draw_colored_polygon(octagon(body.grow(outline), chamfer + outline * 0.4, Vector2(0, WindowSkin.DROP)), edge)
	draw_colored_polygon(octagon(body.grow(outline), chamfer + outline * 0.4), edge)
	draw_colored_polygon(octagon(body, chamfer, Vector2(0, WindowSkin.DROP)),
			WindowSkin.color("rim_dark").darkened(0.25))

	# Kenar bandı: her yüz kendi tonunda.
	var outer := octagon(body, chamfer)
	var rim := WindowSkin.RIM
	var inner_rect := body.grow(-rim)
	var inner := octagon(inner_rect, chamfer - rim * 0.41)
	var light := WindowSkin.color("rim_light")
	var mid := WindowSkin.color("rim_mid")
	var dark := WindowSkin.color("rim_dark")
	var tones: Array[Color] = [light, light.lerp(mid, 0.5), mid, mid.lerp(dark, 0.6),
			dark, mid.lerp(dark, 0.6), mid, light.lerp(mid, 0.5)]
	for i in 8:
		var j := (i + 1) % 8
		draw_colored_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), tones[i])
	# Yüzeyler arasındaki ince ayrım çizgileri.
	for i in 8:
		draw_line(outer[i], inner[i], Color(edge, 0.18), 1.5, true)

	# İç yüzey: üstü açık, alt kısmı eğik bir çizgiyle ayrılmış biraz koyu ton.
	draw_colored_polygon(inner, WindowSkin.color("face"))
	var split := PackedVector2Array([
		Vector2(inner_rect.position.x - 2.0, inner_rect.position.y + inner_rect.size.y * 0.58),
		Vector2(inner_rect.end.x + 2.0, inner_rect.position.y + inner_rect.size.y * 0.44),
		Vector2(inner_rect.end.x + 2.0, inner_rect.end.y + 2.0),
		Vector2(inner_rect.position.x - 2.0, inner_rect.end.y + 2.0)])
	for part in Geometry2D.intersect_polygons(inner, split):
		draw_colored_polygon(part, WindowSkin.color("face_shade"))
	# İç kenara koyu ince çizgi: yüzey kenarın altında, gömülü dursun.
	var line := inner.duplicate()
	line.append(inner[0])
	draw_polyline(line, Color(edge, 0.35), 2.0, true)


## Kesik köşeli dikdörtgen (sekizgen), saat yönünde, üst kenardan başlar.
static func octagon(rect: Rect2, chamfer: float, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var c := minf(chamfer, minf(rect.size.x, rect.size.y) * 0.5)
	var p := rect.position + offset
	var e := rect.end + offset
	return PackedVector2Array([
		Vector2(p.x + c, p.y), Vector2(e.x - c, p.y),
		Vector2(e.x, p.y + c), Vector2(e.x, e.y - c),
		Vector2(e.x - c, e.y), Vector2(p.x + c, e.y),
		Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])
