class_name ShopPage
extends UiPage
## Altın Dükkânı (tam sayfa; Kaan'ın onayı 2026-12-11). Kurallar: rastgele
## içerikli hiçbir şey satılmaz, her teklifin içeriği ve fiyatı baştan görünür,
## gerçek para yok (bkz. ShopRules).
##
## Sekmeler: "Fırsatlar" (solda Günün Yıldızı, 3B silah; sağda Günün Hediyesi
## ve altınla günün teklifleri) ve "Kostümler" (haftalık vitrin: renk tonu
## kostümler Mavi Tüy, destansı kostüm Mavi Elmas ile; seçili kostüm solda 3B
## kahramanın üstünde). Satın almayı backend yapar; bu sayfa gösterir ve ister.

## Alınan şeyler ödül kartlarıyla gösterilir (lobi ChestOpening'e verir).
signal purchased(title: String, cards: Array)

## Sayfanın rengi: [ışığın ortası, orta ton, kenar] (deniz yeşili).
const COLORS: Array = [Color("7df5d8"), Color("149c9f"), Color("0c2e55")]
const STAR_MIN: float = 380.0
const SIDE_MIN: float = 700.0
const GAP: int = 28
const TILE: float = 92.0
const CARD_GAP: int = 14
const TAG_INK: Color = Color("0e7f86")
const BAD: Color = Color("ffb3a8")

var _row: HBoxContainer
var _star: VBoxContainer
var _side: VBoxContainer
var _stage: Control
var _status: Label
var _progress: Dictionary = {}
var _today: String = ""
var _costume: int = 0
var _busy: bool = false


func _init() -> void:
	super._init("Dükkân", COLORS)
	name = "ShopPage"
	set_tabs(["Fırsatlar", "Kostümler"])
	tab_changed.connect(func(_index: int) -> void:
		_set_status("")
		_build())
	_row = Ui.hbox(GAP)
	_row.name = "Row"
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(_row)
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress, _today))
	Backend.gold_changed.connect(func(_gold: int) -> void:
		if is_open():
			_fill_wallet())


func open() -> void:
	_set_status("")
	show_progress(Backend.progress)
	super.open()
	_aim_light.call_deferred()


func _process(_delta: float) -> void:
	if is_open() and Engine.get_process_frames() % 30 == 0:
		_update_clock()


## Kaydı gösterir. `today` testler ve önizleme için (boşsa bugün).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_progress = progress
	_today = today if today != "" else LootRules.today_utc()
	_build()


func _build() -> void:
	if _today == "":
		_today = LootRules.today_utc()
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_star = Ui.vbox(6)
	_star.name = "Star"
	_star.custom_minimum_size = Vector2(STAR_MIN, 0)
	_star.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_star)
	_side = Ui.vbox(10)
	_side.name = "Side"
	_side.custom_minimum_size = Vector2(SIDE_MIN, 0)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.size_flags_stretch_ratio = 1.5
	_row.add_child(_side)
	_fill_wallet()
	if tab == 0:
		_build_offers()
	else:
		_build_costumes()
	_status = PageSkin.text("", Ui.TEXT_MIN, BAD, false)
	_status.name = "Status"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.visible = false
	_side.add_child(_status)
	_update_clock()
	_aim_light.call_deferred()


func _update_clock() -> void:
	var now := int(Time.get_unix_time_from_system())
	if tab == 0:
		set_note("clock", QuestRules.countdown(QuestRules.seconds_to_daily_reset(now)), "Yeni fırsatlara kalan süre")
	else:
		set_note("clock", QuestRules.countdown(QuestRules.seconds_to_weekly_reset(now)),
				"Vitrinin yenilenmesine kalan süre")


func _gold() -> int:
	return maxi(Backend.gold, 0)


func _fill_wallet() -> void:
	var entries: Array = []
	if Backend.gold >= 0:
		entries.append({"icon": ItemIcons.named("coin"), "text": Ui.number(Backend.gold), "name": "Gold", "tip": "Altın"})
	for id: String in ["feathers", "gems"]:
		entries.append({"icon": _currency(id), "text": Ui.number(WalletRules.amount(_progress, id)),
			"name": id.capitalize(), "tip": WalletRules.display_name(id)})
	set_wallet(entries)


