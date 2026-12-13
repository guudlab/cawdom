class_name MapScenery
extends Node3D
## Haritanın görseli. Engelleri ArenaMap'teki listeden kurar; böylece görünen
## kaya ile çarpılan kaya hep aynı yerdedir. Çit ve dış ağaçlar yalnızca süstür.
## Oyun kuralı içermez; ekransız (headless) sunucuda hiçbir şey kurmaz.
##
## Temalar: orman (bölüm 1, düello), bataklık (2), karlı geçit (3), kanyon (4),
## çöl harabeleri (5) ve çürük koru (6). Tema bölüm
## verisindeki "map" alanından gelir; ChapterLook değişince `set_theme` çağırır
## ve sahne baştan kurulur. Engeller ArenaMap'in o temadaki yerleşimidir.
##
## Zemin dokuları Meshy (nano-banana) ile üretilip döşenebilir yapıldı; maskeler
## hâlâ tools/gen_ground.py ile üretilir.

const MODELS: Dictionary = {
	ArenaMap.Kind.ROCK: preload("res://assets/environment/env_rock_big_a.glb"),
	ArenaMap.Kind.TREE: preload("res://assets/environment/env_tree_oak_a.glb"),
	ArenaMap.Kind.HUT: preload("res://assets/environment/env_hut_crow_a.glb"),
	ArenaMap.Kind.CHEST: preload("res://assets/props/prop_chest_small.glb"),
	ArenaMap.Kind.PINE: preload("res://assets/environment/env_tree_pine_a.glb"),
	ArenaMap.Kind.THORN_TREE: preload("res://assets/environment/env_tree_thorn_a.glb"),
	ArenaMap.Kind.STUMP: preload("res://assets/environment/env_stump_a.glb"),
	ArenaMap.Kind.LOG: preload("res://assets/environment/env_log_fallen_a.glb"),
	# Ücretsiz (CC0) paketlerden; kaynaklar game/assets/LICENSES-CC0.md'de.
	ArenaMap.Kind.TENT: preload("res://assets/environment/env_tent_a.glb"),
	ArenaMap.Kind.PILLAR: preload("res://assets/environment/env_ruin_pillar_a.glb"),
	ArenaMap.Kind.PILLAR_BROKEN: preload("res://assets/environment/env_ruin_pillar_b.glb"),
	ArenaMap.Kind.BARREL: preload("res://assets/props/prop_barrel.glb"),
	ArenaMap.Kind.CRATE: preload("res://assets/props/prop_crate_a.glb"),
	# Bataklık (Quaternius Stylized Nature MegaKit, CC0).
	ArenaMap.Kind.DEAD_TREE: preload("res://assets/environment/marsh/env_marsh_deadtree_a.glb"),
	ArenaMap.Kind.DEAD_TREE_TALL: preload("res://assets/environment/marsh/env_marsh_deadtree_b.glb"),
	ArenaMap.Kind.MARSH_ROCK: preload("res://assets/environment/marsh/env_marsh_rock_a.glb"),
	ArenaMap.Kind.MARSH_ROCK_FLAT: preload("res://assets/environment/marsh/env_marsh_rock_b.gltf"),
	# Donmuş Geçit (aynı paket; dokular karlı olacak şekilde açıldı).
	ArenaMap.Kind.FROST_PINE: preload("res://assets/environment/frost/env_frost_pine_a.glb"),
	ArenaMap.Kind.FROST_PINE_TALL: preload("res://assets/environment/frost/env_frost_pine_b.glb"),
	ArenaMap.Kind.ICE_ROCK: preload("res://assets/environment/frost/env_frost_rock_a.glb"),
	ArenaMap.Kind.ICE_ROCK_BIG: preload("res://assets/environment/frost/env_frost_rock_b.glb"),
	# Kor Kanyonu (Kenney Nature Kit ve Quaternius, CC0; renkleri tools/glb_recolor.py ile).
	ArenaMap.Kind.BASALT_ROCK: preload("res://assets/environment/marsh/env_marsh_rock_a.glb"),
	ArenaMap.Kind.BASALT_SPIRE: preload(CANYON + "env_canyon_rock_tallB.glb"),
	ArenaMap.Kind.CHARRED_TREE: preload("res://assets/environment/marsh/env_marsh_deadtree_a.glb"),
	# Kum Harabeleri (Kenney Nature Kit, CC0; kum rengine boyandı).
	ArenaMap.Kind.STATUE_HEAD: preload(DESERT + "env_desert_statue_head.glb"),
	ArenaMap.Kind.RUIN_WALL: preload(COVER + "env_cover_wall_cracked.glb"),
	ArenaMap.Kind.CACTUS_PLANT: preload(DESERT + "env_desert_cactus_tall.glb"),
	ArenaMap.Kind.DESERT_ROCK: preload(DESERT + "env_desert_cliff_a.glb"),
	ArenaMap.Kind.PALM: preload(DESERT + "env_desert_palm_a.glb"),
	# Çürük Koru (Kenney Nature Kit ve Quaternius, CC0; mor tonlara boyandı).
	ArenaMap.Kind.GIANT_MUSHROOM: preload(MARSH + "env_marsh_mushroom.glb"),
	ArenaMap.Kind.TWISTED_TREE: preload("res://assets/environment/marsh/env_marsh_deadtree_b.glb"),
	ArenaMap.Kind.GROVE_ROCK: preload(GROVE + "env_grove_stone_a.glb"),
	# Karga Kulesi tepesi (Kenney Graveyard Kit, CC0).
	ArenaMap.Kind.OBELISK: preload(ABYSS + "env_abyss_pillar_obelisk.glb"),
	ArenaMap.Kind.CRYPT: preload(ABYSS + "env_abyss_crypt_small.glb"),
	ArenaMap.Kind.GRAVESTONE: preload(ABYSS + "env_abyss_gravestone_decorative.glb"),
	ArenaMap.Kind.ALTAR: preload(ABYSS + "env_abyss_altar_stone.glb"),
	ArenaMap.Kind.COFFIN: preload(ABYSS + "env_abyss_coffin_old.glb"),
	ArenaMap.Kind.BRAZIER: preload(ABYSS + "env_abyss_column_large.glb"),
	ArenaMap.Kind.BONE_ROCK: preload(ABYSS + "env_abyss_rocks_tall.glb"),
	# Kapışma siperleri (KayKit Dungeon Remastered, CC0; kum rengine boyanır).
	ArenaMap.Kind.COVER_WALL: preload(COVER + "env_cover_wall.glb"),
	ArenaMap.Kind.COVER_WALL_BROKEN: preload(COVER + "env_cover_wall_broken.glb"),
	ArenaMap.Kind.COVER_WALL_CRACKED: preload(COVER + "env_cover_wall_cracked.glb"),
	ArenaMap.Kind.COVER_PILLAR: preload(COVER + "env_cover_pillar.glb"),
	ArenaMap.Kind.COVER_BARRIER: preload(COVER + "env_cover_barrier.glb"),
	ArenaMap.Kind.COVER_CRATES: preload(COVER + "env_cover_crates_stacked.glb"),
}
## Gerçek boyutlu (metre) gelen modellerin doğal ölçüsü: boy ya da yarıçap bu
## sayıya bölünerek ölçek bulunur. Listede olmayanlar ~1 birimdir.
const NATIVE_SIZE: Dictionary = {
	ArenaMap.Kind.DEAD_TREE: 9.5,
	ArenaMap.Kind.DEAD_TREE_TALL: 13.3,
	ArenaMap.Kind.MARSH_ROCK: 1.6,
	ArenaMap.Kind.MARSH_ROCK_FLAT: 1.5,
	ArenaMap.Kind.FROST_PINE: 7.06,
	ArenaMap.Kind.FROST_PINE_TALL: 9.94,
	ArenaMap.Kind.ICE_ROCK: 1.6,
	ArenaMap.Kind.ICE_ROCK_BIG: 1.75,
	ArenaMap.Kind.BASALT_ROCK: 1.6,
	ArenaMap.Kind.BASALT_SPIRE: 0.88,
	ArenaMap.Kind.CHARRED_TREE: 9.5,
	ArenaMap.Kind.CACTUS_PLANT: 0.75,
	ArenaMap.Kind.PALM: 1.51,
	ArenaMap.Kind.GIANT_MUSHROOM: 0.46,
	ArenaMap.Kind.TWISTED_TREE: 13.3,
	ArenaMap.Kind.GROVE_ROCK: 0.77,
	ArenaMap.Kind.OBELISK: 1.01,
	ArenaMap.Kind.GRAVESTONE: 0.9,
	ArenaMap.Kind.BRAZIER: 1.13,
	# KayKit duvarları 4x4x1 m gelir; 0,5 ölçekte 2 m uzunluk, 2 m boy.
	ArenaMap.Kind.RUIN_WALL: 4.0,
	ArenaMap.Kind.COVER_WALL: 4.0,
	ArenaMap.Kind.COVER_WALL_BROKEN: 4.0,
	ArenaMap.Kind.COVER_WALL_CRACKED: 4.0,
	ArenaMap.Kind.COVER_PILLAR: 4.0,
	ArenaMap.Kind.COVER_BARRIER: 1.1,
	ArenaMap.Kind.COVER_CRATES: 2.14,
}
const FENCE: PackedScene = preload("res://assets/environment/env_fence_wood_a.glb")
const FENCE_BROKEN: PackedScene = preload("res://assets/environment/env_fence_broken_a.glb")
const BUSH: PackedScene = preload("res://assets/environment/env_bush_round_a.glb")
const ROCK_SMALL: PackedScene = preload("res://assets/environment/env_rock_small_a.glb")
const GRASS: PackedScene = preload("res://assets/environment/env_grass_tuft_a.glb")
const FLOWERS: PackedScene = preload("res://assets/environment/env_flowers_a.glb")
const MUSHROOMS: PackedScene = preload("res://assets/environment/env_mushroom_a.glb")

