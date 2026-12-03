class_name HudBadge
extends Control
## HUD'daki yuvarlak madalyon: koyu dış çizgi, parlak renkli yüz ve ortasında
## simge (ör. can çubuğunun başındaki kalp). Düğmelerin renk dilini kullanır
## ama basılmaz; alt kenarı yoktur.

var icon: Texture2D
var top_color: Color
var bottom_color: Color
## 1'den büyükse madalyon o oranda büyüyüp küçülerek nabız atar.
var pulse: float = 1.0:
	set(value):
		pulse = value
		queue_redraw()


func _init(icon_name: String, side: float, role: ButtonSkin.Role = ButtonSkin.Role.DANGER) -> void:
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon = Ui.icon(icon_name)
	set_role(role)


func set_role(role: ButtonSkin.Role) -> void:
	set_colors(ButtonSkin.color(role, "top"), ButtonSkin.color(role, "bottom"))


func set_colors(top: Color, bottom: Color) -> void:
	top_color = top
	bottom_color = bottom
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 * pulse
	var outline := maxf(2.0, roundf(radius * 0.14))
	draw_circle(center, radius, ButtonSkin.EDGE, true, -1.0, true)
	var face := radius - outline
	# Alt kısım koyu, üstü açık: hafif yukarı kaymış ikinci daire.
	draw_circle(center, face, bottom_color, true, -1.0, true)
	var lift := face * 0.16
	draw_circle(center - Vector2(0.0, lift), face - lift, top_color, true, -1.0, true)
	# Parlama.
	draw_circle(center + Vector2(-face * 0.34, -face * 0.4), face * 0.22, Color(1, 1, 1, 0.45), true, -1.0, true)
	if icon != null:
		var side := face * 1.25
		var rect := Rect2(center - Vector2(side, side) * 0.5 + Vector2(0.0, face * 0.04), Vector2(side, side))
		# İkonun altına koyu gölge, sonra beyaz ikon.
		draw_texture_rect(icon, Rect2(rect.position + Vector2(0.0, 2.0), rect.size), false, Color(ButtonSkin.EDGE, 0.45))
		draw_texture_rect(icon, rect, false, Color.WHITE)
