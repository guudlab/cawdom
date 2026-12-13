class_name ShopPage
extends UiPage
## Altın Dükkânı (tam sayfa; Kaan'ın onayı 2026-12-11). Kurallar: gerçek para
## yok; sandıklar rastgele içeriklidir ve her sandık kartındaki "Ne çıkar?"
## olasılıkları gösterir (ChestOddsModal); diğer tekliflerin içeriği ve fiyatı
## baştan görünür; kostümler yalnızca Mavi Elmas ile (bkz. ShopRules).
##
## Görünüş "Kuzgun Vitrini" (Kaan'ın seçimi 2026-12-13): koyu mor sahnede Günün
## Yıldızı spot ışığı altında kaidenin üstüne iner; teklif kartlarının resmi
## kartın üst kenarından taşar ve arkasında kendi renginde parıltı vardır;
## satın alınca paralar cüzdandan karta uçar, karta "ALINDI" damgası vurulur
## (bkz. ShopFx).
##
## Sekmeler: "Fırsatlar" (solda Günün Yıldızı, 3B silah; sağda ücretsiz Günün
## Sandığı ve altınla günün teklifleri, Altın Sandık dahil) ve "Kostümler"
## (haftalık vitrin, hepsi Mavi Elmas ile; seçili kostüm solda 3B kahramanın
## üstünde). Satın almayı backend yapar; bu sayfa gösterir ve ister.

## Alınan şeyler ödül kartlarıyla gösterilir (lobi ChestOpening'e verir).
## `chest`: sandık açıldıysa türü (açılış sandıkla oynar), yoksa "".
signal purchased(title: String, chest: String, cards: Array)

## Sayfanın rengi: [ışığın ortası, orta ton, kenar] (kuzgun moru).
const COLORS: Array = [Color("8f6cff"), Color("3b2496"), Color("140b36")]
## Teklif kartının plakası [üst, alt, alt kenar]; hediye kartı altın.
const CARD_COLORS: Array = [Color("4d39a8"), Color("2c1d70"), Color("1b1148")]
const GIFT_COLORS: Array = [Color("ffcf4d"), Color("f08a12"), Color("a45200")]
const GIFT_TAG: Color = Color("ff3d6e")
const GIFT_INK: Color = Color("8a3f00")
const CARD_HEIGHT: float = 236.0
const ART: float = 132.0
## Kartın resmi üst kenardan bu kadar taşar.
const ART_RISE: float = 30.0
const RIBBON: Color = Color("ffc93a")
const RIBBON_INK: Color = Color("7a3c00")
const STAR_MIN: float = 380.0
const SIDE_MIN: float = 700.0
const GAP: int = 28
const TILE: float = 92.0
const CARD_GAP: int = 14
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
## Sayfa açılınca bir kez: Günün Yıldızı iner, kartlar sırayla gelir.
var _intro: bool = false
## Az önce alınan teklif (yeniden kurulunca damgası vurularak iner).
var _just_bought: String = ""
## Uçan paraların katmanı (sayfanın en üstünde).
var _fx_layer: Control
## Sandıkların "Ne çıkar?" penceresi.
var _odds: ChestOddsModal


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
	_fx_layer = Control.new()
	_fx_layer.name = "Fx"
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)
	_odds = ChestOddsModal.new()
	add_child(_odds)


