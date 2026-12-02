class_name TelegraphMesh
extends RefCounted
## Düşman saldırılarının yerdeki uyarı alanlarını (telegraph) arketipin
## sayılarından üretir. Böylece ekranda görünen kırmızı alan, sunucunun hasar
## verdiği alanla her zaman aynıdır.
##
## Görünüm: soluk kırmızı zemin, belirgin kenar çizgisi ve vuruş yaklaştıkça
## merkezden dışa dolan koyu katman (oyuncu ne kadar süresi kaldığını görür).

const FILL: Color = Color(1.0, 0.29, 0.24, 0.2)
const OUTLINE: Color = Color(1.0, 0.29, 0.24, 0.95)
const PROGRESS: Color = Color(1.0, 0.29, 0.24, 0.34)
const OUTLINE_WIDTH: float = 0.09
const PROGRESS_NODE: StringName = &"Progress"


## Arketipin vuruş alanına uyan görsel düğüm. Yay, düşmanın `Visual` düğümünün
## altına (ileri: -Z) eklenmelidir; daire `top_level` olur ve nişan noktasına konur.
static func build(stats: EnemyStats) -> MeshInstance3D:
	var half_angle := 180.0 if stats.shape == EnemyStats.Shape.CIRCLE else stats.strike_half_angle_deg
	var node := GroundFx.node(GroundFx.sector(stats.strike_range, half_angle, FILL, 1), 0.04)
	node.visible = false
	if stats.shape == EnemyStats.Shape.CIRCLE:
		node.top_level = true

	var outline := GroundFx.node(
		GroundFx.sector_outline(stats.strike_range, half_angle, OUTLINE_WIDTH, OUTLINE, 3), 0.02)
	node.add_child(outline)

	var progress := GroundFx.node(GroundFx.sector(stats.strike_range, half_angle, PROGRESS, 2), 0.01)
	progress.name = PROGRESS_NODE
	progress.scale = Vector3(0.001, 1.0, 0.001)
	node.add_child(progress)
	return node


## Hazırlığın ne kadarının geçtiğini (0-1) gösterir: iç katman merkezden büyür.
static func set_progress(node: MeshInstance3D, ratio: float) -> void:
	var progress := node.get_node_or_null(NodePath(PROGRESS_NODE)) as Node3D
	if progress == null:
		return
	var size := clampf(ratio, 0.001, 1.0)
	progress.scale = Vector3(size, 1.0, size)