## Modeller yaklaşık 1 birim gelir (orman parçaları tam 1 birim boyunda, pivot
## tabanda). Kaya, kulübe ve sandık çarpışma yarıçapına göre; diğerleri
## sabit boyda (metre) ölçeklenir.
const SCALE_PER_RADIUS: Dictionary = {
	ArenaMap.Kind.ROCK: 1.5,
	ArenaMap.Kind.HUT: 1.9,
	ArenaMap.Kind.CHEST: 2.0,
	ArenaMap.Kind.MARSH_ROCK: 1.2,
	ArenaMap.Kind.MARSH_ROCK_FLAT: 1.25,
	ArenaMap.Kind.ICE_ROCK: 1.2,
	ArenaMap.Kind.ICE_ROCK_BIG: 1.2,
	ArenaMap.Kind.BASALT_ROCK: 1.3,
	ArenaMap.Kind.STATUE_HEAD: 2.0,
	ArenaMap.Kind.DESERT_ROCK: 2.0,
	ArenaMap.Kind.GROVE_ROCK: 2.2,
	ArenaMap.Kind.CRYPT: 1.5,
	ArenaMap.Kind.ALTAR: 2.0,
	ArenaMap.Kind.COFFIN: 2.6,
	ArenaMap.Kind.BONE_ROCK: 2.0,
}
const HEIGHT: Dictionary = {
	ArenaMap.Kind.TREE: 3.6,
	ArenaMap.Kind.PINE: 4.5,
	ArenaMap.Kind.THORN_TREE: 3.5,
	ArenaMap.Kind.STUMP: 0.75,
	ArenaMap.Kind.LOG: 1.0,
	ArenaMap.Kind.TENT: 1.8,
	ArenaMap.Kind.PILLAR: 2.6,
	ArenaMap.Kind.PILLAR_BROKEN: 2.0,
	ArenaMap.Kind.BARREL: 0.9,
	ArenaMap.Kind.CRATE: 0.8,
	ArenaMap.Kind.DEAD_TREE: 4.2,
	ArenaMap.Kind.DEAD_TREE_TALL: 5.4,
	ArenaMap.Kind.FROST_PINE: 4.6,
	ArenaMap.Kind.FROST_PINE_TALL: 6.0,
	ArenaMap.Kind.BASALT_SPIRE: 2.6,
	ArenaMap.Kind.CHARRED_TREE: 3.8,
	ArenaMap.Kind.RUIN_WALL: 2.0,
	ArenaMap.Kind.COVER_WALL: 2.0,
	ArenaMap.Kind.COVER_WALL_BROKEN: 2.0,
	ArenaMap.Kind.COVER_WALL_CRACKED: 2.0,
	ArenaMap.Kind.COVER_PILLAR: 2.0,
	ArenaMap.Kind.COVER_BARRIER: 0.55,
	ArenaMap.Kind.COVER_CRATES: 1.3,
	ArenaMap.Kind.CACTUS_PLANT: 2.0,
	ArenaMap.Kind.PALM: 4.2,
	ArenaMap.Kind.GIANT_MUSHROOM: 3.0,
	ArenaMap.Kind.TWISTED_TREE: 5.0,
	ArenaMap.Kind.OBELISK: 3.4,
	ArenaMap.Kind.GRAVESTONE: 1.5,
	ArenaMap.Kind.BRAZIER: 1.5,
}
## Yürünebilir süsler: model, adet, boy aralığı (metre). Konumlar sabit bir
## formülden gelir; engellerin üstüne düşenler atlanır.
const DECOR: Array[Dictionary] = [
	{"model": GRASS, "count": 22, "min": 0.35, "max": 0.5},
	{"model": FLOWERS, "count": 10, "min": 0.3, "max": 0.4},
	{"model": MUSHROOMS, "count": 6, "min": 0.4, "max": 0.6},
	{"model": ROCK_SMALL, "count": 8, "min": 0.3, "max": 0.45},
	{"model": BUSH, "count": 8, "min": 0.8, "max": 1.1, "tint": Color(0.82, 0.86, 0.78)},
]
## Kulübenin önündeki kırık çit parçaları: x, z, dönüş (derece).
const BROKEN_FENCE: Array[Vector3] = [
	Vector3(-12.2, -6.8, 10.0), Vector3(-6.4, -12.6, 95.0), Vector3(-8.8, -7.6, 50.0),
]
const BROKEN_FENCE_HEIGHT: float = 1.0
## Kampın yürünebilir parçaları (CC0): model, x, z, dönüş (derece), boy (metre).
const CAMP_PROPS: Array[Dictionary] = [
	{"model": preload("res://assets/props/prop_campfire_stones.glb"), "x": -9.2, "z": 9.4, "turn": 0.0, "size": 0.16},
	{"model": preload("res://assets/props/prop_campfire_logs.glb"), "x": -9.2, "z": 9.4, "turn": 25.0, "size": 0.18},
	{"model": preload("res://assets/environment/env_log_stack_a.glb"), "x": -12.8, "z": 7.6, "turn": 80.0, "size": 0.7},
	{"model": preload("res://assets/props/prop_signpost_a.glb"), "x": -5.2, "z": 5.0, "turn": 35.0, "size": 1.4},
]
## Meşe yaprağı ve kaya yosunu gün ışığında fazla parlıyor; zeminle uyumlu
## olsun diye kısılır.
const TINT: Dictionary = {
	ArenaMap.Kind.TREE: Color(0.78, 0.82, 0.72),
	ArenaMap.Kind.PINE: Color(0.84, 0.88, 0.8),
	ArenaMap.Kind.ROCK: Color(0.78, 0.8, 0.74),
	ArenaMap.Kind.MARSH_ROCK: Color(0.66, 0.7, 0.62),
	ArenaMap.Kind.MARSH_ROCK_FLAT: Color(0.66, 0.7, 0.62),
	ArenaMap.Kind.BASALT_ROCK: Color(0.6, 0.38, 0.32),
	ArenaMap.Kind.CHARRED_TREE: Color(0.3, 0.22, 0.2),
	ArenaMap.Kind.TWISTED_TREE: Color(0.5, 0.4, 0.58),
	ArenaMap.Kind.GIANT_MUSHROOM: Color(0.78, 0.6, 0.9),
	ArenaMap.Kind.PILLAR: Color(1.0, 0.92, 0.78),
	ArenaMap.Kind.PILLAR_BROKEN: Color(1.0, 0.92, 0.78),
	ArenaMap.Kind.OBELISK: Color(0.55, 0.42, 0.55),
	ArenaMap.Kind.CRYPT: Color(0.62, 0.5, 0.6),
	ArenaMap.Kind.GRAVESTONE: Color(0.66, 0.56, 0.64),
	ArenaMap.Kind.ALTAR: Color(0.6, 0.38, 0.42),
	ArenaMap.Kind.COFFIN: Color(0.7, 0.5, 0.5),
	ArenaMap.Kind.BRAZIER: Color(0.5, 0.4, 0.5),
	ArenaMap.Kind.BONE_ROCK: Color(0.4, 0.32, 0.38),
	ArenaMap.Kind.RUIN_WALL: SAND_STONE,
	ArenaMap.Kind.COVER_WALL: SAND_STONE,
	ArenaMap.Kind.COVER_WALL_BROKEN: SAND_STONE,
	ArenaMap.Kind.COVER_WALL_CRACKED: SAND_STONE,
	ArenaMap.Kind.COVER_PILLAR: SAND_STONE,
	ArenaMap.Kind.COVER_BARRIER: SAND_STONE,
}
## Kapışma çalılıklarının rengi (çölde biraz sararmış yeşil).
const BUSH_TINT: Color = Color(0.86, 0.92, 0.7)
## Kapışma taş duvarlarının kum tonu (KayKit'in gri taşı çöle uysun diye).
const SAND_STONE: Color = Color(1.0, 0.86, 0.66)
const FENCE_SCALE: float = 1.7
## Çit, karakterlerin yürüyebildiği sınırın bu kadar dışındadır (metre).
const FENCE_MARGIN: float = 0.7
const OUTER_TREE_COUNT: int = 24
## Ağaç tacının yatay yarıçapı, boyun oranı olarak (model ölçümünden).
const CANOPY_RADIUS: Dictionary = {
	ArenaMap.Kind.TREE: 0.55,
	ArenaMap.Kind.PINE: 0.45,
	ArenaMap.Kind.THORN_TREE: 0.5,
	ArenaMap.Kind.DEAD_TREE: 0.35,
	ArenaMap.Kind.DEAD_TREE_TALL: 0.3,
	ArenaMap.Kind.FROST_PINE: 0.25,
	ArenaMap.Kind.FROST_PINE_TALL: 0.22,
}
## Taç ile çit arasında bırakılan boşluk (metre).
const OUTER_TREE_GAP: float = 0.3
## Dış halkadaki ağaçlar bu sırayla döner (meşe ağırlıklı, arada çam ve diken).
const OUTER_TREE_KINDS: Array[int] = [
	ArenaMap.Kind.TREE, ArenaMap.Kind.PINE, ArenaMap.Kind.TREE, ArenaMap.Kind.PINE, ArenaMap.Kind.THORN_TREE,
]
const GROUND_SHADER: Shader = preload("res://assets/environment/ground/ground.gdshader")
const GROUND_GRASS: Texture2D = preload("res://assets/environment/ground/ground_grass.png")
const GROUND_PATH: Texture2D = preload("res://assets/environment/ground/ground_path.png")
const GROUND_MASK: Texture2D = preload("res://assets/environment/ground/ground_mask.png")

