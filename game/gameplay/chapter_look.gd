class_name ChapterLook
extends Node
## Oynanan av bölümüne göre arenanın havasını ayarlar: zemin rengi, sis ve
## güneş ışığının rengi (bkz. chapters.json: ground_tint, fog_color,
## fog_density, light_color). Yalnızca görseldir; bölüm HuntDirector'dan
## eşitlenir. Alanı olmayan bölüm, sahnedeki varsayılan görünümü kullanır.
## Haritanın teması (zemin dokuları, süsler) MapScenery'de, engeller ArenaMap'te.

@export var world: WorldEnvironment
@export var light: DirectionalLight3D
@export var scenery: MapScenery

var _shown: int = -1
var _base_light: Color
var _base_background: Color
var _base_grass: Color = Color(0.9, 0.8, 1.0)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_base_light = light.light_color
	_base_background = world.environment.background_color


func _process(_delta: float) -> void:
	var hunt := HuntDirector.current
	var chapter := hunt.chapter if hunt != null else 0
	# Düelloda ilk bölümün (orman) görünümü kullanılır.
	if DuelDirector.is_on():
		chapter = 0
	if chapter == _shown:
		return
	_shown = chapter
	scenery.set_theme(HuntChapters.map_name(chapter))
	var ground := scenery.find_child("Ground", true, false) as MeshInstance3D
	if ground != null:
		_apply(chapter, ground)


func _apply(chapter: int, ground: MeshInstance3D) -> void:
	var env := world.environment
	var fog_density := HuntChapters.number(chapter, "fog_density", 0.0)
	env.fog_enabled = fog_density > 0.0
	if env.fog_enabled:
		env.fog_light_color = HuntChapters.color(chapter, "fog_color", Color.WHITE)
		env.fog_density = fog_density
		env.fog_sky_affect = 1.0
	env.background_color = HuntChapters.color(chapter, "fog_color", _base_background) \
		if env.fog_enabled else _base_background
	light.light_color = HuntChapters.color(chapter, "light_color", _base_light)
	var material := (ground.mesh as PlaneMesh).material as ShaderMaterial
	var tint := HuntChapters.color(chapter, "ground_tint", Color.WHITE)
	var base: Color = MapScenery.THEMES.get(HuntChapters.map_name(chapter), {}).get("grass_tint", _base_grass)
	material.set_shader_parameter(&"grass_tint", Vector3(base.r * tint.r, base.g * tint.g, base.b * tint.b))
	print("[look] bölüm görünümü: %s" % HuntChapters.display_name(chapter))
