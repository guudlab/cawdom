extends GutTest


func test_every_hero_has_id_name_and_role() -> void:
	assert_gt(HeroCatalog.count(), 0)
	var seen: Dictionary = {}
	for hero in HeroCatalog.count():
		assert_true(HeroCatalog.is_valid(hero))
		assert_ne(HeroCatalog.id_of(hero), "")
		assert_ne(HeroCatalog.name_of(hero), "")
		assert_ne(HeroCatalog.role_of(hero), "")
		assert_false(seen.has(HeroCatalog.id_of(hero)), "kahraman kimlikleri benzersiz olmalı")
		seen[HeroCatalog.id_of(hero)] = true


func test_every_hero_has_a_model_file() -> void:
	for hero in HeroCatalog.count():
		assert_true(ResourceLoader.exists(HeroCatalog.model_path(hero)), HeroCatalog.model_path(hero))


func test_first_hero_stays_knight() -> void:
	# Sıra numarası ağ üzerinden gönderilir; sıra değişirse eski istemciler bozulur.
	assert_eq(HeroCatalog.id_of(0), "hero_knight")


func test_invalid_hero_reads_as_first() -> void:
	assert_false(HeroCatalog.is_valid(-1))
	assert_false(HeroCatalog.is_valid(HeroCatalog.count()))
	assert_eq(HeroCatalog.name_of(99), HeroCatalog.name_of(0))
	assert_eq(HeroCatalog.model_path(-5), HeroCatalog.model_path(0))
