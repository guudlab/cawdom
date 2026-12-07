extends GutTest
## Lütuf Evrimleri ve Lütuf Defteri: tarifler, teklif, birleşme, etkiler, kayıt.

const PATH: String = "user://test_boon_book.json"


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _maxed(ids: Array[String]) -> Dictionary:
	var levels: Dictionary = {}
	for id in ids:
		levels[id] = BoonRules.max_level(id)
	return levels


func test_recipes_are_valid() -> void:
	var ids := BoonRules.evolution_ids()
	assert_eq(ids.size(), 6, "altı evrim")
	for id in ids:
		var pieces := BoonRules.parts(id)
		assert_eq(pieces.size(), 2, "iki parça: " + id)
		for part in pieces:
			assert_true(BoonRules.ids().has(part), "parça sıradan bir lütuf: " + part)
		assert_ne(pieces[0], pieces[1])
		assert_eq(BoonRules.rarity(id), BoonRules.EVOLUTION)
		assert_eq(BoonRules.max_level(id), 1)
		assert_not_null(ItemIcons.named(BoonRules.icon(id)), "ikon var: " + id)
		assert_false(BoonRules.describe(id, 1).is_empty())
		assert_false(BoonRules.ids().has(id), "evrim sıradan teklif havuzunda değil")


func test_evolution_needs_both_parts_at_max() -> void:
	assert_false(BoonRules.evolution_ready({"ayaz_dokunusu": 1}, "buzul_alevi"))
	assert_true(BoonRules.evolution_ready({"ayaz_dokunusu": 1, "kor_alevi": 1}, "buzul_alevi"))
	assert_false(BoonRules.evolution_ready({"keskin_celik": 2, "cifte_vurus": 2}, "kilic_firtinasi"),
			"Keskin Çelik en yüksek seviyede değil")
	assert_true(BoonRules.evolution_ready(_maxed(["keskin_celik", "cifte_vurus"]), "kilic_firtinasi"))


func test_ready_evolution_is_always_offered_in_the_middle() -> void:
	var levels := {"ayaz_dokunusu": 1, "kor_alevi": 1}
	for seed_value in 30:
		var offer := BoonRules.offer(levels, _rng(seed_value))
		assert_eq(offer.size(), BoonRules.offer_size())
		assert_eq(offer[1], "buzul_alevi", "evrim ortadaki kart")
		assert_eq(offer.count("buzul_alevi"), 1)
	# Yenilemede de kalır.
	var first := BoonRules.offer(levels, _rng(1))
	assert_true(BoonRules.offer(levels, _rng(2), -1, first).has("buzul_alevi"))


func test_no_evolution_without_recipe() -> void:
	for seed_value in 30:
		for id in BoonRules.offer({"keskin_celik": 1}, _rng(seed_value)):
			assert_false(BoonRules.is_evolution(id))


func test_picking_evolution_consumes_parts() -> void:
	var levels := BoonRules.add({"ayaz_dokunusu": 1, "kor_alevi": 1, "kan_emici": 2}, "buzul_alevi")
	assert_eq(levels, {"buzul_alevi": 1, "kan_emici": 2})
	assert_eq(BoonRules.value(levels, "frostfire_every"), 3.0)
	assert_eq(BoonRules.value(levels, "fire_every"), 0.0)
	var pool := BoonRules.available(levels)
	assert_false(pool.has("ayaz_dokunusu"), "tüketilen parça bir daha sunulmaz")
	assert_false(pool.has("kor_alevi"))
	assert_true(pool.has("kan_emici"))
	assert_eq(BoonRules.add({"ayaz_dokunusu": 1}, "buzul_alevi"), {"ayaz_dokunusu": 1}, "hazır değilse değişmez")


func test_evolution_is_stronger_than_its_parts() -> void:
	for id in BoonRules.evolution_ids():
		var parts_levels := _maxed(BoonRules.parts(id))
		var evolved := BoonRules.add(parts_levels, id)
		for stat: String in BoonRules.find(id).get("effects", {}):
			if stat.ends_with("_every"):
				continue
			assert_gte(BoonRules.value(evolved, stat), BoonRules.value(parts_levels, stat),
					"%s: %s parçalardan zayıf değil" % [id, stat])


func test_shared_part_blocks_other_recipe() -> void:
	var levels := BoonRules.add(_maxed(["demir_deri", "kalin_kabuk", "anka_tuyu"]), "kale_duvari")
	assert_false(BoonRules.evolution_ready(levels, "kullerden_dogus"), "Demir Deri artık yok")


func test_network_round_trip_with_evolution() -> void:
	var levels := {"kilic_firtinasi": 1, "taze_nefes": 2}
	var text := BoonRules.encode(levels)
	assert_eq(BoonRules.decode(text), levels)


func test_companion_takes_evolution() -> void:
	assert_eq(BoonRules.companion_choice(["cifte_vurus", "buzul_alevi", "keskin_celik"] as Array[String]), 1)


func test_book_saves_discoveries_once() -> void:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	assert_eq(save.data["boon_book"], [])
	assert_true(save.record_evolution("buzul_alevi"))
	assert_false(save.record_evolution("buzul_alevi"), "ikinci kez yazılmaz")
	assert_false(save.record_evolution("keskin_celik"), "evrim değil")
	var again := TestSave.new()
	again.path = PATH
	again.load_file()
	assert_eq(again.data["boon_book"], ["buzul_alevi"])
