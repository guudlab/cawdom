extends GutTest
## Kahraman kimliği (Paket 1): can, hız, pasifler ve Çatlama kombosu.


func test_heroes_have_distinct_health_and_speed() -> void:
	assert_eq(HeroCatalog.max_health(0), 130, "Şövalye")
	assert_eq(HeroCatalog.max_health(1), 90, "Okçu")
	assert_eq(HeroCatalog.max_health(2), 80, "Büyücü")
	assert_almost_eq(HeroCatalog.speed(0), 5.8, 0.001)
	assert_almost_eq(HeroCatalog.speed(1), 6.3, 0.001)
	assert_almost_eq(HeroCatalog.speed(2), 6.0, 0.001)


func test_every_hero_has_identity_texts() -> void:
	for hero in HeroCatalog.count():
		assert_ne(HeroCatalog.given_name_of(hero), "")
		assert_ne(HeroCatalog.text(hero, "backstory"), "")
		assert_ne(str(HeroCatalog.passive(hero).get("name", "")), "")
		assert_ne(str(HeroCatalog.passive(hero).get("text", "")), "")


func test_passive_ids() -> void:
	assert_eq(HeroCatalog.passive_id(0), HeroCatalog.PASSIVE_STEADFAST)
	assert_eq(HeroCatalog.passive_id(1), HeroCatalog.PASSIVE_KEEN_EYE)
	assert_eq(HeroCatalog.passive_id(2), HeroCatalog.PASSIVE_EMBER_CHAIN)


func test_steadfast_only_below_threshold_and_only_knight() -> void:
	assert_almost_eq(CombatServer.steadfast_scale(0, 50, 130), 0.8, 0.001, "130'un %40'ı 52")
	assert_eq(CombatServer.steadfast_scale(0, 52, 130), 1.0)
	assert_eq(CombatServer.steadfast_scale(0, 130, 130), 1.0)
	assert_eq(CombatServer.steadfast_scale(1, 10, 90), 1.0, "Okçu'da Sarsılmaz yok")


func test_keen_eye_only_far_and_only_archer() -> void:
	var origin := Vector3.ZERO
	assert_almost_eq(CombatServer.keen_eye_scale(1, origin, Vector3(7, 0, 0)), 1.2, 0.001)
	assert_eq(CombatServer.keen_eye_scale(1, origin, Vector3(5, 0, 0)), 1.0)
	assert_eq(CombatServer.keen_eye_scale(1, origin, Vector3(0, 9, 5)), 1.0, "yükseklik sayılmaz")
	assert_eq(CombatServer.keen_eye_scale(0, origin, Vector3(9, 0, 0)), 1.0, "Şövalye'de Keskin Göz yok")


func test_shatter_needs_fire_on_chilled() -> void:
	assert_almost_eq(CombatServer.shatter_scale(Element.Kind.FIRE, true), 1.25, 0.001)
	assert_eq(CombatServer.shatter_scale(Element.Kind.FIRE, false), 1.0)
	assert_eq(CombatServer.shatter_scale(Element.Kind.FROST, true), 1.0)
	assert_eq(CombatServer.shatter_scale(Element.Kind.PHYSICAL, true), 1.0)