func open() -> void:
	_intro = not LocalProfile.reduce_effects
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
	_just_bought = ""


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
	_star.add_child(_ribbon("GÜNÜN YILDIZI"))
	_stage = _make_stage()
	_star.add_child(_stage)
	var calm := LocalProfile.reduce_effects
	if not featured.is_empty():
		var item: Dictionary = featured["item"]
		var template := str(item["template"])
		var rarity_color: Color = PageSkin.rarity(str(item["rarity"]))[0]
		ShopFx.dress_stage(_stage, rarity_color, calm)
		var file := str(WeaponLook.MODELS.get(template, ""))
		if file != "":
			var view := ModelView.new(WeaponLook.DIR % file, Vector2(STAR_MIN, 240), {
				"fill": 0.86, "pitch": 0.0, "spin": 28.0, "yaw": 30.0, "recentre": true,
				"tilt": Vector3(-90, 0, 0), "lean": -38.0, "ambient": 0.8, "key": 1.15, "idle": false,
				"rim": rarity_color})
			view.name = "Featured"
			view.set_anchors_preset(Control.PRESET_FULL_RECT)
			view.offset_bottom = -78.0
			_stage.add_child(view)
			if _intro:
				_drop_in(view)
		if not calm:
			_stage.resized.connect(func() -> void:
				var old := _stage.get_node_or_null(^"Sparkles")
				if old != null:
					old.queue_free()
				var made := ShopFx.sparkles(_stage, Vector2(_stage.size.x * 0.5, _stage.size.y * 0.5 - 30.0),
						Vector2(_stage.size.x * 0.28, _stage.size.y * 0.3), rarity_color.lightened(0.4))
				made.name = "Sparkles", CONNECT_ONE_SHOT)
		var name_label := _centered(PageSkin.text(ShopRules.title_of(featured), 50))
		name_label.name = "FeaturedName"
		name_label.add_theme_color_override("font_shadow_color", Color(rarity_color.darkened(0.6), 0.8))
		_star.add_child(name_label)
		_star.add_child(_detail_chips(_featured_detail(item), str(item["rarity"])))
		var bought := ShopRules.is_bought(state, ShopRules.FEATURED_ID)
		var action: Control
		if bought:
			action = ShopFx.stamp("Alındı", _just_bought == ShopRules.FEATURED_ID)
			action.custom_minimum_size = Vector2(0, 88)
		else:
			var price := int(featured["price"])
			var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(price),
					_buy_role(_gold() >= price), 30)
			buy.custom_minimum_size = Vector2(280, 88)
			buy.pressed.connect(_buy.bind(ShopRules.FEATURED_ID, ShopRules.title_of(featured), buy))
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
	if _intro:
		_intro = false
		_play_cascade.call_deferred(grid)


func _play_cascade(grid: Variant) -> void:
	await get_tree().process_frame
	if is_instance_valid(grid):
		ShopFx.cascade(grid.get_children(), 0.35)


