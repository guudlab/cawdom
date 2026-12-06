class_name DifficultyModal
extends UiModal
## Zorluk seç penceresi: seçili bölüm için Normal, Zor ve Kâbus kartları.
## Her kart düşman gücünü, ödül çarpanını, ek kuralı ve kilidini gösterir.
## "Seç" kademeyi Session.tier'a yazar; "Ava çık" ayrıca avı başlatır.
## Kural ve kayıt DifficultyRules'tadır; pencere yalnızca gösterir.

## Kademe seçildi; `play`: hemen ava çıkılsın.
signal tier_chosen(tier: int, play: bool)

const CARD_SIZE: Vector2 = Vector2(290, 0)
const CARD_FILL: Array[Color] = [Color("e4f3dc"), Color("fff0cf"), Color("ece4fb")]
const STAR_ON: Texture2D = preload("res://assets/ui/rewards/star_gold.png")
const STAR_OFF: Texture2D = preload("res://assets/ui/rewards/star_empty.png")

var _cards: HBoxContainer
var _chapter: int = 0


func _init() -> void:
	super("Zorluk seç", 980.0, "skull")
	name = "DifficultyModal"
	_cards = Ui.hbox(18)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_cards)


## Pencereyi `chapter` bölümü için açar.
func open_for(chapter: int) -> void:
	_chapter = chapter
	set_title("%s · Zorluk seç" % HuntChapters.display_name(chapter))
	_rebuild()
	open()


func _rebuild() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var progress := Backend.progress
	var best := DifficultyRules.best_cleared(progress, _chapter)
	for tier in DifficultyRules.count():
		_cards.add_child(_card(tier, progress, best))


func _card(tier: int, progress: Dictionary, best: int) -> Control:
	var unlocked := DifficultyRules.is_unlocked(progress, _chapter, tier)
	var selected := tier == DifficultyRules.clamp_tier(Session.tier)
	var cleared := best >= tier
	var style := Ui.box(CARD_FILL[tier % CARD_FILL.size()], Ui.GOLD if selected else Ui.INK, 24.0,
			6.0 if selected else 4.0)
	style.shadow_color = Color(Ui.INK, 0.9)
	style.shadow_offset = Vector2(0, 5)
	var card := Ui.panel(Ui.padded(style, 20, 16, 20, 18))
	card.name = "Tier_%s" % str(DifficultyRules.tier(tier).get("id", tier))
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not unlocked:
		card.modulate = Color(1, 1, 1, 0.78)
	var box := Ui.vbox(6)
	card.add_child(box)

	box.add_child(Ui.text(DifficultyRules.display_name(tier), 32, Ui.INK, true))
	# Bu kademe için yıldızlar: kademeye kadar her biri bir önceki zorluğu gösterir.
	var stars := Ui.hbox(4)
	for i in tier + 1:
		var star := TextureRect.new()
		star.texture = STAR_ON if best >= i else STAR_OFF
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(30, 30)
		stars.add_child(star)
	box.add_child(stars)
	var state := "Tamamlandı" if cleared else ("Açık" if unlocked else
			"%s'u bitirince açılır" % DifficultyRules.display_name(tier - 1))
	box.add_child(Ui.text(state, 17, Color("2e9e4f") if cleared else Color("6e6590"), false, true))
	box.add_child(_row("Düşman gücü", "x" + _num(DifficultyRules.health(tier))))
	box.add_child(_row("Altın ve XP", "x" + _num(DifficultyRules.reward(tier))))

	var rule_style := Ui.box(Color(Ui.INK, 0.08), Color(0, 0, 0, 0), 12.0, 0.0)
	var rule := Ui.panel(Ui.padded(rule_style, 10, 6, 10, 8))
	var rule_text := Ui.text(str(DifficultyRules.tier(tier).get("text", "")), 16, Color("4a3d6e"), false, true)
	rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule_text.custom_minimum_size = Vector2(220, 0)
	rule.add_child(rule_text)
	box.add_child(rule)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var label := "Ava çık" if selected else "Seç"
	var role := ButtonSkin.Role.POSITIVE if selected else ButtonSkin.Role.NEUTRAL
	if not unlocked:
		label = "Kilitli"
		role = ButtonSkin.Role.QUIET
	var button := Ui.button(label, role, 26)
	button.name = "Pick_%s" % str(DifficultyRules.tier(tier).get("id", tier))
	button.custom_minimum_size = Vector2(0, 66)
	button.disabled = not unlocked
	if not unlocked:
		button.icon = Ui.icon("lock")
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 26)
	button.pressed.connect(func() -> void:
		Session.tier = tier
		tier_chosen.emit(tier, selected)
		if selected:
			close()
		else:
			_rebuild())
	box.add_child(button)
	return card


func _row(title: String, value: String) -> Control:
	var row := Ui.hbox(8)
	var name_label := Ui.text(title, 20, Ui.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(Ui.text(value, 20, Ui.INK, true))
	return row


## 1.5 -> "1,5", 2.0 -> "2".
static func _num(value: float) -> String:
	return String.num(value, 1).replace(".", ",").trim_suffix(",0")
