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

var _shown: String = ""
## Kuzgun Kapışı'nın havasını aldığı bölüm (Kum Harabeleri).
const SHOWDOWN_LOOK_CHAPTER: int = 4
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
	var tower := hunt != null and hunt.tower
	# Düelloda ilk bölümün (orman) görünümü kullanılır.
	var showdown := ShowdownDirector.is_on()
	if DuelDirector.is_on():
		chapter = 0
		tower = false
	# Kuzgun Kapışı: Kum Harabeleri'nin havası, kendi büyük haritası.
	if showdown:
		chapter = SHOWDOWN_LOOK_CHAPTER
	var map := "showdown" if showdown else (TowerRules.map_name() if tower else HuntChapters.map_name(chapter))
	var key := "%s/%d" % [map, -1 if tower else chapter]
	if key == _shown:
		return
	_shown = key
	scenery.set_theme(map)
	var ground := scenery.find_child("Ground", true, false) as MeshInstance3D
	if ground != null:
		_apply(_look(chapter, tower), map, ground)
	print("[look] görünüm: %s" % ("Karga Kulesi" if tower else HuntChapters.display_name(chapter)))


## Havanın ayarları: kulede tower.json "look", avda bölümün alanları.
static func _look(chapter: int, tower: bool) -> Dictionary:
	if tower:
		return TowerRules.table().get("look", {})
	return HuntChapters.chapter(chapter)


func _apply(look: Dictionary, map: String, ground: MeshInstance3D) -> void:
	var env := world.environment
	var fog_density := float(look.get("fog_density", 0.0))
	env.fog_enabled = fog_density > 0.0
	var fog_color := Color.from_string(str(look.get("fog_color", "")), Color.WHITE)
	if env.fog_enabled:
		env.fog_light_color = fog_color
		env.fog_density = fog_density
		env.fog_sky_affect = 1.0
	env.background_color = fog_color if env.fog_enabled else _base_background
	light.light_color = Color.from_string(str(look.get("light_color", "")), _base_light)
	var material := (ground.mesh as PlaneMesh).material as ShaderMaterial
	var tint := Color.from_string(str(look.get("ground_tint", "")), Color.WHITE)
	var base: Color = MapScenery.THEMES.get(map, {}).get("grass_tint", _base_grass)
	material.set_shader_parameter(&"grass_tint", Vector3(base.r * tint.r, base.g * tint.g, base.b * tint.b))
