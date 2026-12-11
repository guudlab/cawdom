class_name ShopPage
extends UiPage
## Dükkân sayfası TASLAĞI (önizleme; Kaan'ın onayı bekleniyor, 2026-12-11).
## Kurallar: rastgele içerikli hiçbir şey satılmaz, her teklifin içeriği ve
## fiyatı baştan görünür, gerçek parayla güç satılmaz.
##
## Sekmeler: "Fırsatlar" (altınla günlük teklifler; solda günün yıldızı 3B) ve
## "Kostümler" (Mavi Tüy ve Mavi Elmas ile görünüşler; solda kahraman 3B).
## Veriler şimdilik bu dosyadaki örneklerdir; gerçek sürümde data/shop.json ve
## ShopRules'tan gelir, satın almayı backend yapar.

## Sayfanın rengi: [ışığın ortası, orta ton, kenar] (deniz yeşili).
const COLORS: Array = [Color("7df5d8"), Color("149c9f"), Color("0c2e55")]
const STAR_MIN: float = 380.0
const SIDE_MIN: float = 700.0
const GAP: int = 28
const TILE: float = 92.0
const CARD_GAP: int = 14

## Örnek veriler (önizleme).
const FEATURED: Dictionary = {"template": "kilic_dev", "rarity": "rare", "name": "Dev Kılıcı",
	"detail": "Nadir · Şövalye silahı", "price": 900}
const OFFERS: Array = [
	{"kind": "gift", "name": "Günün Hediyesi", "detail": "150 altın", "icon": "gold", "rarity": "common"},
	{"name": "Diken Lifi", "detail": "x10", "material": "diken_lifi", "rarity": "common", "price": 180},
	{"name": "Mavi Tüy", "detail": "x5", "icon": "feathers", "rarity": "rare", "price": 400},
	{"name": "Demir Zırh", "detail": "Sıradan zırh", "template": "zirh_demir", "rarity": "common", "price": 350, "sold": true},
	{"name": "Yosun Kabuğu", "detail": "x6", "material": "yosun_kabugu", "rarity": "common", "price": 220},
	{"name": "Seviye Puanı", "detail": "x30", "icon": "level_points", "rarity": "rare", "price": 300},
]
const COSTUMES: Array = [
	{"id": "sovalye_ates", "price": 40, "currency": "feathers"},
	{"id": "sovalye_buz", "price": 40, "currency": "feathers"},
	{"id": "sovalye_orman", "price": 40, "currency": "feathers", "owned": true},
	{"id": "okcu_ates", "price": 40, "currency": "feathers"},
	{"id": "buyucu_buz", "price": 40, "currency": "feathers"},
	{"id": "sovalye_gece", "price": 350, "currency": "gems"},
]

var _row: HBoxContainer
var _star: VBoxContainer
var _side: VBoxContainer
var _stage: Control
var _costume: int = 0


func _init() -> void:
	super._init("Dükkân", COLORS)
	name = "ShopPage"
	set_tabs(["Fırsatlar", "Kostümler"])
	tab_changed.connect(func(_index: int) -> void: _build())
	_row = Ui.hbox(GAP)
	_row.name = "Row"
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(_row)
	_build()


func open() -> void:
	super.open()
	_aim_light.call_deferred()


func _build() -> void:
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
		set_note("clock", "17 sa 34 dk", "Yeni fırsatlara kalan süre")
		_build_offers()
	else:
		set_note("clock", "4 gün", "Vitrinin yenilenmesine kalan süre")
		_build_costumes()
	_aim_light.call_deferred()


func _fill_wallet() -> void:
	set_wallet([
		{"icon": ItemIcons.named("coin"), "text": Ui.number(3265), "name": "Gold", "tip": "Altın"},
		{"icon": _currency("feathers"), "text": "85", "name": "Feathers", "tip": "Mavi Tüy"},
		{"icon": _currency("gems"), "text": "12", "name": "Gems", "tip": "Mavi Elmas"},
	])


# --- Fırsatlar ---

func _build_offers() -> void:
	_star.add_child(_tag("GÜNÜN YILDIZI"))
	_stage = _make_stage()
	_star.add_child(_stage)
	var file := str(WeaponLook.MODELS.get(str(FEATURED["template"]), ""))
	var view := ModelView.new(WeaponLook.DIR % file, Vector2(STAR_MIN, 280), {
		"fill": 0.92, "pitch": 0.0, "spin": 28.0, "yaw": 30.0, "recentre": true,
		"tilt": Vector3(-90, 0, 0), "lean": -38.0, "ambient": 0.75, "key": 1.1, "idle": false,
		"rim": Color("b8fff0")})
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(view)
	_star.add_child(_centered(PageSkin.text(str(FEATURED["name"]), 46)))
	_star.add_child(_centered(PageSkin.text(str(FEATURED["detail"]), Ui.TEXT_MIN,
			PageSkin.rarity_text(str(FEATURED["rarity"])), false)))
	var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(int(FEATURED["price"])),
			ButtonSkin.Role.POSITIVE, 30)
	buy.name = "BuyFeatured"
	buy.custom_minimum_size = Vector2(280, 88)
	buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_star.add_child(buy)

	var grid := GridContainer.new()
	grid.name = "Offers"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(grid)
	for offer: Dictionary in OFFERS:
		grid.add_child(_offer_card(offer))