const MARSH: String = "res://assets/environment/marsh/"
const CANYON: String = "res://assets/environment/canyon/"
const FROST: String = "res://assets/environment/frost/"
const DESERT: String = "res://assets/environment/desert/"
const GROVE: String = "res://assets/environment/grove/"
const ABYSS: String = "res://assets/environment/abyss/"
const COVER: String = "res://assets/environment/cover/"
## Tema: zemin dokuları, süsler, dış halka ağaçları, çit rengi ve tema
## parçaları. Süslerde "native": modelin doğal boyu (metre; yoksa 1).
## "grass_tint": zeminin renk ayarı (ChapterLook bölüm renk ayarıyla çarpar).
## "pools": yürünür birikintiler (x, z, yarıçap x, yarıçap z), "pool_color"
## rengi, "lilies" üstlerinde nilüfer olup olmadığı. "camp": kırık çit ve kamp.
## "walls": çit yerine sınır duvarı, modelleri "wall_models" (yoksa kanyon
## kayaları); "lava": blok dikdörtgenleri lav nehri; "block_props": blok
## dikdörtgenleri mantar ve taş sırası.
const THEMES: Dictionary = {
	"forest": {
		"ground": [GROUND_GRASS, GROUND_PATH, GROUND_MASK],
		"decor": DECOR,
		"outer": OUTER_TREE_KINDS,
		"outer_tint": Color.WHITE,
		"fence_tint": Color.WHITE,
		"camp": true,
	},
	"marsh": {
		"ground": [
			preload("res://assets/environment/ground/marsh_moss.png"),
			preload("res://assets/environment/ground/marsh_mud.png"),
			preload("res://assets/environment/ground/marsh_mask.png"),
		],
		"decor": [
			{"model": preload(MARSH + "env_marsh_reeds.glb"), "native": 1.67, "count": 26, "min": 0.8, "max": 1.2},
			{"model": preload(MARSH + "env_marsh_fern.gltf"), "native": 0.84, "count": 10, "min": 0.45, "max": 0.65,
				"tint": Color(0.62, 0.72, 0.56)},
			{"model": preload(MARSH + "env_marsh_mushroom.glb"), "native": 0.46, "count": 8, "min": 0.3, "max": 0.45},
			{"model": preload(MARSH + "env_marsh_shelf_mushroom.gltf"), "native": 0.77, "count": 4, "min": 0.4, "max": 0.55},
			{"model": ROCK_SMALL, "count": 6, "min": 0.3, "max": 0.45, "tint": Color(0.7, 0.74, 0.66)},
		],
		"outer": [ArenaMap.Kind.PINE, ArenaMap.Kind.THORN_TREE, ArenaMap.Kind.PINE, ArenaMap.Kind.DEAD_TREE_TALL,
			ArenaMap.Kind.THORN_TREE],
		"outer_tint": Color(0.62, 0.7, 0.62),
		"fence_tint": Color(0.62, 0.62, 0.56),
		"pools": MARSH_POOLS,
		"pool_color": Color(0.2, 0.32, 0.3, 0.78),
		"lilies": true,
	},
	"frost": {
		"ground": [
			preload("res://assets/environment/ground/frost_snow.png"),
			preload("res://assets/environment/ground/frost_ice.png"),
			preload("res://assets/environment/ground/frost_mask.png"),
		],
		"grass_tint": Color(0.84, 0.87, 0.93),
		"decor": [
			{"model": preload(FROST + "env_frost_grass.gltf"), "count": 18, "min": 0.35, "max": 0.55},
			{"model": preload(FROST + "env_frost_pebble.gltf"), "native": 0.1, "count": 12, "min": 0.12, "max": 0.2},
			{"model": ROCK_SMALL, "count": 8, "min": 0.3, "max": 0.5, "tint": Color(0.82, 0.88, 0.96)},
		],
		"outer": [ArenaMap.Kind.FROST_PINE, ArenaMap.Kind.FROST_PINE_TALL, ArenaMap.Kind.FROST_PINE,
			ArenaMap.Kind.DEAD_TREE_TALL],
		"outer_tint": Color(0.86, 0.9, 0.96),
		"fence_tint": Color(0.78, 0.8, 0.86),
		"pools": FROST_POOLS,
		"pool_color": Color(0.72, 0.86, 0.96, 0.7),
		"lilies": false,
	},
	# Kor Kanyonu: uzun harita. Çit ve dış ağaç yerine kanyon duvarları, lav
	# nehirleri ve köprüler (bkz. ArenaMap.CANYON_BLOCKS). Zemin maskesi
	# haritanın ortasına kaydırılır (tools/gen_ground.py ile aynı sayılar).
	"canyon": {
		"ground": [
			preload("res://assets/environment/ground/canyon_ash.png"),
			preload("res://assets/environment/ground/canyon_path.png"),
			preload("res://assets/environment/ground/canyon_mask.png"),
		],
		"mask_center": Vector2(0.0, -26.0),
		"mask_extent": 42.0,
		"grass_tint": Color(1.0, 0.94, 0.92),
		"decor": [
			{"model": preload(CANYON + "env_canyon_pebble.glb"), "native": 0.19, "count": 40, "min": 0.15, "max": 0.35},
			{"model": ROCK_SMALL, "count": 16, "min": 0.3, "max": 0.5, "tint": Color(0.5, 0.36, 0.32)},
			{"model": GRASS, "count": 26, "min": 0.3, "max": 0.45, "tint": Color(0.55, 0.42, 0.32)},
		],
		"outer": [],
		"walls": true,
		"lava": true,
	},
	# Kum Harabeleri: açık çöl. Kenarlarda kumtaşı kayalıklar, ortada taş
	# döşeli meydan, güneydoğuda vaha (iyileştirir; bkz. ArenaMap.HEALS).
	"desert": {
		"ground": [
			preload("res://assets/environment/ground/desert_sand.png"),
			preload("res://assets/environment/ground/desert_paving.png"),
			preload("res://assets/environment/ground/desert_mask.png"),
		],
		"mask_center": Vector2(0.0, 0.0),
		"mask_extent": 28.0,
		"grass_tint": Color(1.0, 0.95, 0.86),
		"decor": [
			{"model": preload(DESERT + "env_desert_pebble.glb"), "native": 0.19, "count": 40, "min": 0.15, "max": 0.32},
			{"model": preload(DESERT + "env_desert_cactus_short.glb"), "native": 0.53, "count": 12, "min": 0.5, "max": 0.8},
			{"model": ROCK_SMALL, "count": 14, "min": 0.3, "max": 0.5, "tint": Color(0.95, 0.8, 0.6)},
			{"model": GRASS, "count": 24, "min": 0.3, "max": 0.45, "tint": Color(0.9, 0.78, 0.45)},
		],
		"outer": [],
		"walls": true,
		"wall_models": [
			{"model": preload(DESERT + "env_desert_cliff_a.glb"), "native": Vector3(0.98, 1.0, 0.68)},
			{"model": preload(DESERT + "env_desert_cliff_b.glb"), "native": Vector3(0.46, 0.78, 0.44)},
			{"model": preload(DESERT + "env_desert_cliff_d.glb"), "native": Vector3(0.77, 0.43, 1.0)},
			{"model": preload(DESERT + "env_desert_palm_b.glb"), "native": Vector3(0.94, 1.38, 1.0)},
			{"model": preload(DESERT + "env_desert_cliff_a.glb"), "native": Vector3(0.98, 1.0, 0.68)},
		],
		"pools": DESERT_POOLS,
		"pool_color": Color(0.2, 0.62, 0.66, 0.82),
		"lilies": true,
	},
	# Kuzgun Kapışı: Kum Harabeleri'nin dokularıyla 60x60 metrelik tekli
	# kapışma haritası (engeller ArenaMap.SHOWDOWN_OBSTACLES, havuz yok).
	"showdown": {
		"ground": [
			preload("res://assets/environment/ground/desert_sand.png"),
			preload("res://assets/environment/ground/desert_paving.png"),
			preload("res://assets/environment/ground/desert_mask.png"),
		],
		"mask_center": Vector2(0.0, 0.0),
		"mask_extent": 34.0,
		"grass_tint": Color(1.0, 0.95, 0.86),
		"decor": [
			{"model": preload(DESERT + "env_desert_pebble.glb"), "native": 0.19, "count": 72, "min": 0.15, "max": 0.32},
			{"model": preload(DESERT + "env_desert_cactus_short.glb"), "native": 0.53, "count": 21, "min": 0.5, "max": 0.8},
			{"model": ROCK_SMALL, "count": 25, "min": 0.3, "max": 0.5, "tint": Color(0.95, 0.8, 0.6)},
			{"model": GRASS, "count": 43, "min": 0.3, "max": 0.45, "tint": Color(0.9, 0.78, 0.45)},
		],
		"outer": [],
		"walls": true,
		"wall_models": [
			{"model": preload(DESERT + "env_desert_cliff_a.glb"), "native": Vector3(0.98, 1.0, 0.68)},
			{"model": preload(DESERT + "env_desert_cliff_b.glb"), "native": Vector3(0.46, 0.78, 0.44)},
			{"model": preload(DESERT + "env_desert_cliff_d.glb"), "native": Vector3(0.77, 0.43, 1.0)},
			{"model": preload(DESERT + "env_desert_palm_b.glb"), "native": Vector3(0.94, 1.38, 1.0)},
			{"model": preload(DESERT + "env_desert_cliff_a.glb"), "native": Vector3(0.98, 1.0, 0.68)},
		],
	},
	# Çürük Koru: merkez + iki yan oda + boss odası. Odaların arası dev mantar
	# ve taş sıralarıyla örülü (ArenaMap.GROVE_BLOCKS); kapılar açık kalır.
	"grove": {
		"ground": [
			preload("res://assets/environment/ground/grove_moss.png"),
			preload("res://assets/environment/ground/grove_stone.png"),
			preload("res://assets/environment/ground/grove_mask.png"),
		],
		"mask_center": Vector2(0.0, -12.0),
		"mask_extent": 30.0,
		"grass_tint": Color(0.86, 0.82, 0.96),
		"decor": [
			{"model": preload(GROVE + "env_grove_mushroom_b.glb"), "native": 0.25, "count": 20, "min": 0.3, "max": 0.6},
			{"model": preload(GROVE + "env_grove_mushroom_c.glb"), "native": 0.2, "count": 14, "min": 0.3, "max": 0.5},
			{"model": preload(GROVE + "env_grove_mushroom_group.glb"), "native": 0.25, "count": 10, "min": 0.4, "max": 0.6},
			{"model": preload(MARSH + "env_marsh_fern.gltf"), "native": 0.84, "count": 14, "min": 0.45, "max": 0.7,
				"tint": Color(0.55, 0.45, 0.62)},
			{"model": GRASS, "count": 22, "min": 0.3, "max": 0.45, "tint": Color(0.5, 0.44, 0.6)},
		],
		"outer": [],
		"walls": true,
		"wall_models": GROVE_WALL_MODELS,
		"block_props": true,
	},
	# Göktaşı Krateri: ortada erimiş göktaşı çukuru (ArenaMap.CRATER_BLOCKS),
	# çevresinde halka yol; kenarlarda bazalt kayalıklar.
	"crater": {
		"ground": [
			preload("res://assets/environment/ground/crater_rock.png"),
			preload("res://assets/environment/ground/crater_path.png"),
			preload("res://assets/environment/ground/desert_mask.png"),
		],
		"mask_center": Vector2(0.0, -12.0),
		"mask_extent": 30.0,
		"grass_tint": Color.WHITE,
		"decor": [
			{"model": preload(CANYON + "env_canyon_pebble.glb"), "native": 0.19, "count": 40, "min": 0.15, "max": 0.35},
			{"model": preload(FROST + "env_frost_pebble.gltf"), "native": 0.1, "count": 16, "min": 0.14, "max": 0.24},
			{"model": ROCK_SMALL, "count": 16, "min": 0.3, "max": 0.5, "tint": Color(0.45, 0.4, 0.55)},
		],
		"outer": [],
		"walls": true,
		"pit": true,
	},
	# Buzul Zirvesi: uzun zikzak tırmanış; teraslar buz kayası ve çam sıralarıyla
	# ayrılır (ArenaMap.GLACIER_BLOCKS).
	"glacier": {
		"ground": [
			preload("res://assets/environment/ground/glacier_snow.png"),
			preload("res://assets/environment/ground/glacier_ice.png"),
			preload("res://assets/environment/ground/canyon_mask.png"),
		],
		"mask_center": Vector2(0.0, -34.0),
		"mask_extent": 46.0,
		"grass_tint": Color.WHITE,
		"decor": [
			{"model": preload(FROST + "env_frost_grass.gltf"), "count": 24, "min": 0.35, "max": 0.55},
			{"model": preload(FROST + "env_frost_pebble.gltf"), "native": 0.1, "count": 16, "min": 0.12, "max": 0.2},
			{"model": ROCK_SMALL, "count": 12, "min": 0.3, "max": 0.5, "tint": Color(0.82, 0.88, 0.96)},
		],
		"outer": [],
		"walls": true,
		"wall_models": [
			{"model": preload(FROST + "env_frost_rock_a.glb"), "native": Vector3(2.3, 2.26, 2.3)},
			{"model": preload(FROST + "env_frost_pine_a.glb"), "native": Vector3(5.0, 7.3, 5.0)},
			{"model": preload(FROST + "env_frost_rock_b.glb"), "native": Vector3(2.4, 2.3, 2.4)},
		],
		"block_props": true,
	},
	# Lanetli Çiftlik: dört tarla; aralarında çalı, sandık ve fıçı sıraları
	# (ArenaMap.FARM_BLOCKS). Solgun, lanetli renkler.
	"farm": {
		"ground": [
			preload("res://assets/environment/ground/farm_grass.png"),
			preload("res://assets/environment/ground/farm_dirt.png"),
			preload("res://assets/environment/ground/grove_mask.png"),
		],
		"mask_center": Vector2(0.0, -16.0),
		"mask_extent": 30.0,
		"grass_tint": Color.WHITE,
		"decor": [
			{"model": GRASS, "count": 30, "min": 0.3, "max": 0.45, "tint": Color(0.75, 0.72, 0.45)},
			{"model": MUSHROOMS, "count": 10, "min": 0.3, "max": 0.45},
			{"model": ROCK_SMALL, "count": 10, "min": 0.3, "max": 0.45, "tint": Color(0.75, 0.72, 0.65)},
			{"model": FLOWERS, "count": 8, "min": 0.35, "max": 0.5, "tint": Color(0.7, 0.6, 0.75)},
		],
		"outer": [],
		"walls": true,
		"wall_models": [
			{"model": BUSH, "native": Vector3(1.0, 1.0, 1.0), "tint": Color(0.7, 0.72, 0.5)},
			{"model": preload("res://assets/props/prop_crate_a.glb"), "native": Vector3(1.6, 1.6, 1.6)},
			{"model": preload("res://assets/environment/env_tree_oak_a.glb"), "native": Vector3(0.7, 0.7, 0.7),
				"tint": Color(0.75, 0.7, 0.55)},
			{"model": preload("res://assets/props/prop_barrel.glb"), "native": Vector3(1.6, 1.6, 1.6)},
			{"model": BUSH, "native": Vector3(1.0, 1.0, 1.0), "tint": Color(0.6, 0.66, 0.45)},
		],
		"block_props": true,
	},
	# Ejder Tahtı: üç aşamalı uzun salon; iki lav nehri ve köprüler
	# (ArenaMap.THRONE_BLOCKS), altın tonlu kayalıklar.
	"throne": {
		"ground": [
			preload("res://assets/environment/ground/throne_ash.png"),
			preload("res://assets/environment/ground/throne_paving.png"),
			preload("res://assets/environment/ground/canyon_mask.png"),
		],
		"mask_center": Vector2(0.0, -45.0),
		"mask_extent": 58.0,
		"grass_tint": Color.WHITE,
		"decor": [
			{"model": preload(CANYON + "env_canyon_pebble.glb"), "native": 0.19, "count": 50, "min": 0.15, "max": 0.35},
			{"model": ROCK_SMALL, "count": 18, "min": 0.3, "max": 0.5, "tint": Color(0.6, 0.5, 0.35)},
		],
		"outer": [],
		"walls": true,
		"wall_models": [
			{"model": preload(CANYON + "env_canyon_rock_tallA.glb"), "native": Vector3.ONE, "tint": Color(1.0, 0.85, 0.6)},
			{"model": preload(CANYON + "env_canyon_cliff_large_rock.glb"), "native": Vector3.ONE,
				"tint": Color(0.95, 0.8, 0.55)},
			{"model": preload(CANYON + "env_canyon_rock_tallC.glb"), "native": Vector3.ONE, "tint": Color(1.0, 0.85, 0.6)},
		],
		"lava": true,
	},
	# Karga Kulesi'nin tepesi: kızıl taş meydan, ortada çağırma çemberi, dört
	# yanı demir parmaklık ve lav uçurumu; dışarıda mezarlık ve kuru ağaçlar.
	# Her yerde iskelet ve kemik yığınları (bkz. _build_abyss).
	"abyss": {
		"ground": [
			preload("res://assets/environment/ground/canyon_ash.png"),
			preload("res://assets/environment/ground/desert_paving.png"),
			GROUND_MASK,
		],
		"grass_tint": Color(0.36, 0.25, 0.3),
		"path_tint": Color(0.6, 0.5, 0.58),
		"decor": [
			{"model": preload(ABYSS + "env_abyss_gravestone_broken.glb"), "native": 0.34, "count": 8, "min": 0.4, "max": 0.6,
				"tint": Color(0.6, 0.52, 0.6)},
			{"model": preload(ABYSS + "env_abyss_debris.glb"), "native": 0.16, "count": 14, "min": 0.18, "max": 0.3,
				"tint": Color(0.55, 0.42, 0.48)},
			{"model": preload(CANYON + "env_canyon_pebble.glb"), "native": 0.19, "count": 24, "min": 0.15, "max": 0.3},
		],
		"outer": [],
		"abyss": true,
	},
}
## Çürük Koru'nun dış ve iç duvarlarının parçaları: model ve doğal ölçüsü (metre).
const GROVE_WALL_MODELS: Array[Dictionary] = [
	{"model": preload(GROVE + "env_grove_stone_a.glb"), "native": Vector3(0.77, 0.88, 0.77)},
	{"model": preload(MARSH + "env_marsh_mushroom.glb"), "native": Vector3(0.56, 0.46, 0.78),
		"tint": Color(0.78, 0.6, 0.9)},
	{"model": preload(GROVE + "env_grove_stone_a.glb"), "native": Vector3(0.77, 0.88, 0.77),
		"tint": Color(0.75, 0.7, 0.85)},
	{"model": preload(MARSH + "env_marsh_shelf_mushroom.gltf"), "native": Vector3(1.37, 0.77, 1.1),
		"tint": Color(0.7, 0.6, 0.85)},
	{"model": preload(MARSH + "env_marsh_mushroom.glb"), "native": Vector3(0.56, 0.46, 0.78),
		"tint": Color(0.62, 0.78, 0.9)},
]
## Bataklıktaki sığ su birikintileri (yürünür, yalnızca görsel): x, z, yarıçap x, yarıçap z.
const MARSH_POOLS: Array[Vector4] = [
	Vector4(-6.0, -2.5, 2.2, 1.5), Vector4(7.5, 2.5, 1.8, 1.3), Vector4(-2.0, 9.0, 1.6, 1.1),
	Vector4(9.0, -6.0, 1.4, 1.0), Vector4(-11.0, -8.0, 1.6, 1.2),
]
## Donmuş Geçit'teki buz tabakaları (yürünür, yalnızca görsel).
const FROST_POOLS: Array[Vector4] = [
	Vector4(-3.5, -5.5, 2.0, 1.3), Vector4(8.5, -6.5, 1.5, 1.1), Vector4(-8.0, 7.5, 1.7, 1.2),
	Vector4(9.0, 7.5, 1.3, 1.0),
]
## Kum Harabeleri'ndeki vaha gölü (iyileştiren halkanın ortasında).
const DESERT_POOLS: Array[Vector4] = [Vector4(11.0, 11.0, 2.4, 1.9)]
const LILY: PackedScene = preload(MARSH + "env_marsh_plant.gltf")
## Kanyon duvarının kayaları (Kenney Nature Kit, bazalt rengine boyandı).
const CANYON_WALL_MODELS: Array[PackedScene] = [
	preload(CANYON + "env_canyon_rock_tallA.glb"),
	preload(CANYON + "env_canyon_rock_tallC.glb"),
	preload(CANYON + "env_canyon_cliff_large_rock.glb"),
	preload(CANYON + "env_canyon_cliff_block_rock.glb"),
	preload(CANYON + "env_canyon_rock_largeB.glb"),
]
const CANYON_BRIDGE: PackedScene = preload(CANYON + "env_canyon_bridge.glb")
const LAVA_SHADER: Shader = preload("res://assets/environment/canyon/lava.gdshader")
## Zemin karesinin kenarı (metre); kameranın görebildiği her yeri kaplar.
const GROUND_SIZE: float = 96.0


