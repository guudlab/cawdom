class_name WeaponLook
extends RefCounted
## Elde görünen silah. Kahraman modelinde silah, el kemiğine bağlı ve adı
## "_Silah" ile biten bir MeshInstance3D'dir (Bora_Silah, Ayca_Silah...).
## Şövalyenin kalkanı ayrıdır ("_Kalkan") ve değişmez.
##
## Ekipman silahlarının modelleri (assets/characters/weapons/) aynı kuralla
## hazırlandı: köken tutuş noktası, uç -Z (Blender'da +Y). Bu yüzden silahı
## değiştirmek yalnızca ağı değiştirmektir; konum ve yön kahraman modelinden gelir.

const DIR: String = "res://assets/characters/weapons/%s.glb"
## Ekipman şablonu -> silah modeli. Listede olmayan şablon (ör. Kor Asası,
## kahramanın kendi asası) ya da boş yuva kahramanın kendi silahını gösterir.
const MODELS: Dictionary = {
	"kilic_diken": "kilic_diken",
	"balta_bataklik": "balta_bataklik",
	"kilic_dev": "kilic_dev",
	"yay_yosun": "yay_yosun",
	"yay_altin": "yay_altin",
	"ok_ayaz": "ok_ayaz",
	"kitap_kizil": "kitap_kizil",
	"kitap_ayaz": "kitap_ayaz",
}

static var _meshes: Dictionary = {}


## Modelin elindeki silah ağı (yoksa null).
static func weapon_node(model: Node) -> MeshInstance3D:
	if model == null:
		return null
	for node in model.find_children("*_Silah", "MeshInstance3D", true, false):
		return node as MeshInstance3D
	return null


## Ekipman şablonunun silahını ele verir ("" kahramanın kendi silahı).
## Silahın değişip değişmediğini döndürür.
static func apply(model: Node, template_id: String) -> bool:
	var node := weapon_node(model)
	if node == null:
		return false
	if not node.has_meta(&"default_mesh"):
		node.set_meta(&"default_mesh", node.mesh)
	var mesh := node.get_meta(&"default_mesh") as Mesh
	var file := str(MODELS.get(template_id, ""))
	if file != "":
		var custom := _mesh_of(file)
		if custom != null:
			mesh = custom
	if node.mesh == mesh:
		return false
	node.mesh = mesh
	for i in node.get_surface_override_material_count():
		node.set_surface_override_material(i, null)
	return true


static func _mesh_of(file: String) -> Mesh:
	if _meshes.has(file):
		return _meshes[file]
	var scene := load(DIR % file) as PackedScene
	var mesh: Mesh = null
	if scene != null:
		var root := scene.instantiate()
		for node in root.find_children("*", "MeshInstance3D", true, false):
			mesh = (node as MeshInstance3D).mesh
			break
		root.free()
	_meshes[file] = mesh
	return mesh
