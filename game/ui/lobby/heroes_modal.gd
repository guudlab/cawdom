class_name HeroesModal
extends UiModal
## Kahramanlar penceresi: her kahraman için bir kart. Kartın üstünde kahramanın
## 3B modeli kendi sahnesinde durur (HeroShowcase), altında adı, rolü, can ve
## hız çubukları, pasif özelliği ve kısa geçmişi (HeroIdentity), en altta "Seç"
## ve "Kostüm" düğmeleri vardır. Seçili kahramanın kartı altın çerçevelidir.
## Kilitli kahramanın kartı karartılır; "Seç" yerine Mavi Tüy fiyatıyla "Aç"
## düğmesi çıkar (HeroUnlockRules).

signal hero_picked(hero: int)
signal costume_requested(hero: int)

const WIDTH: float = 1240.0
const STAGE_HEIGHT: float = 190.0

var _cards: Array[Dictionary] = []
var _progress: Dictionary = {}
var _selected: int = 0
var _busy: bool = false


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
		# Beş kahramanda kartlar daralır: ad, sağdaki rozetlere değmeyecek boya iner.
		var name_size := _fit_size(HeroCatalog.name_of(hero), 34, card_width - 24.0 - 118.0 - 22.0)
		var name_label := Ui.text(HeroCatalog.name_of(hero), name_size, Color.WHITE, true)
		name_label.position = Vector2(16, STAGE_HEIGHT - 18.0 - name_size)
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
		pick.pressed.connect(func() -> void: _on_pick(hero))
		actions.add_child(pick)
		var dress := Ui.button("Kostüm", ButtonSkin.Role.NEUTRAL, 22)
		dress.name = "Costume%d" % hero
		dress.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN - 12)
		dress.pressed.connect(func() -> void:
			close()
			costume_requested.emit(hero))
		actions.add_child(dress)
		var shade := ColorRect.new()
		shade.name = "Shade%d" % hero
		shade.color = Color(Ui.NIGHT, 0.45)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.size = Vector2(card_width - 24.0, STAGE_HEIGHT)
		showcase.add_child(shade)
		var lock := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.85), Ui.GOLD_LIGHT, 16.0, 3.0), 12, 4, 14, 4))
		lock.name = "Lock%d" % hero
		lock.position = Vector2(12, 12)
		var lock_row := Ui.hbox(6)
		lock.add_child(lock_row)
		var feather := TextureRect.new()
		feather.texture = load(WalletRules.texture_path("feathers"))
		feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		feather.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		feather.custom_minimum_size = Vector2(30, 30)
		lock_row.add_child(feather)
		lock_row.add_child(Ui.text("Kilitli  ·  %d" % HeroUnlockRules.price(hero), 20, Ui.GOLD_LIGHT, true))
		showcase.add_child(lock)
		_cards.append({"card": card, "pick": pick, "dress": dress, "showcase": showcase, "lock": lock, "shade": shade})


## Yazının `width` genişliğe sığdığı en büyük boy (en fazla `largest`, en az 22).
static func _fit_size(words: String, largest: int, width: float) -> int:
	var probe := Ui.text(words, largest, Color.WHITE, true)
	var font := probe.get_theme_font(&"font")
	probe.free()
	var size := largest
	while size > 22 and font != null \
			and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


## Seçili kahramanın kartını vurgular.
func show_selected(selected: int) -> void:
	_selected = selected
	_refresh()


## Kayıt geldi: kilitler ve Mavi Tüy sayısı yenilenir.
func show_progress(progress: Dictionary) -> void:
	_progress = progress
	_refresh()


func _refresh() -> void:
	var feathers := WalletRules.amount(_progress, "feathers")
	for hero in _cards.size():
		var open := HeroUnlockRules.is_unlocked(_progress, hero)
		var chosen := open and hero == _selected
		var card := _cards[hero]["card"] as PanelContainer
		card.add_theme_stylebox_override("panel", Ui.padded(
			Ui.box(Color(Ui.NAVY, 0.55), Ui.GOLD if chosen else Color(Ui.CREAM, 0.2), 24.0, 5.0 if chosen else 3.0), 12, 12, 12, 12))
		WindowSkin.adapt(card)
		(_cards[hero]["shade"] as Control).visible = not open
		(_cards[hero]["lock"] as Control).visible = not open
		(_cards[hero]["dress"] as Control).visible = open
		var pick := _cards[hero]["pick"] as Button
		if open:
			pick.text = "Seçili" if chosen else "Seç"
			pick.disabled = chosen
			Ui.set_button_role(pick, ButtonSkin.Role.NEUTRAL)
		else:
			var price := HeroUnlockRules.price(hero)
			if feathers >= price:
				pick.text = "Aç  ·  %d Mavi Tüy" % price
			else:
				pick.text = "Mavi Tüy  %d / %d" % [feathers, price]
			pick.disabled = _busy or feathers < price
			Ui.set_button_role(pick, ButtonSkin.Role.POSITIVE)


func _on_pick(hero: int) -> void:
	if HeroUnlockRules.is_unlocked(_progress, hero):
		hero_picked.emit(hero)
		return
	if _busy:
		return
	_busy = true
	_refresh()
	var result: Dictionary = await Backend.season("unlock_hero", {"hero": hero})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_refresh()
		(_cards[hero]["pick"] as Button).text = error
		return
	_progress = Backend.progress
	Sfx.play(&"reward_pop")
	hero_picked.emit(hero)
	_refresh()


## Kahramanlara kayıttaki kostümlerini giydirir.
func show_costumes(progress: Dictionary) -> void:
	for hero in _cards.size():
		(_cards[hero]["showcase"] as HeroShowcase).set_costume(
			CostumeRules.equipped_of(progress, HeroCatalog.id_of(hero)))