var _obstacles: Node3D
var _obstacles_revision: int = -1
var _theme_name: String = "forest"
var _theme: Dictionary = THEMES["forest"]
## Temanın parçaları (engeller hariç); tema değişince silinip yeniden kurulur.
var _themed: Node3D
## Kanyon duvarı kurulurken: model başına dönüşümler ve sıra sayacı.
var _wall_transforms: Array = []
## Duvarın modelleri: {"model", "native": doğal ölçü (x, y, z metre)}.
var _wall_models: Array = []
var _wall_n: int = 0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_build_themed()
	_build_obstacles()


## Haritanın temasını değiştirir ("forest", "marsh", "frost"; bilinmeyen: orman).
func set_theme(theme_name: String) -> void:
	if not THEMES.has(theme_name):
		theme_name = "forest"
	if theme_name == _theme_name or DisplayServer.get_name() == "headless":
		return
	_theme_name = theme_name
	_theme = THEMES[theme_name]
	_build_themed()
	print("[harita] tema: %s" % theme_name)


func theme_name() -> String:
	return _theme_name


func _build_themed() -> void:
	if _themed != null:
		_themed.free()
	_themed = Node3D.new()
	_themed.name = "Themed"
	add_child(_themed)
	_build_ground()
	if _theme.get("walls", false):
		_build_canyon_walls()
		if _theme.get("lava", false):
			_build_lava()
		if _theme.get("block_props", false):
			_build_block_walls()
		if _theme.get("pit", false):
			_build_pits()
	elif _theme.get("abyss", false):
		_build_abyss()
	else:
		_build_fence()
		_build_outer_trees()
	_build_decor()