func _set_status(content: String) -> void:
	if _status == null or not is_instance_valid(_status):
		return
	_status.text = content
	_status.visible = content != ""


# --- Fırsatlar ---

func _build_offers() -> void:
	var state := ShopRules.state_of(_progress, _today)
	var featured := ShopRules.featured(_today)
	_star.add_child(_tag("GÜNÜN YILDIZI"))
	_stage = _make_stage()
	_star.add_child(_stage)
	if not featured.is_empty():
		var item: Dictionary = featured["item"]
		var template := str(item["template"])
		var file := str(WeaponLook.MODELS.get(template, ""))
		if file != "":
			var view := ModelView.new(WeaponLook.DIR % file, Vector2(STAR_MIN, 280), {
				"fill": 0.92, "pitch": 0.0, "spin": 28.0, "yaw": 30.0, "recentre": true,
				"tilt": Vector3(-90, 0, 0), "lean": -38.0, "ambient": 0.75, "key": 1.1, "idle": false,
				"rim": Color("b8fff0")})
			view.set_anchors_preset(Control.PRESET_FULL_RECT)
			_stage.add_child(view)
		var name_label := _centered(PageSkin.text(ShopRules.title_of(featured), 46))
		name_label.name = "FeaturedName"
		_star.add_child(name_label)
		_star.add_child(_centered(PageSkin.text(_featured_detail(item), Ui.TEXT_MIN,
				PageSkin.rarity_text(str(item["rarity"])), false)))
		var bought := ShopRules.is_bought(state, ShopRules.FEATURED_ID)
		var action: Control
		if bought:
			action = _done_row("Alındı", 30, 88.0)
		else:
			var price := int(featured["price"])
			var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(price),
					_buy_role(_gold() >= price), 30)
			buy.custom_minimum_size = Vector2(280, 88)
			buy.pressed.connect(_buy.bind(ShopRules.FEATURED_ID, ShopRules.title_of(featured)))
			action = buy
		action.name = "BuyFeatured"
		action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_star.add_child(action)

	var grid := GridContainer.new()
	grid.name = "Offers"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(grid)
	grid.add_child(_gift_card(ShopRules.gift_taken(state, _today)))
	for entry in ShopRules.offers(_today):
		grid.add_child(_offer_card(entry, ShopRules.is_bought(state, str(entry["id"]))))


## "Nadir · Şövalye silahı · Kor Vuruş" (yan etki adı dahil).
static func _featured_detail(item: Dictionary) -> String:
	var template := GearRules.template(str(item["template"]))
	var parts: Array[String] = [str(GearRules.rarity(str(item["rarity"])).get("name", ""))]
	var owner := str(template.get("hero", ""))
	var slot := str(template.get("slot", ""))
	if owner != "":
		parts.append("%s %s" % [HeroCatalog.name_of(_hero_index(owner)), ShopRules.slot_owned_name(slot)])
	else:
		parts.append(ShopRules.slot_name(slot).capitalize())
	for perk_id: Variant in item.get("perks", []):
		parts.append(str(GearRules.perk(str(perk_id)).get("name", "")))
	return " · ".join(parts)


func _gift_card(taken: bool) -> Control:
	var action: Control
	if taken:
		action = _done_row("Alındı", 24, 62.0)
	else:
		var take := Ui.button("ÜCRETSİZ AL", ButtonSkin.Role.POSITIVE, 24)
		take.custom_minimum_size = Vector2(0, 62)
		take.pressed.connect(_take_gift)
		action = take
	action.name = "Gift"
	return _card(RewardArt.gold_texture(), "common", "Günün Hediyesi",
			"%s altın" % Ui.number(ShopRules.gift_gold()), action, taken)