## Günün Yıldızı yukarıdan düşer, kaideye yaylanarak oturur.
func _drop_in(view: Control) -> void:
	view.modulate.a = 0.0
	var tween := view.create_tween()
	tween.tween_interval(0.12)
	tween.tween_callback(func() -> void:
		var rest := view.position.y
		view.position.y = rest - 320.0
		view.modulate.a = 1.0
		var fall := view.create_tween()
		fall.tween_property(view, "position:y", rest, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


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


## Günün Sandığı: ücretsiz, günde bir; içeriği rastgele ("Ne çıkar?").
func _gift_card(taken: bool) -> Control:
	var chest_id := ShopRules.gift_chest()
	var action: Control
	if taken:
		action = ShopFx.stamp("Alındı", _just_bought == "gift")
	else:
		var take := Ui.button("Ücretsiz aç", ButtonSkin.Role.POSITIVE, 24)
		take.custom_minimum_size = Vector2(0, 58)
		take.pressed.connect(_take_gift.bind(take))
		action = take
	action.name = "Gift"
	var chest := RewardArt.chest_texture(chest_id)
	var card := _card(chest, Color("fff1b0"), "Günün Sandığı",
			ChestRules.display_name(chest_id), "", action, taken, GIFT_COLORS)
	card.name = "GiftCard"
	_add_odds_button(card, chest_id)
	if not taken:
		var tag := Ui.panel(Ui.padded(Ui.box(GIFT_TAG, GIFT_TAG, 10.0, 0.0), 12, 1, 12, 3))
		tag.name = "FreeTag"
		tag.add_child(Ui.text("ÜCRETSİZ!", 17, Color.WHITE, true))
		tag.position = Vector2(-10, 10)
		tag.rotation_degrees = -10.0
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(card.get_node(^"Inside") as Control).add_child(tag)
		if not LocalProfile.reduce_effects:
			ShopFx.wiggle(card.get_node(^"Inside/Art") as Control)
	return card


## Sandık kartının sağ üst köşesine "?" düğmesi: olasılık penceresini açar.
func _add_odds_button(card: Control, chest_id: String) -> void:
	var info := Button.new()
	info.name = "Odds"
	info.text = "?"
	info.tooltip_text = "Ne çıkar?"
	info.focus_mode = Control.FOCUS_NONE
	info.add_theme_font_override("font", Ui.font(true, true))
	info.add_theme_font_size_override("font_size", 26)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		info.add_theme_color_override(state, PageSkin.INK)
	var round := Ui.box(Color.WHITE, PageSkin.INK, 25.0, 3.0)
	round.content_margin_left = 0.0
	round.content_margin_right = 0.0
	round.content_margin_top = 0.0
	round.content_margin_bottom = 0.0
	for state: String in ["normal", "hover", "pressed"]:
		info.add_theme_stylebox_override(state, round)
	info.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	PressFeel.attach(info, &"ui_tap")
	info.custom_minimum_size = Vector2(50, 50)
	info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info.offset_left = -50.0
	info.offset_right = 0.0
	info.offset_top = 8.0
	info.offset_bottom = 58.0
	info.pressed.connect(func() -> void: open_odds(chest_id))
	(card.get_node(^"Inside") as Control).add_child(info)


## Sandığın olasılık penceresini açar.
func open_odds(chest_id: String) -> void:
	Sfx.play(&"ui_tap")
	_odds.open_for(chest_id)


func _offer_card(entry: Dictionary, bought: bool) -> Control:
	var id := str(entry["id"])
	var texture: Texture2D
	match str(entry["type"]):
		"item":
			texture = ItemIcons.for_template(str((entry["item"] as Dictionary)["template"]))
		"materials":
			texture = ItemIcons.for_material(str(entry["material"]))
		"chest":
			texture = RewardArt.chest_texture(str(entry["chest"]))
		_:
			texture = _currency(str(entry.get("currency", "")))
	var action: Control
	if bought:
		action = ShopFx.stamp("Alındı", _just_bought == id)
	else:
		var price := int(entry["price"])
		var buy := PageSkin.price_button("Al", ItemIcons.named("coin"), Ui.number(price),
				_buy_role(_gold() >= price), 26)
		buy.custom_minimum_size = Vector2(0, 58)
		buy.pressed.connect(_buy.bind(id, ShopRules.title_of(entry), buy))
		action = buy
	action.name = "Buy_" + id
	var detail := ShopRules.detail_of(entry)
	var amount := detail if detail.begins_with("x") else ""
	var sub := detail if amount == "" else _use_of(entry)
	var card := _card(texture, ShopFx.tint_of(texture), ShopRules.title_of(entry), sub, amount,
			action, bought, CARD_COLORS)
	card.name = "Offer_" + id
	if str(entry.get("type", "")) == "chest":
		_add_odds_button(card, str(entry["chest"]))
	if amount != "" and str(entry.get("type", "")) == "currency":
		card.set_meta(&"wallet", str(entry.get("currency", "")).capitalize())
	card.set_meta(&"art", texture)
	return card


## Malzemenin ve paranın ne işe yaradığı (kartın alt satırı).
static func _use_of(entry: Dictionary) -> String:
	match str(entry.get("type", "")):
		"currency":
			return "Kahraman kilidi" if str(entry.get("currency", "")) == "feathers" else WalletRules.display_name(str(entry["currency"]))
		"materials":
			return "Üretim malzemesi"
	return ""


## Teklif kartı (Kuzgun Vitrini): plakanın üstünde eşyanın renginde parıltı,
## üst kenardan taşan büyük resim, "x25" çıkartması, ad, alt satır ve düğme
## (ya da "ALINDI" damgası). İçerik "Inside" düğümündedir.
func _card(texture: Texture2D, glow_color: Color, title_text: String, detail_text: String,
		amount: String, action: Control, faded: bool, colors: Array) -> Control:
	var card := PageSkin.plate(colors, 26.0, 8.0, 0.12).set_padding(16, 0, 16, 16)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	var gift := colors == GIFT_COLORS
	var inside := Control.new()
	inside.name = "Inside"
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inside)
	var glow := ShopFx.glow(glow_color)
	glow.set_anchors_preset(Control.PRESET_CENTER_TOP)
	glow.offset_left = -100.0
	glow.offset_right = 100.0
	glow.offset_top = 0.0
	glow.offset_bottom = 120.0
	glow.modulate.a = 0.0 if gift else 0.8
	inside.add_child(glow)
	var art := PageSkin.picture(texture, ART)
	art.name = "Art"
	art.set_anchors_preset(Control.PRESET_CENTER_TOP)
	art.offset_left = -ART * 0.5
	art.offset_right = ART * 0.5
	art.offset_top = -ART_RISE
	art.offset_bottom = ART - ART_RISE
	art.pivot_offset = Vector2(ART * 0.5, ART * 0.8)
	inside.add_child(art)
	if faded:
		art.modulate = Color(0.55, 0.55, 0.6, 0.7)
		glow.visible = false
	if amount != "":
		var sticker := Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 12.0, 0.0), 10, 0, 10, 2))
		sticker.name = "Amount"
		sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sticker.add_child(Ui.text(amount, 22, PageSkin.INK, true))
		sticker.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		sticker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		sticker.offset_right = 4.0
		sticker.offset_top = 70.0
		sticker.rotation_degrees = 8.0
		inside.add_child(sticker)
	var shade := GIFT_INK if gift else Color(0.05, 0.02, 0.15, 0.6)
	var title := _centered(PageSkin.text(title_text, 25))
	title.add_theme_color_override("font_shadow_color", shade)
	title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_bottom = -58.0 - 10.0 - (26.0 if detail_text != "" else 0.0)
	title.offset_top = title.offset_bottom - 34.0
	title.clip_text = true
	inside.add_child(title)
	if detail_text != "":
		var detail := _centered(PageSkin.text(detail_text, Ui.TEXT_MIN,
				Color("fff3c9") if gift else Color("cbbcff"), false))
		detail.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		detail.offset_top = title.offset_bottom - 2.0
		detail.offset_bottom = detail.offset_top + 28.0
		detail.clip_text = true
		inside.add_child(detail)
	action.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	action.offset_top = -58.0
	action.offset_bottom = 0.0
	inside.add_child(action)
	if faded:
		for node: Node in [title]:
			(node as Control).modulate = Color(1, 1, 1, 0.55)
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
	var note := PageSkin.text("Kostümler Mavi Elmas ile alınır; yalnızca görünüştür, güç vermez.",
			Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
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

func _buy(id: String, title_text: String, source: Control = null) -> void:
	await _request("shop_buy", {"offer": id, "hero": _hero_id()}, PageSkin.upper(title_text), id, source)


func _take_gift(source: Control = null) -> void:
	await _request("shop_gift", {"hero": _hero_id()}, PageSkin.upper("Günün Sandığı"), "gift", source)


## Sandıktan çıkan ekipman seçili kahramana göre seçilir.
static func _hero_id() -> String:
	return HeroCatalog.id_of(LocalProfile.hero)


func _buy_costume(id: String) -> void:
	await _request("shop_costume", {"costume": id}, PageSkin.upper(CostumeRules.display_name(id)))


func _request(action: String, payload: Dictionary, title_text: String, id: String = "",
		source: Control = null) -> void:
	if _busy:
		return
	_busy = true
	# Uçuşun iki ucu istek gitmeden alınır (yanıt gelince kartlar yeniden kurulur).
	var target := Vector2.ZERO
	var card: Control = null
	if source != null and is_instance_valid(source):
		target = source.get_global_rect().get_center()
		card = _card_of(source)
	var gold_pill := _wallet_pill("Gold")
	var from := gold_pill.get_global_rect().get_center() if gold_pill != null else Vector2.ZERO
	# Yanıtla gelen kayıt kartları yeniden kurar; az önce alınanın damgası vurulsun.
	_just_bought = id
	var result: Dictionary = await Backend.season(action, payload)
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_just_bought = ""
		_set_status(error)
		return
	Sfx.play(&"ui_confirm")
	_set_status("")
	var chest := str(result.get("chest", ""))
	if is_open() and not LocalProfile.reduce_effects and target != Vector2.ZERO:
		await _celebrate(action == "shop_gift", from, target, card)
	purchased.emit(title_text, chest, result.get("cards", []))


## Satın alma (orta kademe): paralar cüzdandan düğmeye uçar, cüzdan zıplar;
## para birimi alındıysa resmi karttan kendi cüzdan hapına uçar. Ücretsiz
## sandıkta para uçmaz: damga vurulur, açılış ekranı gelir.
func _celebrate(gift: bool, wallet: Vector2, target: Vector2, card: Control) -> void:
	var coin := ItemIcons.named("coin")
	if gift:
		await get_tree().create_timer(0.35).timeout
		return
	else:
		ShopFx.fly(_fx_layer, coin, wallet, target, 7, func() -> void:
			Sfx.play(&"ui_tap"))
		ShopFx.bump(_wallet_pill("Gold"))
	if card != null and card.has_meta(&"wallet"):
		# Kart yanıtla yeniden kurulur: gereken her şey şimdi alınır.
		var wallet_name := str(card.get_meta(&"wallet"))
		var pill := _wallet_pill(wallet_name)
		if pill != null:
			var to := pill.get_global_rect().get_center()
			var art := card.get_meta(&"art") as Texture2D
			var lift := target + Vector2(0, -150)
			get_tree().create_timer(0.45).timeout.connect(func() -> void:
				ShopFx.fly(_fx_layer, art, lift, to, 5, func() -> void:
					ShopFx.bump(_wallet_pill(wallet_name)), 40.0))
	await get_tree().create_timer(0.9).timeout


func _wallet_pill(pill_name: String) -> Control:
	if pill_name == "":
		return null
	return find_child(pill_name, true, false) as Control


static func _card_of(node: Node) -> Control:
	while node != null:
		if node is UiPlate:
			return node as Control
		node = node.get_parent()
	return null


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


## Altın kurdele ("GÜNÜN YILDIZI").
static func _ribbon(content: String) -> Control:
	var tag := Ui.panel(Ui.padded(Ui.box(RIBBON, RIBBON, 8.0, 0.0), 26, 2, 26, 3))
	tag.name = "Ribbon"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := Ui.text(content, 20, RIBBON_INK, true)
	tag.add_child(label)
	return tag


## Günün Yıldızı'nın ayrıntısı çipler hâlinde: nadirlik renkli, sonra
## sahibi ve yan etkileri (yalnız renge dayanmaz: hepsi yazılıdır).
static func _detail_chips(detail: String, rarity_id: String) -> Control:
	var row := Ui.hbox(8)
	row.name = "Detail"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var parts := detail.split(" · ")
	for index in parts.size():
		var colors: Array = PageSkin.rarity(rarity_id)
		var fill: Color = colors[1] if index == 0 else PageSkin.CHIP
		var chip := Ui.panel(Ui.padded(Ui.box(fill, fill, 16.0, 0.0), 14, 2, 14, 3))
		chip.add_child(PageSkin.text(PageSkin.upper(parts[index]) if index == 0 else parts[index], Ui.TEXT_MIN))
		row.add_child(chip)
	return row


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