func _offer_card(offer: Dictionary) -> Control:
	var sold := bool(offer.get("sold", false))
	var gift := str(offer.get("kind", "")) == "gift"
	var card := PageSkin.plate(PageSkin.ROW, 22.0, 6.0, 0.08).set_padding(14, 14, 14, 12)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var texture: Texture2D
	if offer.has("template"):
		texture = ItemIcons.for_template(str(offer["template"]))
	elif offer.has("material"):
		texture = ItemIcons.for_material(str(offer["material"]))
	elif str(offer.get("icon", "")) == "gold":
		texture = RewardArt.gold_texture()
	else:
		texture = _currency(str(offer.get("icon", "")))
	var tile := PageSkin.item_tile(texture, str(offer["rarity"]), TILE)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if sold:
		tile.modulate = Color(1, 1, 1, 0.45)
	column.add_child(tile)
	var title := PageSkin.text(str(offer["name"]), 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var detail := PageSkin.text(str(offer["detail"]), Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var action: Control
	if sold:
		var done := Ui.hbox(6)
		done.alignment = BoxContainer.ALIGNMENT_CENTER
		done.custom_minimum_size = Vector2(0, 62)
		done.add_child(Ui.icon_rect("check", 26.0, PageSkin.BETTER))
		done.add_child(PageSkin.text("Alındı", 24, PageSkin.BETTER))
		action = done
	elif gift:
		var take := Ui.button("ÜCRETSİZ AL", ButtonSkin.Role.POSITIVE, 24)
		take.custom_minimum_size = Vector2(0, 62)
		action = take
	else:
		var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(int(offer["price"])),
				ButtonSkin.Role.POSITIVE, 26)
		buy.custom_minimum_size = Vector2(0, 62)
		action = buy
	column.add_child(action)
	return card


# --- Kostümler ---

func _build_costumes() -> void:
	var entry: Dictionary = COSTUMES[_costume]
	var id := str(entry["id"])
	var hero_id := CostumeRules.hero_of(id)
	var hero := _hero_index(hero_id)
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
	_star.add_child(_centered(PageSkin.text(CostumeRules.display_name(id), 46)))
	_star.add_child(_centered(PageSkin.text("%s · %s kostümü" % [
			str(GearRules.rarity(rarity_id).get("name", "")), HeroCatalog.name_of(hero)],
			Ui.TEXT_MIN, PageSkin.rarity_text(rarity_id), false)))
	var buy := PageSkin.price_button("Al", _currency(str(entry["currency"])), str(entry["price"]),
			ButtonSkin.Role.POSITIVE, 30)
	buy.name = "BuyCostume"
	buy.custom_minimum_size = Vector2(280, 88)
	buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_star.add_child(buy)

	var grid := GridContainer.new()
	grid.name = "Costumes"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(grid)
	for index in COSTUMES.size():
		grid.add_child(_costume_card(COSTUMES[index], index == _costume))
	var note := PageSkin.text("Kostümler yalnızca görünüştür, güç vermez.", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_side.add_child(note)


func _costume_card(entry: Dictionary, selected: bool) -> Control:
	var id := str(entry["id"])
	var owned := bool(entry.get("owned", false))
	var rarity_id := CostumeRules.rarity_of(id)
	var card := PageSkin.plate(PageSkin.PANEL if selected else PageSkin.ROW, 22.0, 6.0, 0.08).set_padding(14, 12, 14, 10)
	if selected:
		card.set_ring(4.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var tile := PageSkin.item_tile(Ui.portrait(CostumeRules.hero_of(id) + "_full"), rarity_id, 108.0)
	(tile.get_node(^"Art") as TextureRect).material = CostumeLook.portrait_material(id)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(tile)
	var title := PageSkin.text(CostumeRules.display_name(id), 23)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var hero := PageSkin.text(HeroCatalog.name_of(_hero_index(CostumeRules.hero_of(id))), Ui.TEXT_MIN,
			PageSkin.rarity_text(rarity_id), false)
	hero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hero)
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
		foot.add_child(PageSkin.text(str(entry["price"]), 24))
	column.add_child(foot)
	return card


# --- Ortak ---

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
	tag.add_child(Ui.text(content, 18, Color("0e7f86"), true))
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