func _offer_card(entry: Dictionary, bought: bool) -> Control:
	var id := str(entry["id"])
	var texture: Texture2D
	match str(entry["type"]):
		"item":
			texture = ItemIcons.for_template(str((entry["item"] as Dictionary)["template"]))
		"materials":
			texture = ItemIcons.for_material(str(entry["material"]))
		_:
			texture = _currency(str(entry.get("currency", "")))
	var action: Control
	if bought:
		action = _done_row("Alındı", 24, 62.0)
	else:
		var price := int(entry["price"])
		var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(price),
				_buy_role(_gold() >= price), 26)
		buy.custom_minimum_size = Vector2(0, 62)
		buy.pressed.connect(_buy.bind(id, ShopRules.title_of(entry)))
		action = buy
	action.name = "Buy_" + id
	var card := _card(texture, ShopRules.rarity_of(entry), ShopRules.title_of(entry),
			ShopRules.detail_of(entry), action, bought)
	card.name = "Offer_" + id
	return card


func _card(texture: Texture2D, rarity_id: String, title_text: String, detail_text: String,
		action: Control, faded: bool) -> Control:
	var card := PageSkin.plate(PageSkin.ROW, 22.0, 6.0, 0.08).set_padding(14, 14, 14, 12)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var tile := PageSkin.item_tile(texture, rarity_id, TILE)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if faded:
		tile.modulate = Color(1, 1, 1, 0.45)
	column.add_child(tile)
	column.add_child(_centered(PageSkin.text(title_text, 24)))
	column.add_child(_centered(PageSkin.text(detail_text, Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(action)
	return card


# --- Kostümler ---

func _build_costumes() -> void:
	var showcase := ShopRules.costumes(_today)
	if showcase.is_empty():
		return
	_costume = clampi(_costume, 0, showcase.size() - 1)
	var owned: Array = CostumeRules.state_of(_progress)["owned"]
	var entry: Dictionary = showcase[_costume]
	var id := str(entry["id"])
	var hero := _hero_index(CostumeRules.hero_of(id))
	_stage = _make_stage()
	_star.add_child(_stage)
	var view := ModelView.new(HeroCatalog.model_path(hero), Vector2(STAR_MIN, 300), {
		"scale": HeroCatalog.MODEL_SCALE, "fill": 0.6, "pitch": 0.1, "lift": 0.04, "yaw": 14.0, "tall": true,
		"rim": Color("b8fff0")})
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.offset_top = 10.0
	_stage.add_child(view)
	if view.model != null:
		CostumeLook.apply(view.model, id)
	var rarity_id := CostumeRules.rarity_of(id)
	var name_label := _centered(PageSkin.text(CostumeRules.display_name(id), 46))
	name_label.name = "CostumeName"
	_star.add_child(name_label)
	_star.add_child(_centered(PageSkin.text("%s · %s kostümü" % [
			str(GearRules.rarity(rarity_id).get("name", "")), HeroCatalog.name_of(hero)],
			Ui.TEXT_MIN, PageSkin.rarity_text(rarity_id), false)))
	var action: Control
	if owned.has(id):
		action = _done_row("Sende", 30, 88.0)
	else:
		var currency := str(entry["currency"])
		var price := int(entry["price"])
		var buy := PageSkin.price_button("Al", _currency(currency), Ui.number(price),
				_buy_role(WalletRules.amount(_progress, currency) >= price), 30)
		buy.custom_minimum_size = Vector2(280, 88)
		buy.pressed.connect(_buy_costume.bind(id))
		action = buy
	action.name = "BuyCostume"
	action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_star.add_child(action)

	var grid := GridContainer.new()
	grid.name = "Costumes"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(grid)
	for index in showcase.size():
		var card := _costume_card(showcase[index], index == _costume, owned.has(str(showcase[index]["id"])))
		card.gui_input.connect(_on_costume_input.bind(index))
		grid.add_child(card)
	var note := PageSkin.text("Kostümler yalnızca görünüştür, güç vermez.", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_side.add_child(note)


func _on_costume_input(event: InputEvent, index: int) -> void:
	var released := (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed)
	if released and index != _costume:
		select_costume(index)


## Vitrindeki kostümü seçer (solda 3B kahramanda gösterilir).
func select_costume(index: int) -> void:
	_costume = index
	Sfx.play(&"ui_tap")
	_set_status("")
	_build()


func _costume_card(entry: Dictionary, selected: bool, owned: bool) -> Control:
	var id := str(entry["id"])
	var rarity_id := CostumeRules.rarity_of(id)
	var card := PageSkin.plate(PageSkin.PANEL if selected else PageSkin.ROW, 22.0, 6.0, 0.08).set_padding(14, 12, 14, 10)
	card.name = "Costume_" + id
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	if selected:
		card.set_ring(4.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var tile := PageSkin.item_tile(Ui.portrait(CostumeRules.hero_of(id) + "_full"), rarity_id, 108.0)
	(tile.get_node(^"Art") as TextureRect).material = CostumeLook.portrait_material(id)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(tile)
	column.add_child(_centered(PageSkin.text(CostumeRules.display_name(id), 23)))
	column.add_child(_centered(PageSkin.text(HeroCatalog.name_of(_hero_index(CostumeRules.hero_of(id))),
			Ui.TEXT_MIN, PageSkin.rarity_text(rarity_id), false)))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var foot := Ui.hbox(6)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.custom_minimum_size = Vector2(0, 36)
	if owned:
		foot.add_child(Ui.icon_rect("check", 24.0, PageSkin.BETTER))
		foot.add_child(PageSkin.text("Sende", 22, PageSkin.BETTER))
	else:
		foot.add_child(PageSkin.picture(_currency(str(entry["currency"])), 30.0))
		foot.add_child(PageSkin.text(Ui.number(int(entry["price"])), 24))
	column.add_child(foot)
	for node in card.find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


# --- Satın alma ---

func _buy(id: String, title_text: String) -> void:
	await _request("shop_buy", {"offer": id}, PageSkin.upper(title_text))


func _take_gift() -> void:
	await _request("shop_gift", {}, PageSkin.upper("Günün Hediyesi"))


func _buy_costume(id: String) -> void:
	await _request("shop_costume", {"costume": id}, PageSkin.upper(CostumeRules.display_name(id)))


func _request(action: String, payload: Dictionary, title_text: String) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season(action, payload)
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_set_status(error)
		return
	Sfx.play(&"ui_confirm")
	_set_status("")
	purchased.emit(title_text, result.get("cards", []))


# --- Ortak ---

## "Al" her zaman yeşildir; karşılanamıyorsa gri (sayfa sisteminin 4. kuralı).
static func _buy_role(affordable: bool) -> ButtonSkin.Role:
	return ButtonSkin.Role.POSITIVE if affordable else ButtonSkin.Role.QUIET


static func _done_row(content: String, size: int, height: float) -> Control:
	var done := Ui.hbox(6)
	done.alignment = BoxContainer.ALIGNMENT_CENTER
	done.custom_minimum_size = Vector2(0, height)
	done.add_child(Ui.icon_rect("check", size + 2.0, PageSkin.BETTER))
	done.add_child(PageSkin.text(content, size, PageSkin.BETTER))
	return done


func _make_stage() -> Control:
	var stage := Control.new()
	stage.name = "Stage"
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.item_rect_changed.connect(_aim_light)
	return stage


## Zemindeki ışık sayfanın yıldızının arkasından yayılır.
func _aim_light() -> void:
	if not is_inside_tree() or _stage == null or not is_instance_valid(_stage):
		return
	var rect := _stage.get_global_rect()
	set_light(rect.position + rect.size * Vector2(0.5, 0.52) - global_position)


static func _tag(content: String) -> Control:
	var tag := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 17.0, 0.0), 14, 2, 14, 2))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.add_child(Ui.text(content, 18, TAG_INK, true))
	return tag


static func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func _currency(id: String) -> Texture2D:
	return load(WalletRules.texture_path(id)) as Texture2D


static func _hero_index(hero_id: String) -> int:
	for index in HeroCatalog.count():
		if HeroCatalog.id_of(index) == hero_id:
			return index
	return 0
