class_name HeroPose
extends SkeletonModifier3D
## Okçu ve Büyücü için yordamsal (koddan üretilen) saldırı ve güç pozları:
## yay germe ve bırakma, büyü fırlatma, gökten meteor çağırma. Modelin kendi
## animasyonunun (koşu, bekleme) üstüne kollar ve gövde için uygulanır.
##
## Yöntem: her kemiğin yönünü (kemik +Y ekseni boyunca uzanır) iskelet uzayında
## hedef bir yöne doğru, ağırlıkla karıştırarak döndürür. Model GLB'de +Z'ye
## bakar; sağ el -X tarafındadır. Okçu yayı sağ elinde tutar.
##
## PLACEHOLDER: Tripo'dan gelen gerçek yay ve büyü animasyonları eklenince bu
## dosya kaldırılabilir. Yalnızca görseldir.

enum Kind { NONE, BOW_SHOT, BOW_VOLLEY, CAST, METEOR }

## Hedef yönler (iskelet uzayında; +Z ileri, +Y yukarı, -X sağ).
const POSES: Dictionary = {
	Kind.BOW_SHOT: {
		"mixamorig_RightArm": Vector3(-0.15, 0.12, 1.0),
		"mixamorig_RightForeArm": Vector3(-0.05, 0.12, 1.0),
		"mixamorig_LeftArm": Vector3(0.9, 0.08, 0.35),
		"mixamorig_LeftForeArm": Vector3(-0.95, 0.12, 0.2),
		"mixamorig_Spine1": Vector3(0.0, 1.0, -0.05),
	},
	# Yaylım: yay göğe doğru kaldırılır, gövde geriye yaslanır (normal atıştan
	# belirgin şekilde farklı olsun diye).
	Kind.BOW_VOLLEY: {
		"mixamorig_RightArm": Vector3(-0.2, 1.1, 0.6),
		"mixamorig_RightForeArm": Vector3(-0.1, 1.2, 0.5),
		"mixamorig_LeftArm": Vector3(0.7, 0.75, 0.2),
		"mixamorig_LeftForeArm": Vector3(-0.8, 0.9, 0.1),
		"mixamorig_Spine1": Vector3(0.0, 1.0, -0.45),
	},
	Kind.CAST: {
		"mixamorig_RightArm": Vector3(-0.25, 0.15, 1.0),
		"mixamorig_RightForeArm": Vector3(-0.05, 0.25, 1.0),
		"mixamorig_LeftArm": Vector3(0.7, -0.6, 0.35),
		"mixamorig_LeftForeArm": Vector3(0.3, -0.2, 1.0),
		"mixamorig_Spine1": Vector3(0.0, 1.0, 0.12),
	},
	Kind.METEOR: {
		"mixamorig_RightArm": Vector3(-0.3, 0.8, 0.6),
		"mixamorig_RightForeArm": Vector3(-0.1, 0.9, 0.5),
		"mixamorig_LeftArm": Vector3(0.35, 1.0, 0.15),
		"mixamorig_LeftForeArm": Vector3(0.1, 1.0, 0.1),
		"mixamorig_Spine1": Vector3(0.0, 1.0, -0.2),
	},
}
## Kemikler bu sırayla işlenir (önce üst kemik, sonra alt).
const ORDER: Array[String] = [
	"mixamorig_Spine1", "mixamorig_LeftArm", "mixamorig_LeftForeArm",
	"mixamorig_RightArm", "mixamorig_RightForeArm",
]
const IN_SECONDS: float = 0.07
const DURATION: Dictionary = {
	Kind.BOW_SHOT: 0.34, Kind.BOW_VOLLEY: 0.6, Kind.CAST: 0.36, Kind.METEOR: 0.6,
}

var _kind: int = Kind.NONE
var _started_ms: int = 0
var _bones: Dictionary = {}
## Testler için: >= 0 ise zamana bakmadan bu ağırlıkla sabit poz verir.
var fixed_weight: float = -1.0


func play(kind: int) -> void:
	_kind = kind
	_started_ms = Time.get_ticks_msec()


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _kind == Kind.NONE:
		return
	var weight := fixed_weight if fixed_weight >= 0.0 else _weight()
	if weight <= 0.0:
		if fixed_weight < 0.0:
			_kind = Kind.NONE
		return
	var pose: Dictionary = POSES[_kind]
	for bone_name in ORDER:
		if not pose.has(bone_name):
			continue
		var bone := _bone(skeleton, bone_name)
		if bone < 0:
			continue
		var global := skeleton.get_bone_global_pose(bone)
		var current := global.basis.y.normalized()
		var target := (pose[bone_name] as Vector3).normalized()
		if current.cross(target).length_squared() < 0.000001:
			continue
		var turn := Quaternion(current, target).slerp(Quaternion.IDENTITY, 1.0 - weight)
		var new_global := Basis(turn) * global.basis
		var parent := skeleton.get_bone_parent(bone)
		var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		var local := (parent_basis.inverse() * new_global).orthonormalized()
		skeleton.set_bone_pose_rotation(bone, local.get_rotation_quaternion())


func _weight() -> float:
	var t := float(Time.get_ticks_msec() - _started_ms) * 0.001
	var total: float = DURATION.get(_kind, 0.3)
	if t >= total:
		return 0.0
	if t < IN_SECONDS:
		return t / IN_SECONDS
	var out := total * 0.35
	if t > total - out:
		return (total - t) / out
	return 1.0


func _bone(skeleton: Skeleton3D, bone_name: String) -> int:
	if not _bones.has(bone_name):
		_bones[bone_name] = skeleton.find_bone(bone_name)
	return _bones[bone_name]
