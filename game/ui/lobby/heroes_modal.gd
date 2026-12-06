class_name HeroesModal
extends UiModal
## Kahramanlar penceresi: her kahraman için bir kart. Kartın üstünde kahramanın
## 3B modeli kendi sahnesinde durur (HeroShowcase), altında adı, rolü, can ve
## hız çubukları, pasif özelliği ve kısa geçmişi (HeroIdentity), en altta "Seç"
## ve "Kostüm" düğmeleri vardır. Seçili kahramanın kartı altın çerçevelidir.

signal hero_picked(hero: int)
signal costume_requested(hero: int)

const WIDTH: float = 1240.0
const STAGE_HEIGHT: float = 190.0

var _cards: Array[Dictionary] = []


func _init() -> void:
	super._init("Kahramanlar", WIDTH, "heroes")
	name = "HeroesModal"
	var cards := Ui.hbox(16)
	content.add_child(cards)
	var card_width := (WIDTH - 72.0 - 32.0) / float(maxi(HeroCatalog.count(), 1))
	for hero in HeroCatalog.count():
		var card := PanelContainer.new()
		card.name = "HeroCard%d" % hero
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var column := Ui.vbox(6)
		card.add_child(column)

		var showcase := HeroShowcase.new(hero, Vector2(card_width - 24.0, STAGE_HEIGHT))
		column.add_child(showcase)
		# Sahnenin üstünde: solda ad, sağ üstte element ve zorluk.
		var name_label := Ui.text(HeroCatalog.name_of(hero), 34, Color.WHITE, true)
		name_label.position = Vector2(16, STAGE_HEIGHT - 52.0)
		Ui.outline(name_label, 7)
		showcase.add_child(name_label)
		var chips := Ui.vbox(4)
		chips.position = Vector2(card_width - 24.0 - 118.0, STAGE_HEIGHT - 66.0)
		chips.custom_minimum_size = Vector2(106, 0)
		showcase.add_child(chips)
		for key: String in ["element", "difficulty"]:
			var words := HeroCatalog.text(hero, key)
			if words == "":
				continue
			var chip := Ui.panel(Ui.padded(Ui.box(Ui.INK, Ui.INK, 12.0, 0.0), 10, 0, 10, 1))
			chip.size_flags_horizontal = Control.SIZE_SHRINK_END
			chip.add_child(Ui.text(words, 16, Color.WHITE, true))
			chips.add_child(chip)

		var role := Ui.text("%s  ·  %s" % [HeroCatalog.given_name_of(hero), HeroCatalog.role_of(hero)],
			18, Ui.MUTED, false, true)
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(role)
		column.add_child(HeroIdentity.new(hero))
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(spacer)
		var actions := Ui.hbox(8)
		column.add_child(actions)
		var pick := Ui.button("Seç", ButtonSkin.Role.NEUTRAL, 24, &"ui_toggle")
		pick.name = "Pick%d" % hero
		pick.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN - 12)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void: hero_picked.emit(hero))
		actions.add_child(pick)
		var dress := Ui.button("Kostüm", ButtonSkin.Role.NEUTRAL, 22)
		dress.name = "Costume%d" % hero
		dress.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN - 12)
		dress.pressed.connect(func() -> void:
			close()
			costume_requested.emit(hero))
		actions.add_child(dress)
		_cards.append({"card": card, "pick": pick, "showcase": showcase})


## Seçili kahramanın kartını vurgular.
func show_selected(selected: int) -> void:
	for hero in _cards.size():
		var chosen := hero == selected
		var card := _cards[hero]["card"] as PanelContainer
		card.add_theme_stylebox_override("panel", Ui.padded(
			Ui.box(Color(Ui.NAVY, 0.55), Ui.GOLD if chosen else Color(Ui.CREAM, 0.2), 24.0, 5.0 if chosen else 3.0), 12, 12, 12, 12))
		WindowSkin.adapt(card)
		var pick := _cards[hero]["pick"] as Button
		pick.text = "Seçili" if chosen else "Seç"
		pick.disabled = chosen


## Kahramanlara kayıttaki kostümlerini giydirir.
func show_costumes(progress: Dictionary) -> void:
	for hero in _cards.size():
		(_cards[hero]["showcase"] as HeroShowcase).set_costume(
			CostumeRules.equipped_of(progress, HeroCatalog.id_of(hero)))
