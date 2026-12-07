extends GutTest
## Elde görünen silah: kahraman modellerindeki silah düğümü ve ekipmanla değişimi.

const HEROES: Array[String] = ["hero_knight", "hero_archer", "hero_mage"]


func _model(hero_id: String) -> Node3D:
	var scene := load("res://assets/characters/heroes/%s/%s.glb" % [hero_id, hero_id]) as PackedScene
	var model := scene.instantiate() as Node3D
	add_child_autofree(model)
	return model


func test_every_hero_holds_a_weapon_and_has_the_clips() -> void:
	for hero_id in HEROES:
		var model := _model(hero_id)
		assert_not_null(WeaponLook.weapon_node(model), hero_id + " silah düğümü")
		var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for clip in [&"idle", &"run", &"attack", &"hit", &"dodge", &"down", &"revive"]:
			assert_true(anim.has_animation(clip), "%s %s" % [hero_id, clip])


func test_equipment_weapon_swaps_the_mesh_and_back() -> void:
	var model := _model("hero_knight")
	var node := WeaponLook.weapon_node(model)
	var original := node.mesh
	assert_true(WeaponLook.apply(model, "kilic_dev"))
	assert_ne(node.mesh, original)
	assert_true(WeaponLook.apply(model, ""))
	assert_eq(node.mesh, original)


func test_unmodelled_template_keeps_own_weapon() -> void:
	var model := _model("hero_mage")
	var node := WeaponLook.weapon_node(model)
	var original := node.mesh
	assert_false(WeaponLook.apply(model, "asa_kor"))
	assert_eq(node.mesh, original)


func test_every_weapon_template_has_a_model_or_is_the_default() -> void:
	for i in 9:
		var id := GearRules.template_id_at(i)
		assert_eq(GearRules.slot_of({"template": id}), "weapon", id)
		assert_eq(GearRules.template_index(id), i)
		if id != "asa_kor":
			assert_true(WeaponLook.MODELS.has(id), id)
			assert_true(ResourceLoader.exists(WeaponLook.DIR % WeaponLook.MODELS[id]), id)


func test_staff_glow_sits_on_the_staff_tip() -> void:
	var model := _model("hero_mage")
	var glow := StaffGlow.attach(model)
	assert_not_null(glow)
	assert_lt(glow.position.z, -0.5)