## Geçerli yerleşimin engelleri (av ya da düello). Yerleşim değişince eski
## engeller kaldırılıp yenileri kurulur.
func _build_obstacles() -> void:
	if _obstacles != null:
		_obstacles.queue_free()
	_obstacles = Node3D.new()
	_obstacles.name = "Obstacles"
	add_child(_obstacles)
	_obstacles_revision = ArenaMap.revision
	for obstacle in ArenaMap.current:
		var kind: int = obstacle["kind"]
		var size: float = HEIGHT.get(kind, 1.0)
		if SCALE_PER_RADIUS.has(kind):
			size = (obstacle["radius"] as float) * (SCALE_PER_RADIUS[kind] as float)
		size /= NATIVE_SIZE.get(kind, 1.0)
		_place(MODELS[kind], Vector3(obstacle["x"], 0.0, obstacle["z"]), obstacle["turn"], size,
			TINT.get(kind, Color.WHITE), _obstacles)


func _process(_delta: float) -> void:
	if _obstacles != null and _obstacles_revision != ArenaMap.revision:
		_build_obstacles()


## Çim, yol ve arena dışı gölgeyi tek bir düzlemde çizer (bkz. ground.gdshader).
func _build_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	var textures: Array = _theme["ground"]
	material.set_shader_parameter(&"grass_tex", textures[0])
	material.set_shader_parameter(&"path_tex", textures[1])
	material.set_shader_parameter(&"mask_tex", textures[2])
	var center: Vector2 = _theme.get("mask_center", Vector2.ZERO)
	var extent: float = _theme.get("mask_extent", 24.0)
	material.set_shader_parameter(&"mask_center", center)
	material.set_shader_parameter(&"mask_extent", extent)
	if _theme.has("path_tint"):
		var path: Color = _theme["path_tint"]
		material.set_shader_parameter(&"path_tint", Vector3(path.r, path.g, path.b))
	var plane := PlaneMesh.new()
	var side := maxf(GROUND_SIZE, extent * 2.0 + 48.0)
	plane.size = Vector2(side, side)
	plane.material = material
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = plane
	ground.position = Vector3(center.x, 0.0, center.y)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_themed.add_child(ground)


func _place(model: PackedScene, at: Vector3, turn_deg: float, size: float, tint: Color = Color.WHITE,
		parent: Node = null) -> void:
	var node := model.instantiate() as Node3D
	node.transform = Transform3D(
		Basis(Vector3.UP, deg_to_rad(turn_deg)).scaled(Vector3.ONE * size), at)
	if tint != Color.WHITE:
		_tint_meshes(node, tint)
	(parent if parent != null else _themed).add_child(node)


## Modelin dokusunu koruyarak rengini `tint` ile çarpar.
func _tint_meshes(node: Node, tint: Color) -> void:
	for child in node.get_children():
		_tint_meshes(child, tint)
	var instance := node as MeshInstance3D
	if instance == null or instance.mesh == null:
		return
	for surface in instance.mesh.get_surface_count():
		instance.set_surface_override_material(surface, _tinted(instance.get_active_material(surface), tint))


func _tinted(material: Material, tint: Color) -> Material:
	var base := material as BaseMaterial3D
	if base == null:
		return material
	var copy := base.duplicate() as BaseMaterial3D
	copy.albedo_color = base.albedo_color * tint
	return copy


## Arenanın çevresini çitle çevirir. Tek model çok kez çizildiği için MultiMesh
## kullanılır (telefonda tek çizim çağrısı).
func _build_fence() -> void:
	var edge := Balance.ARENA_HALF_EXTENT + FENCE_MARGIN
	var per_side := ceili(edge * 2.0 / FENCE_SCALE)
	var step := edge * 2.0 / float(per_side)
	var transforms: Array[Transform3D] = []
	for i in per_side:
		var offset := -edge + step * (float(i) + 0.5)
		var along_x := Basis.IDENTITY.scaled(Vector3(step, FENCE_SCALE, FENCE_SCALE))
		var along_z := Basis(Vector3.UP, PI * 0.5) * along_x
		transforms.append(Transform3D(along_x, Vector3(offset, 0.0, -edge)))
		transforms.append(Transform3D(along_x, Vector3(offset, 0.0, edge)))
		transforms.append(Transform3D(along_z, Vector3(-edge, 0.0, offset)))
		transforms.append(Transform3D(along_z, Vector3(edge, 0.0, offset)))
	_add_multimesh(FENCE, transforms, _theme["fence_tint"])


## Çitin dışına orman hissi veren ağaçlar. Konumlar sabit bir formülden gelir
## (rastgele değil); her cihazda aynı görünür.
func _build_outer_trees() -> void:
	var kinds: Array = _theme["outer"]
	var by_kind: Dictionary = {}
	for kind: int in kinds:
		by_kind[kind] = []
	var fence := Balance.ARENA_HALF_EXTENT + FENCE_MARGIN
	for i in OUTER_TREE_COUNT:
		var t := float(i) / float(OUTER_TREE_COUNT)
		var angle := t * TAU
		var kind: int = kinds[i % kinds.size()]
		var size: float = (HEIGHT[kind] as float) * (1.0 + 0.2 * sin(float(i) * 1.7))
		# Kare çevre üzerinde bir halka. Ağacın tacı çite değmesin diye gövde,
		# çitten en az taç yarıçapı + pay kadar dışarıda durur; sonra biraz
		# daha dışarı oynar (hep dışarı, asla içeri).
		var clearance: float = (CANOPY_RADIUS[kind] as float) * size + OUTER_TREE_GAP
		var push := clearance + 1.2 * (0.5 + 0.5 * sin(float(i) * 2.4))
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var stretch := 1.0 / maxf(absf(direction.x), absf(direction.z))
		var at := direction * stretch * (fence + push)
		# Kameranın önünü (ekranın altı, +Z) kapatmasınlar.
		if at.z > Balance.ARENA_HALF_EXTENT:
			continue
		var scale := size / (NATIVE_SIZE.get(kind, 1.0) as float)
		(by_kind[kind] as Array).append(Transform3D(
			Basis(Vector3.UP, float(i) * 1.3).scaled(Vector3.ONE * scale), at))
	for kind: int in by_kind:
		var transforms: Array[Transform3D] = []
		transforms.assign(by_kind[kind])
		if not transforms.is_empty():
			var tint: Color = TINT.get(kind, Color.WHITE) * (_theme["outer_tint"] as Color)
			_add_multimesh(MODELS[kind], transforms, tint)


