extends GutTest
## Savaş Lütufları: teklif, seviye toplamları, kart metni ve ağ biçimi.


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_data_is_valid() -> void:
	var ids := BoonRules.ids()
	assert_gte(ids.size(), 6, "en az altı lütuf var")
	var seen: Dictionary = {}
	for id in ids:
		assert_false(seen.has(id), "kimlik tekrar etmiyor: " + id)
		seen[id] = true
		assert_true(BoonRules.RARITIES.has(BoonRules.rarity(id)), "nadirlik geçerli: " + id)
		assert_gte(BoonRules.max_level(id), 1)
		assert_not_null(ItemIcons.named(BoonRules.icon(id)), "ikon var: " + id)
		assert_false(BoonRules.describe(id, 1).contains("{v}"), "metinde değer yerine geçti: " + id)
	assert_gt(BoonRules.pick_ticks(), Balance.TICKRATE, "seçim süresi en az bir saniye")
	assert_eq(BoonRules.rerolls(), 1)


func test_offer_is_distinct_and_sized() -> void:
	for seed_value in 30:
		var offer := BoonRules.offer({}, _rng(seed_value))
		assert_eq(offer.size(), 3)
		var unique: Dictionary = {}
		for id in offer:
			unique[id] = true
		assert_eq(unique.size(), 3, "kartlar birbirinden farklı")


func test_offer_skips_maxed_boons() -> void:
	var levels := {"keskin_celik": BoonRules.max_level("keskin_celik"), "ayaz_dokunusu": 1}
	for seed_value in 40:
		var offer := BoonRules.offer(levels, _rng(seed_value))
		assert_false(offer.has("keskin_celik"))
		assert_false(offer.has("ayaz_dokunusu"))


func test_reroll_avoids_previous_cards() -> void:
	var first := BoonRules.offer({}, _rng(3))
	var second := BoonRules.offer({}, _rng(4), -1, first)
	for id in second:
		assert_false(first.has(id), "yenilenen kartlar öncekilerden farklı")


func test_offer_shrinks_when_almost_everything_is_maxed() -> void:
	var levels: Dictionary = {}
	for id in BoonRules.ids():
		levels[id] = BoonRules.max_level(id)
	# Kılıç Fırtınası dışındaki evrimler alınmış (parçaları artık sunulmaz).
	for id in BoonRules.evolution_ids():
		if id != "kilic_firtinasi":
			levels[id] = 1
	levels.erase("keskin_celik")
	assert_eq(BoonRules.offer(levels, _rng()), ["keskin_celik"] as Array[String])
	levels["keskin_celik"] = BoonRules.max_level("keskin_celik")
	assert_eq(BoonRules.offer(levels, _rng()), ["kilic_firtinasi"] as Array[String], "yalnızca evrim kaldı")
	levels = BoonRules.add(levels, "kilic_firtinasi")
	assert_true(BoonRules.offer(levels, _rng()).is_empty())


func test_add_and_values_stack_per_level() -> void:
	var levels := BoonRules.add({}, "keskin_celik")
	assert_almost_eq(BoonRules.value(levels, "damage"), 0.12, 0.0001)
	levels = BoonRules.add(levels, "keskin_celik")
	assert_almost_eq(BoonRules.value(levels, "damage"), 0.24, 0.0001)
	for i in 5:
		levels = BoonRules.add(levels, "keskin_celik")
	assert_eq(int(levels["keskin_celik"]), BoonRules.max_level("keskin_celik"), "en yüksek seviyede durur")
	assert_eq(BoonRules.add(levels, "yok_boyle"), levels, "bilinmeyen lütuf eklenmez")
	assert_eq(BoonRules.value(levels, "health"), 0.0)


func test_describe_shows_total_value() -> void:
	assert_eq(BoonRules.describe("keskin_celik", 1), "Hasarın %12 artar.")
	assert_eq(BoonRules.describe("keskin_celik", 2), "Hasarın %24 artar.")
	assert_eq(BoonRules.describe("taze_nefes", 2), "Her dalga sonunda 80 can daha dolar.")


func test_encode_round_trip() -> void:
	var levels := {"cifte_vurus": 1, "keskin_celik": 2}
	var text := BoonRules.encode(levels)
	assert_eq(text, "keskin_celik=2;cifte_vurus=1", "tablo sırasıyla")
	assert_eq(BoonRules.decode(text), levels)
	assert_eq(BoonRules.decode("yok=3;keskin_celik=99"), {"keskin_celik": BoonRules.max_level("keskin_celik")})
	assert_eq(BoonRules.decode(""), {})


func test_companion_prefers_rarest() -> void:
	assert_eq(BoonRules.companion_choice(["keskin_celik", "cifte_vurus", "kan_emici"] as Array[String]), 1)
	assert_eq(BoonRules.companion_choice(["keskin_celik", "demir_deri"] as Array[String]), 0)
