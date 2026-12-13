extends GutTest
## Ortak ödül açılışı (ChestOpening, "Tek Sahne"): dokunuşla çevirme, beyaz ön
## yüz, "Tamam" yalnızca hepsi açılınca. Hareketsiz yol ("Efektleri azalt") ile
## sınanır; hareketli yol aynı sayaçları kullanır.

const CARDS: Array = [
	{"type": "gold", "amount": 300},
	{"type": "item", "item": {"template": "kilic_dev", "rarity": "epic"}},
	{"type": "costume", "id": "sovalye_altin"},
]

var _reduce: bool


func before_each() -> void:
	_reduce = LocalProfile.reduce_effects
	LocalProfile.reduce_effects = true


func after_each() -> void:
	LocalProfile.reduce_effects = _reduce


func _opening() -> ChestOpening:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var opening := ChestOpening.new()
	holder.add_child(opening)
	return opening


func _tap(opening: ChestOpening) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	opening._gui_input(press)


func test_each_tap_reveals_one_card_and_done_shows_at_end() -> void:
	var opening := _opening()
	opening.show_cards("Elmas sandık", "diamond", CARDS)
	var done := opening.find_child("Done", true, false) as Button
	var all := opening.find_child("RevealAll", true, false) as Button
	assert_eq(opening.revealed_count(), 0)
	assert_false(done.visible, "kartlar kapalıyken Tamam yok")
	assert_true(all.visible, "birden çok kapalı kartta Hepsini aç var")
	_tap(opening)
	assert_eq(opening.revealed_count(), 1, "bir dokunuş bir kart açar")
	_tap(opening)
	_tap(opening)
	assert_eq(opening.revealed_count(), 3)
	assert_true(done.visible, "hepsi açılınca Tamam çıkar")
	assert_false(all.visible)


func test_single_reward_opens_by_itself() -> void:
	var opening := _opening()
	opening.show_cards("Kademe 3", "", [CARDS[0]])
	assert_eq(opening.revealed_count(), 1, "tek ödül kendiliğinden döner")
	assert_true((opening.find_child("Done", true, false) as Button).visible)


func test_card_front_is_white_and_back_is_hidden_after_flip() -> void:
	var opening := _opening()
	opening.show_cards("Elmas sandık", "diamond", CARDS)
	_tap(opening)
	var card := opening.find_child("Card", true, false) as Control
	assert_not_null(card)
	assert_false((card.find_child("Back", true, false) as Control).visible, "açılan kartın arka yüzü gizli")
	assert_true((card.find_child("Front", true, false) as Control).visible)
	assert_eq(ChestOpening.FRONT[0], Color.WHITE, "ön yüz beyaz")
	assert_eq((card.find_child("Detail", true, false) as Label).get_theme_color("font_color"), PageSkin.INK,
			"beyaz yüzde yazı koyu")


func test_reveal_all_opens_every_card() -> void:
	var opening := _opening()
	opening.show_cards("Elmas sandık", "diamond", CARDS)
	(opening.find_child("RevealAll", true, false) as Button).pressed.emit()
	assert_eq(opening.revealed_count(), 3)
	opening.close()
	assert_false(opening.is_open())