## Çim, çiçek, mantar, küçük taş ve çalılar. Her tür tek MultiMesh ile çizilir.
## Konumlar sabit bir formülden gelir (her cihazda aynı); engelin üstüne düşen
## ya da oyuncuların doğduğu ortaya çok yakın olan atlanır.
func _build_decor() -> void:
	var area := ArenaMap.bounds_of(_theme_name).grow(-0.6)
	var obstacles: Array[Dictionary] = ArenaMap.LAYOUTS.get(_theme_name, ArenaMap.OBSTACLES)
	var rects := ArenaMap.blocks_of(_theme_name)
	var start := PlayerRoster.spawn_position(0) * Vector3(0.0, 0.0, 1.0) if _theme.get("walls", false) else Vector3.ZERO
	var seed := 0
	for entry: Dictionary in _theme["decor"]:
		var transforms: Array[Transform3D] = []
		var tries := 0
		while transforms.size() < (entry["count"] as int) and tries < 200:
			tries += 1
			seed += 1
			var at := Vector3(area.get_center().x + (_hash(seed * 3 + 1) * 2.0 - 1.0) * area.size.x * 0.5, 0.0,
				area.get_center().y + (_hash(seed * 3 + 2) * 2.0 - 1.0) * area.size.y * 0.5)
			if at.distance_to(start) < 3.5 or ArenaMap.is_blocked(at, 0.6, obstacles, rects):
				continue
			var t := _hash(seed * 3 + 3)
			var size: float = lerpf(entry["min"], entry["max"], t) / (entry.get("native", 1.0) as float)
			transforms.append(Transform3D(Basis(Vector3.UP, t * TAU).scaled(Vector3.ONE * size), at))
		_add_multimesh(entry["model"], transforms, entry.get("tint", Color.WHITE))
	if _theme.has("pools"):
		_build_pools()
	if _theme_name == "showdown":
		_build_bushes(ArenaMap.SHOWDOWN_BUSHES)
	if not _theme.get("camp", false):
		return
	for piece in BROKEN_FENCE:
		_place(FENCE_BROKEN, Vector3(piece.x, 0.0, piece.y), piece.z, BROKEN_FENCE_HEIGHT)
	for prop in CAMP_PROPS:
		_place(prop["model"], Vector3(prop["x"], 0.0, prop["z"]), prop["turn"], prop["size"])


## Kapışma çalılıkları: her öbek ortada büyük, çevresinde daha küçük yuvarlak
## çalılardan oluşur (içindeki oyuncu gizlenir; bkz. ArenaMap.hidden_in_bush).
func _build_bushes(list: Array[Vector3]) -> void:
	var transforms: Array[Transform3D] = []
	for i in list.size():
		var bush := list[i]
		var center := Vector3(bush.x, 0.0, bush.y)
		transforms.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * bush.z * 0.95), center))
		for k in 6:
			var angle := TAU * k / 6.0 + i * 0.6
			var reach := bush.z * (0.62 + 0.12 * _hash(i * 11 + k))
			var size := bush.z * (0.58 + 0.16 * _hash(i * 7 + k + 3))
			transforms.append(Transform3D(Basis(Vector3.UP, angle * 2.3).scaled(Vector3.ONE * size),
				center + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)))
	_add_multimesh(BUSH, transforms, BUSH_TINT)


## Kanyon duvarları: yürünebilir alanın iki yanında ve kuzey ucunda üç sıra
## yüksek bazalt kaya (yalnızca görsel; sınırı ArenaMap tutar). Güney ucunda
## kamerayı kapatmasın diye yalnızca alçak taşlar var. Konumlar sabit formülden
## gelir; her model tek MultiMesh ile çizilir.
func _build_canyon_walls() -> void:
	var area := ArenaMap.bounds_of(_theme_name)
	_wall_models = _wall_model_list()
	_wall_transforms.clear()
	for entry in _wall_models:
		_wall_transforms.append([] as Array[Transform3D])
	_wall_n = 0
	# İki yan duvar: üç sıra, dışa doğru yükselir.
	var z := area.position.y - 10.0
	while z <= area.end.y + 3.0:
		for side: float in [-1.0, 1.0]:
			for row in 3:
				var jitter := _hash(_wall_n * 7 + 1) - 0.5
				var x := area.end.x + 0.3 + float(row) * 3.4 + absf(jitter) * 1.2
				var height := lerpf(2.6, 4.4, _hash(_wall_n * 7 + 2)) + float(row) * 1.8
				_wall_rock(Vector3(side * x, 0.0, z + jitter * 1.4), height, Vector3(side, 0.0, 0.0))
		z += 2.6
	# Kuzey ucu: boss platformunun arkasını kapatan duvar.
	for row in 3:
		var x := area.position.x - 1.0
		while x <= area.end.x + 1.0:
			var height := lerpf(3.0, 4.8, _hash(_wall_n * 7 + 2)) + float(row) * 1.8
			_wall_rock(Vector3(x + (_hash(_wall_n * 7 + 1) - 0.5) * 1.2, 0.0,
				area.position.y - 0.3 - float(row) * 3.4), height, Vector3(0.0, 0.0, -1.0))
			x += 2.6
	# Güney ucu: alçak taşlar (kamera bu taraftan bakar).
	var sx := area.position.x
	while sx <= area.end.x:
		_wall_rock(Vector3(sx, 0.0, area.end.y + 0.6 + _hash(_wall_n * 7 + 1) * 0.8),
			lerpf(0.5, 0.9, _hash(_wall_n * 7 + 2)), Vector3(0.0, 0.0, 1.0))
		sx += 1.8
	_flush_walls()


func _wall_model_list() -> Array:
	if _theme.has("wall_models"):
		return _theme["wall_models"]
	var list: Array = []
	for model in CANYON_WALL_MODELS:
		list.append({"model": model, "native": Vector3.ONE})
	return list


func _flush_walls() -> void:
	for i in _wall_models.size():
		var transforms: Array[Transform3D] = _wall_transforms[i]
		if not transforms.is_empty():
			_add_multimesh(_wall_models[i]["model"], transforms, _wall_models[i].get("tint", Color.WHITE))
		_wall_transforms[i] = [] as Array[Transform3D]


## Odaları ayıran blok dikdörtgenlerini (ArenaMap blokları) iki sıra mantar ve
## taşla doldurur. Haritanın dışında kalan kısımlar atlanır.
func _build_block_walls() -> void:
	var area := ArenaMap.bounds_of(_theme_name).grow(1.0)
	_wall_models = _wall_model_list()
	_wall_transforms.clear()
	for entry in _wall_models:
		_wall_transforms.append([] as Array[Transform3D])
	for rect in ArenaMap.blocks_of(_theme_name):
		var clipped := rect.intersection(area)
		if clipped.has_area() == false:
			continue
		var along_x := clipped.size.x >= clipped.size.y
		var length := clipped.size.x if along_x else clipped.size.y
		var count := maxi(1, ceili(length / 1.3))
		for i in count:
			for row in 2:
				var t := (float(i) + 0.5 + float(row) * 0.5) / float(count)
				if t > 1.0:
					continue
				var across := (float(row) - 0.5) * 0.9
				var at := Vector3(clipped.get_center().x + across, 0.0, clipped.position.y + clipped.size.y * t)
				if along_x:
					at = Vector3(clipped.position.x + clipped.size.x * t, 0.0, clipped.get_center().y + across)
				_wall_n += 1
				# Alçak tutulur: kamera güneyden bakar, yüksek duvar karakterleri örter.
				var height := lerpf(1.3, 2.1, _hash(_wall_n * 7 + 2)) - float(row) * 0.3
				_wall_rock(at, height, Vector3.ZERO)
	_flush_walls()


## Kayayı `at` noktasından `outward` yönünde yarı genişliği kadar dışarı koyar;
## böylece iç kenarı yürünebilir alana taşmaz. Model ~1 birimdir.
func _wall_rock(at: Vector3, height: float, outward: Vector3) -> void:
	_wall_n += 1
	var pick := int(_hash(_wall_n * 7 + 3) * _wall_models.size()) % _wall_models.size()
	var width := minf(height * lerpf(0.8, 1.2, _hash(_wall_n * 7 + 4)), 4.5)
	# Döndürülmüş kare taban en çok köşegeni kadar yer kaplar.
	at += outward * width * 0.72
	var native: Vector3 = _wall_models[pick]["native"]
	var basis := Basis(Vector3.UP, _hash(_wall_n * 7 + 5) * TAU).scaled(
		Vector3(width / native.x, height / native.y, width / native.z))
	(_wall_transforms[pick] as Array[Transform3D]).append(Transform3D(basis, at))


