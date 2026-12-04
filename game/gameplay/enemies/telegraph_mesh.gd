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
	if stats.shape == EnemyStats.Shape.LINE:
		return _build_strip(stats)
	if stats.shape == EnemyStats.Shape.SUMMON:
		return _build_summon(stats)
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


## Dalış şeridi: düşmanın önünden uzanan dikdörtgen; dolgu boyuna dolar.
static func _build_strip(stats: EnemyStats) -> MeshInstance3D:
	var node := GroundFx.node(GroundFx.strip(stats.strike_range, stats.strike_half_width, FILL, 1), 0.04)
	node.visible = false
	node.add_child(GroundFx.node(
		GroundFx.strip_outline(stats.strike_range, stats.strike_half_width, OUTLINE_WIDTH, OUTLINE, 3), 0.02))
	var progress := GroundFx.node(GroundFx.strip(stats.strike_range, stats.strike_half_width, PROGRESS, 2), 0.01)
	progress.name = PROGRESS_NODE
	progress.set_meta(&"lengthwise", true)
	progress.scale = Vector3(1.0, 1.0, 0.001)
	node.add_child(progress)
	return node


## Çağırma: düşmanın çevresinde mor halka (hasar vermez, uyarıdır).
static func _build_summon(stats: EnemyStats) -> MeshInstance3D:
	var purple := Color(0.7, 0.45, 1.0, 0.18)
	var node := GroundFx.node(GroundFx.disc(stats.strike_range, purple, 1), 0.04)
	node.visible = false
	node.add_child(GroundFx.node(
		GroundFx.sector_outline(stats.strike_range, 180.0, OUTLINE_WIDTH, Color(0.75, 0.5, 1.0, 0.95), 3), 0.02))
	var progress := GroundFx.node(GroundFx.disc(stats.strike_range, Color(0.7, 0.45, 1.0, 0.3), 2), 0.01)
	progress.name = PROGRESS_NODE
	progress.scale = Vector3(0.001, 1.0, 0.001)
	node.add_child(progress)
	return node


## Hazırlığın ne kadarının geçtiğini (0-1) gösterir: iç katman merkezden büyür
## (şeritte boyuna uzar).
static func set_progress(node: MeshInstance3D, ratio: float) -> void:
	var progress := node.get_node_or_null(NodePath(PROGRESS_NODE)) as Node3D
	if progress == null:
		return
	var size := clampf(ratio, 0.001, 1.0)
	if progress.get_meta(&"lengthwise", false):
		progress.scale = Vector3(1.0, 1.0, size)
	else:
		progress.scale = Vector3(size, 1.0, size)
