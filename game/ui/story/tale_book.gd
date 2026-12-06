class_name TaleBook
extends UiModal
## Masal Defteri (Krallık > Kütüphane): Kuzgun Tacı'nın hikâyesi sayfa sayfa.
## Açılış sayfası hep açıktır; her Taç Tüyü bir sayfa açar (bkz.
## StoryRules.pages). Altta kahramanların kısa geçmişleri durur.

const PAGE_TEXT: Color = Color("4a3d6e")

var _list: VBoxContainer
var _meter: CrownMeter


func _init() -> void:
	super("Masal Defteri", 860.0)
	name = "TaleBook"
	var top := CenterContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(top)
	_meter = CrownMeter.new(true)
	_meter.empty_color = Color(Ui.INK, 0.18)
	top.add_child(_meter)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = Ui.vbox(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)


## Sayfaları ilerleme kaydına göre yeniden kurar ve pencereyi açar.
func open_book(progress: Dictionary) -> void:
	rebuild(progress)
	open()


func rebuild(progress: Dictionary) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_meter.set_count(StoryRules.feathers(progress))
	var index := 0
	for page in StoryRules.pages(progress):
		_list.add_child(_page(page, index))
		index += 1
	var heading := Ui.text("Kahramanlar", 26, Ui.INK, true)
	heading.name = "HeroesHeading"
	_list.add_child(heading)
	for hero in HeroCatalog.count():
		_list.add_child(_page({
			"title": "%s %s" % [HeroCatalog.name_of(hero), HeroCatalog.given_name_of(hero)],
			"text": HeroCatalog.text(hero, "backstory"),
			"open": true,
			"color": Ui.CYAN,
		}, -1))


## Açık sayfa: renkli şerit, başlık ve metin. Kilitli sayfa: hangi bossun
## yenilmesi gerektiği.
func _page(page: Dictionary, index: int) -> Control:
	var open_page := bool(page.get("open", false))
	var card := Ui.panel(Ui.padded(Ui.box(Color("fff8e8") if open_page else Color("efe6d2"),
		Color(Ui.INK, 0.35), 18.0, 3.0), 16, 10, 16, 12))
	card.name = "Page%d" % index if index >= 0 else "HeroPage"
	var row := Ui.hbox(14)
	card.add_child(row)
	var stripe := ColorRect.new()
	stripe.color = page.get("color", Ui.GOLD) if open_page else Color(Ui.INK, 0.18)
	stripe.custom_minimum_size = Vector2(10, 0)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	var column := Ui.vbox(2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	if open_page:
		column.add_child(Ui.text(str(page.get("title", "")), 24, Ui.INK, true))
		var body := Ui.text(str(page.get("text", "")), 19, PAGE_TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(body)
	else:
		var chapter := int(page.get("chapter", 0))
		column.add_child(Ui.text("Kilitli sayfa", 22, Color(Ui.INK, 0.55), true))
		column.add_child(Ui.text("%s bölümünün bossunu yen: %s" % [HuntChapters.display_name(chapter),
			HuntChapters.text(chapter, "boss_name")], 18, Color(PAGE_TEXT, 0.7)))
	return card