## Lav nehirleri ve köprüleri. Aynı hizadaki lav dikdörtgenleri tek nehir
## olarak duvarların altına kadar uzanır; aralarındaki boşluklara köprü konur.
func _build_lava() -> void:
	var area := ArenaMap.bounds_of(_theme_name)
	var rivers: Dictionary = {}
	for rect in ArenaMap.blocks_of(_theme_name):
		var key := snappedf(rect.get_center().y, 0.01)
		if not rivers.has(key):
			rivers[key] = [] as Array[Rect2]
		(rivers[key] as Array[Rect2]).append(rect)
	var lava := ShaderMaterial.new()
	lava.shader = LAVA_SHADER
	var crust := StandardMaterial3D.new()
	crust.albedo_color = Color(0.16, 0.08, 0.06)
	crust.roughness = 1.0
	for key: float in rivers:
		var parts: Array[Rect2] = rivers[key]
		parts.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		var depth := parts[0].size.y
		var width := area.size.x + 16.0
		_ground_quad(Vector3(area.get_center().x, 0.012, key), Vector2(width, depth + 0.7), crust)
		_ground_quad(Vector3(area.get_center().x, 0.02, key), Vector2(width, depth - 0.2), lava)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.45, 0.12)
		glow.light_energy = 1.6
		glow.omni_range = 8.0
		glow.position = Vector3(area.get_center().x, 1.4, key)
		_themed.add_child(glow)
		for i in parts.size() - 1:
			var gap_start := parts[i].end.x
			var gap_end := parts[i + 1].position.x
			var at := Vector3((gap_start + gap_end) * 0.5, 0.0, key)
			var bridge := CANYON_BRIDGE.instantiate() as Node3D
			# Köprünün yürüme yönü modelin x ekseni; z'ye çevrilir.
			bridge.transform = Transform3D(
				Basis(Vector3.UP, PI * 0.5).scaled(Vector3(depth + 1.0, 0.8, gap_end - gap_start + 0.5)), at)
			_themed.add_child(bridge)


## Göktaşı çukurları: her blok dikdörtgeni kendi boyunda kızgın bir çukurdur
## (nehir değil, köprü yok).
func _build_pits() -> void:
	var lava := ShaderMaterial.new()
	lava.shader = LAVA_SHADER
	var crust := StandardMaterial3D.new()
	crust.albedo_color = Color(0.14, 0.08, 0.16)
	crust.roughness = 1.0
	for rect in ArenaMap.blocks_of(_theme_name):
		var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		_ground_quad(center + Vector3(0.0, 0.012, 0.0), rect.size + Vector2(1.2, 1.2), crust)
		_ground_quad(center + Vector3(0.0, 0.02, 0.0), rect.size - Vector2(0.3, 0.3), lava)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.5, 0.3)
		glow.light_energy = 2.2
		glow.omni_range = rect.size.length() * 0.8
		glow.position = center + Vector3(0.0, 1.6, 0.0)
		_themed.add_child(glow)


func _ground_quad(at: Vector3, size: Vector2, material: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = material
	var quad := MeshInstance3D.new()
	quad.mesh = plane
	quad.position = at
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_themed.add_child(quad)


## Temanın birikintileri: bataklıkta su ve nilüfer, karda buz (yalnızca görsel).
func _build_pools() -> void:
	var pools: Array[Vector4] = _theme["pools"]
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = _theme["pool_color"]
	water.roughness = 0.08
	water.metallic = 0.25
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lilies: Array[Transform3D] = []
	for i in pools.size():
		var pool := pools[i]
		var disc := GroundFx.node(GroundFx.disc(1.0, Color.WHITE), 0.025)
		disc.material_override = water
		disc.position = Vector3(pool.x, 0.025, pool.y)
		disc.scale = Vector3(pool.z, 1.0, pool.w)
		disc.rotation.y = float(i) * 0.7
		_themed.add_child(disc)
		if not _theme.get("lilies", false):
			continue
		for k in 2:
			var a := float(i * 2 + k) * 2.1
			var at := Vector3(pool.x + cos(a) * pool.z * 0.45, 0.04, pool.y + sin(a) * pool.w * 0.45)
			lilies.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.9), at))
	if not lilies.is_empty():
		_add_multimesh(LILY, lilies)


## 0 ile 1 arasında, girdiye göre hep aynı çıkan sayı.
static func _hash(n: int) -> float:
	var x := sin(float(n) * 12.9898) * 43758.5453
	return x - floorf(x)


func _add_multimesh(model: PackedScene, transforms: Array[Transform3D], tint: Color = Color.WHITE) -> void:
	var source := model.instantiate()
	var mesh_node := _find_mesh(source)
	if mesh_node == null:
		source.free()
		return
	# Modelin kendi içindeki dönüşümü koru.
	var local := Transform3D.IDENTITY
	var walker: Node = mesh_node
	while walker != source and walker is Node3D:
		local = (walker as Node3D).transform * local
		walker = walker.get_parent()
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh_node.mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i] * local)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	if tint != Color.WHITE and mesh_node.mesh.get_surface_count() == 1:
		instance.material_override = _tinted(mesh_node.get_active_material(0), tint)
	_themed.add_child(instance)
	source.free()


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null



# --- Karga Kulesi tepesi ("abyss") ---

const ABYSS_FENCE: PackedScene = preload(ABYSS + "env_abyss_iron_fence.glb")
const ABYSS_FENCE_COLUMN: PackedScene = preload(ABYSS + "env_abyss_iron_fence_border_column.glb")
const ABYSS_FIRE: PackedScene = preload(ABYSS + "env_abyss_fire_basket.glb")
const ABYSS_OUTER: Array[Dictionary] = [
	{"model": preload(ABYSS + "env_abyss_pine_crooked.glb"), "size": 2.4, "tint": Color(0.28, 0.2, 0.26)},
	{"model": preload(ABYSS + "env_abyss_crypt_small.glb"), "size": 2.4, "tint": Color(0.5, 0.4, 0.5)},
	{"model": preload(ABYSS + "env_abyss_cross_column.glb"), "size": 1.9, "tint": Color(0.5, 0.4, 0.5)},
	{"model": preload(ABYSS + "env_abyss_gravestone_cross.glb"), "size": 1.8, "tint": Color(0.55, 0.45, 0.55)},
	{"model": preload(ABYSS + "env_abyss_pine_crooked.glb"), "size": 3.0, "tint": Color(0.22, 0.16, 0.2)},
	{"model": preload(ABYSS + "env_abyss_gravestone_round.glb"), "size": 2.0, "tint": Color(0.55, 0.45, 0.55)},
]
## Lav uçurumunun genişliği (metre); parmaklığın hemen dışında başlar.
const ABYSS_MOAT: float = 3.2
const BONE: Color = Color(0.93, 0.88, 0.76)
## Çember mor: düşman saldırı uyarıları kırmızı/turuncu olduğu için karışmasın.
const RUNE_RED: Color = Color(0.72, 0.28, 1.0)
## Kemik yığınlarının yeri (x, z; yürünür süs, yalnızca görsel).
const ABYSS_BONES: Array[Vector2] = [
	Vector2(-9.0, -7.5), Vector2(8.6, -6.0), Vector2(-3.5, 9.0), Vector2(9.5, 6.5), Vector2(-10.0, 6.0),
	Vector2(2.5, -10.5), Vector2(-1.5, 12.0), Vector2(12.0, 1.5), Vector2(-12.0, -1.8),
]
## Yerde yatan iskeletler: x, z, dönüş (derece).
const ABYSS_SKELETONS: Array[Vector3] = [
	Vector3(-7.0, -9.5, 40.0), Vector3(6.6, 5.6, 200.0), Vector3(-8.6, 8.0, 120.0), Vector3(10.4, -7.8, 300.0),
	Vector3(1.6, -12.6, 10.0),
]


func _build_abyss() -> void:
	var area := ArenaMap.bounds_of(_theme_name)
	var edge := area.end.x + FENCE_MARGIN
	# Demir parmaklık (köşelerde sütun).
	var per_side := ceili(edge * 2.0 / 1.7)
	var step := edge * 2.0 / float(per_side)
	var fences: Array[Transform3D] = []
	var columns: Array[Transform3D] = []
	for i in per_side:
		var offset := -edge + step * (float(i) + 0.5)
		var scale := Vector3(step, 1.8, 1.8)
		for side in 4:
			var basis := Basis(Vector3.UP, PI * 0.5 * float(side)).scaled(scale)
			# Modelin parmaklığı -z yanındadır; dışa bakacak şekilde kenara oturtulur.
			var outward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, PI * 0.5 * float(side))
			var along := Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, PI * 0.5 * float(side))
			var at := outward * (edge - 0.55) + along * offset
			# Kameranın önündeki (güney) parmaklık alçak kalsın.
			if side == 2:
				basis = Basis(Vector3.UP, PI).scaled(Vector3(step, 0.9, 1.8))
			(columns if i % 4 == 0 else fences).append(Transform3D(basis, at))
	_add_multimesh(ABYSS_FENCE, fences, Color(0.42, 0.3, 0.36))
	_add_multimesh(ABYSS_FENCE_COLUMN, columns, Color(0.5, 0.36, 0.42))
	_build_abyss_moat(edge)
	_build_abyss_outer(edge)
	_build_rune_circle(Vector3(0.0, 0.03, -1.0))
	# Ateş sepetleri: ateş tüm mangalların (BRAZIER) üstünde.
	var lights := 0
	for obstacle: Dictionary in ArenaMap.LAYOUTS.get(_theme_name, []):
		if int(obstacle["kind"]) != ArenaMap.Kind.BRAZIER:
			continue
		var top := Vector3(obstacle["x"], 1.5, obstacle["z"])
		_place(ABYSS_FIRE, top, 0.0, 2.0, Color(0.6, 0.45, 0.45))
		_flame(top + Vector3(0.0, 0.3, 0.0), 0.35, lights < 4)
		lights += 1
	for at in ABYSS_BONES:
		_bone_pile(Vector3(at.x, 0.0, at.y), _hash(int(at.x * 13.0 + at.y * 7.0)))
	# Kemik kayalarının (BONE_ROCK) üstünde ve dibinde kafatası yığınları.
	for obstacle: Dictionary in ArenaMap.LAYOUTS.get(_theme_name, []):
		if int(obstacle["kind"]) == ArenaMap.Kind.BONE_ROCK:
			var base := Vector3(obstacle["x"], 0.0, obstacle["z"])
			_skull(_themed, base + Vector3(0.0, 1.05, 0.0), 0.4, 1.4)
			_bone_pile(base + Vector3(0.9, 0.0, 0.7), 0.7)
	for entry in ABYSS_SKELETONS:
		_skeleton(Vector3(entry.x, 0.0, entry.y), entry.z)


## Parmaklığın dışındaki lav uçurumu (dört şerit) ve kızıl ışıltısı.
func _build_abyss_moat(edge: float) -> void:
	var lava := ShaderMaterial.new()
	lava.shader = LAVA_SHADER
	var crust := StandardMaterial3D.new()
	crust.albedo_color = Color(0.12, 0.05, 0.07)
	crust.roughness = 1.0
	var mid := edge + ABYSS_MOAT * 0.5 + 0.2
	var length := (edge + ABYSS_MOAT + 0.2) * 2.0
	for side in 4:
		var outward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, PI * 0.5 * float(side))
		var size := Vector2(length, ABYSS_MOAT) if side % 2 == 0 else Vector2(ABYSS_MOAT, length)
		_ground_quad(outward * mid + Vector3(0.0, 0.012, 0.0), size + Vector2(0.6, 0.6), crust)
		_ground_quad(outward * mid + Vector3(0.0, 0.02, 0.0), size, lava)
	# Uçurumun ışığı: kuzeyde ve iki yanda (güney kameranın arkasında).
	for side in [0, 1, 3]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.32, 0.12)
		glow.light_energy = 1.4
		glow.omni_range = 11.0
		glow.position = Vector3(0.0, 1.5, -1.0).rotated(Vector3.UP, PI * 0.5 * float(side)) * Vector3(mid, 1.0, mid)
		_themed.add_child(glow)


## Uçurumun ötesinde mezarlık: kuru ağaçlar, mahzenler, haçlı sütunlar.
func _build_abyss_outer(edge: float) -> void:
	var by_model: Array = []
	for entry in ABYSS_OUTER:
		by_model.append([] as Array[Transform3D])
	var ring := edge + ABYSS_MOAT + 1.6
	for i in 40:
		var angle := float(i) / 40.0 * TAU
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var stretch := 1.0 / maxf(absf(direction.x), absf(direction.z))
		var at := direction * stretch * (ring + 2.2 * _hash(i * 5 + 1))
		if at.z > edge:
			continue
		var pick := i % ABYSS_OUTER.size()
		var size: float = ABYSS_OUTER[pick]["size"] * (0.85 + 0.3 * _hash(i * 5 + 2))
		(by_model[pick] as Array[Transform3D]).append(
			Transform3D(Basis(Vector3.UP, _hash(i * 5 + 3) * TAU).scaled(Vector3.ONE * size), at))
	for pick in ABYSS_OUTER.size():
		_add_multimesh(ABYSS_OUTER[pick]["model"], by_model[pick], ABYSS_OUTER[pick]["tint"])


## Meydanın ortasında yere çizili, parlayan kızıl çağırma çemberi.
func _build_rune_circle(center: Vector3) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = RUNE_RED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color.a = 0.55
	for ring: Vector2 in [Vector2(4.0, 4.25), Vector2(2.7, 2.85)]:
		var torus := TorusMesh.new()
		torus.inner_radius = ring.x
		torus.outer_radius = ring.y
		torus.rings = 48
		torus.ring_segments = 4
		torus.material = glow
		var node := MeshInstance3D.new()
		node.mesh = torus
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.05, 1.0)), center)
		_themed.add_child(node)
	# Halkalar arasında yedi rün çentiği.
	var rune := BoxMesh.new()
	rune.size = Vector3(0.12, 0.02, 0.9)
	rune.material = glow
	for i in 7:
		var angle := float(i) / 7.0 * TAU
		var node := MeshInstance3D.new()
		node.mesh = rune
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.UP, angle + 0.4),
			center + Vector3(sin(angle), 0.0, cos(angle)) * 3.45)
		_themed.add_child(node)
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.3, 1.0)
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.position = center + Vector3(0.0, 1.2, 0.0)
	_themed.add_child(light)


## Ateş: kızıl dış alev, turuncu orta ve sarı çekirdek (üç koni kümesi, ışığı
## toplayan karışım) ve isteğe bağlı ışık.
func _flame(at: Vector3, size: float, with_light: bool) -> void:
	var layers := [[Color(0.9, 0.18, 0.08, 0.8), 1.0], [Color(1.0, 0.5, 0.12, 0.9), 0.7],
		[Color(1.0, 0.9, 0.45, 1.0), 0.4]]
	for layer: Array in layers:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = layer[0]
		var scale: float = layer[1]
		for i in 3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = size * scale * (0.75 if i > 0 else 1.0)
			cone.height = size * 2.2 * scale * (0.7 if i > 0 else 1.0)
			cone.radial_segments = 7
			cone.rings = 1
			cone.material = material
			var node := MeshInstance3D.new()
			node.mesh = cone
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var offset := Vector3.ZERO if i == 0 else \
					Vector3(cos(float(i) * 2.4), 0.0, sin(float(i) * 2.4)) * size * 0.45 * scale
			node.position = at + offset + Vector3(0.0, cone.height * 0.5, 0.0)
			_themed.add_child(node)
	if with_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 1.6
		light.omni_range = 6.0
		light.position = at + Vector3(0.0, 0.8, 0.0)
		_themed.add_child(light)


## Kemik yığını: uçları topuzlu çapraz kemikler ve bir kafatası (ilkel şekillerden).
func _bone_pile(at: Vector3, seed: float) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, seed * TAU), at)
	_themed.add_child(root)
	for i in 5:
		var yaw := float(i) * 1.25 + seed
		var offset := Vector3(cos(float(i) * 2.1), 0.0, sin(float(i) * 2.1)) * 0.28
		_bone(root, offset + Vector3(0.0, 0.06 + 0.05 * float(i % 2), 0.0), yaw, 0.7)
	_skull(root, Vector3(0.12, 0.0, 0.1), seed * 2.0, 1.15)


## Yerde yatan iskelet: kafatası, omurga, kaburgalar, kollar ve bacaklar.
func _skeleton(at: Vector3, turn_deg: float) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)), at)
	_themed.add_child(root)
	_skull(root, Vector3(0.0, 0.0, -0.62), 0.25, 1.0)
	_bone(root, Vector3(0.0, 0.06, -0.12), 0.0, 0.8)
	for i in 4:
		_bone(root, Vector3(0.0, 0.08, -0.36 + 0.11 * float(i)), PI * 0.5, 0.42 - 0.04 * float(i))
	for side: float in [-1.0, 1.0]:
		_bone(root, Vector3(side * 0.3, 0.05, -0.2), side * 0.5, 0.5)
		_bone(root, Vector3(side * 0.42, 0.05, 0.18), side * 0.2, 0.45)
		_bone(root, Vector3(side * 0.12, 0.05, 0.5), side * 0.15, 0.6)
		_bone(root, Vector3(side * 0.2, 0.05, 0.98), side * 0.3, 0.55)


func _bone_material() -> StandardMaterial3D:
	var bone := StandardMaterial3D.new()
	bone.albedo_color = BONE
	bone.roughness = 0.9
	return bone


## Tek kemik: yere yatık ince gövde ve iki ucunda topuz. `yaw` y ekseninde dönüş.
func _bone(parent: Node3D, at: Vector3, yaw: float, length: float) -> void:
	var material := _bone_material()
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	parent.add_child(holder)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.045
	shaft.bottom_radius = 0.045
	shaft.height = length
	shaft.radial_segments = 6
	shaft.rings = 1
	shaft.material = material
	var body := MeshInstance3D.new()
	body.mesh = shaft
	body.rotation.x = PI * 0.5
	holder.add_child(body)
	var knob := SphereMesh.new()
	knob.radius = 0.07
	knob.height = 0.12
	knob.radial_segments = 6
	knob.rings = 3
	knob.material = material
	for end: float in [-0.5, 0.5]:
		for side: float in [-1.0, 1.0]:
			var ball := MeshInstance3D.new()
			ball.mesh = knob
			ball.position = Vector3(side * 0.045, 0.0, end * length)
			holder.add_child(ball)


## Kafatası: yuvarlak kafa, çene ve iki karanlık göz çukuru.
func _skull(parent: Node3D, at: Vector3, yaw: float, scale: float) -> void:
	var material := _bone_material()
	var head := Node3D.new()
	head.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at)
	parent.add_child(head)
	var cranium := SphereMesh.new()
	cranium.radius = 0.2
	cranium.height = 0.36
	cranium.radial_segments = 10
	cranium.rings = 6
	cranium.material = material
	var dome := MeshInstance3D.new()
	dome.mesh = cranium
	dome.position = Vector3(0.0, 0.2, 0.0)
	head.add_child(dome)
	var jaw := BoxMesh.new()
	jaw.size = Vector3(0.22, 0.1, 0.16)
	jaw.material = material
	var chin := MeshInstance3D.new()
	chin.mesh = jaw
	chin.position = Vector3(0.0, 0.07, 0.1)
	head.add_child(chin)
	var socket := SphereMesh.new()
	socket.radius = 0.06
	socket.height = 0.1
	socket.radial_segments = 6
	socket.rings = 3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.02, 0.04)
	socket.material = dark
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = socket
		eye.position = Vector3(side * 0.075, 0.22, 0.155)
		head.add_child(eye)
