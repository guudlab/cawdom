class_name SeasonPage
extends UiPage
## Sezon Yolu (battle pass) sayfası, "Sahne Vitrini" (Kaan'ın seçimi
## 2026-12-13; eski kasaba yolu SeasonModal/SeasonRoad'un yerine). Sayfa
## sisteminin kurallarıyla (docs/sayfa-sistemi.md):
##   - solda sayfanın yıldızı: sezonun Kraliyet kostümünü giymiş 3B kahraman,
##     arkasında sayfanın altın ışığı; altında kostümün adı ve basamağı,
##   - sağda ulaşılan basamak, YP çubuğu ve ödül yolu (SeasonTrack: Kraliyet
##     sırası, ışık rayı, ücretsiz sıra; alınabilir ödülün altında yeşil "Al"),
##   - sağ altta tek turuncu düğme: Kraliyet Yolu.
## Görevler sekmesi QuestPanel'dir. Ödülü kayıt yazar (Backend.season); sayfa
## yalnızca gösterir ve ister. Alınan ödül sandık açılışıyla (ChestOpening)
## gösterilir, altın ve para birimleri önce cüzdana uçar.
## PLACEHOLDER (TEST MODU): Kraliyet Yolu gerçek satın alma olmadan test
## düğmesiyle açılır; sunucu ve mağaza doğrulaması hosting ile gelecek.

signal chest_opened(title: String, chest_id: String, cards: Array)
## Görevler sekmesinde "Git": ilgili moda gidilsin ("hunt" ya da "duel").
signal go_requested(target: String)

## Sayfanın rengi: altın ışık, turuncu, koyu erik kenar.
const COLORS: Array = [Color("ffd36a"), Color("e5762a"), Color("4a1636")]
const STAR_MIN: float = 300.0
const STAR_RATIO: float = 0.3
const HEADER_H: float = 56.0
const FOOTER_H: float = 72.0
const HERO_MODEL: String = "res://assets/characters/heroes/%s/%s.glb"

var _state: Dictionary = {}
var _today: String = ""
var _busy: bool = false
var _costume: String = ""
var _costume_tier: int = 0

var _rewards: Control
var _star: Control
var _model: ModelView
var _costume_name: Label
var _costume_tag: PanelContainer
var _tier_label: Label
var _points_bar: UiBar
var _points_label: Label
var _track: SeasonTrack
var _royal_button: Button
var _royal_note: Label
var _status: Label
var _quests: QuestPanel
var _odds: ChestOddsModal


func _init() -> void:
	super._init("Sezon Yolu", COLORS)
	name = "SeasonPage"
	set_tabs(["Ödüller", "Görevler"])
	tab_changed.connect(func(_index: int) -> void: _show_tab())

	_rewards = Control.new()
	_rewards.name = "Rewards"
	_rewards.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_rewards)

	# Sayfanın yıldızı: sezon kostümlü kahraman.
	_star = Control.new()
	_star.name = "Star"
	_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewards.add_child(_star)
	var tag := PageSkin.text("SEZON KOSTÜMÜ", Ui.TEXT_MIN, PageSkin.TEXT_SOFT)
	tag.name = "StarTag"
	_star.add_child(tag)
	_costume_name = PageSkin.text("", 44)
	_costume_name.name = "CostumeName"
	_star.add_child(_costume_name)
	_costume_tag = PageSkin.pill(load(WalletRules.texture_path("gems")) as Texture2D, "", 18, 38.0)
	_costume_tag.name = "CostumeTier"
	_star.add_child(_costume_tag)

	var header := Ui.hbox(14)
	header.name = "Header"
	_rewards.add_child(header)
	_tier_label = PageSkin.text("", 40)
	_tier_label.name = "Tier"
	header.add_child(_tier_label)
	var bar_box := Control.new()
	bar_box.custom_minimum_size = Vector2(200, 26)
	bar_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(bar_box)
	_points_bar = UiBar.new(26.0, Color("ffe05a"))
	_points_bar.name = "Points"
	_points_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_box.add_child(_points_bar)
	_points_label = PageSkin.text("", Ui.TEXT_MIN)
	_points_label.name = "PointsText"
	_points_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_points_label)

	_track = SeasonTrack.new()
	_track.tier_pressed.connect(_on_tier)
	_rewards.add_child(_track)

	_royal_button = Ui.button("KRALİYET YOLU", ButtonSkin.Role.PRIMARY, 24)
	_royal_button.name = "UnlockRoyal"
	_royal_button.custom_minimum_size = Vector2(260, 68)
	_royal_button.pressed.connect(_unlock_royal)
	_rewards.add_child(_royal_button)
	_royal_note = PageSkin.text("", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	_royal_note.name = "RoyalNote"
	_royal_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_royal_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rewards.add_child(_royal_note)
	_status = PageSkin.text("", Ui.TEXT_MIN)
	_status.name = "Status"
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rewards.add_child(_status)

	_quests = QuestPanel.new()
	_quests.visible = false
	_quests.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(_quests)
	_quests.claimed.connect(func(title: String, chest_id: String, cards: Array) -> void:
		chest_opened.emit(title, chest_id, cards))
	_quests.go_requested.connect(func(target: String) -> void:
		close()
		go_requested.emit(target))

	body.resized.connect(_layout)
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))


## `start_tab`: 0 Ödüller, 1 Görevler.
func open_tab(start_tab: int = 0) -> void:
	select_tab(start_tab, false)
	show_progress(Backend.progress)
	open()
	_show_tab()
	_layout()
	if start_tab == 0:
		_track.play_open()
	_scroll_to_current.call_deferred()
	LocalProfile.season_hint_seen = true
	LocalProfile.save()


## Kaydı gösterir. `today` testler için ("" bugün, UTC).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = SeasonRules.state_of(progress, _today)
	var points := int(_state["points"])
	var reached := SeasonRules.tier_for_points(points)
	var step := SeasonRules.tier_progress(points)
	var count := SeasonRules.tier_count()
	set_note("clock", "%d gün" % SeasonRules.days_left(_today), SeasonRules.season_name(int(_state["index"])))
	_tier_label.text = "Basamak %d" % reached if reached > 0 else "Başlangıç"
	_points_bar.ratio = float(step[0]) / float(maxi(step[1], 1))
	_points_label.text = "%d / %d YP" % [step[0], step[1]] if reached < count else "Yol tamam"
	set_wallet([
		{"icon": RewardArt.gold_texture(), "text": Ui.number(maxi(Backend.gold, 0)), "name": "Gold", "tip": "Altın"},
		{"icon": load(WalletRules.texture_path("feathers")), "text": Ui.number(WalletRules.amount(progress, "feathers")),
			"name": "Wallet_feathers", "tip": "Mavi Tüy"},
		{"icon": load(WalletRules.texture_path("gems")), "text": Ui.number(WalletRules.amount(progress, "gems")),
			"name": "Wallet_gems", "tip": "Mavi Elmas"}])
	var royal := bool(_state["royal"])
	_royal_button.text = "KRALİYET AÇIK" if royal else "KRALİYET YOLU"
	_royal_button.disabled = royal or not Backend.test_mode()
	Ui.set_button_role(_royal_button, ButtonSkin.Role.POSITIVE if royal else ButtonSkin.Role.PRIMARY)
	var bonus := roundi((SeasonRules.royal_bonus() - 1.0) * 100.0)
	_royal_note.text = "Kraliyet ödülleri açık · %%%d fazla YP" % bonus if royal \
		else "Kraliyet ödülleri ve %%%d fazla YP" % bonus
	_show_costume()
	_quests.show_progress(progress, today)
	_track.show_state(_state, reached)


func _show_tab() -> void:
	_rewards.visible = tab == 0
	_quests.visible = tab == 1
	if _model != null:
		_model.visible = tab == 0
	if tab == 0:
		_track.play_open()


## Sezonun yıldızı: Kraliyet sırasındaki ilk kostüm (yoksa seçili kahraman).
func _show_costume() -> void:
	var costume := ""
	var at := 0
	for tier in range(1, SeasonRules.tier_count() + 1):
		var reward := SeasonRules.reward(tier, "royal")
		if str(reward.get("type", "")) == "costume" and CostumeRules.is_valid(str(reward.get("id", ""))):
			costume = str(reward["id"])
			at = tier
			break
	if costume == _costume and _model != null:
		return
	_costume = costume
	_costume_tier = at
	var hero_id := CostumeRules.hero_of(costume) if costume != "" else HeroCatalog.id_of(LocalProfile.hero)
	if _model != null:
		_model.queue_free()
	_model = ModelView.new(HERO_MODEL % [hero_id, hero_id], Vector2(320, 380),
		{"rim": Color("ffe7a0"), "fill": 0.56, "tall": true, "yaw": 18.0, "lift": 0.04})
	_model.name = "Hero"
	_star.add_child(_model)
	_star.move_child(_model, 0)
	if _model.model != null and costume != "":
		CostumeLook.apply(_model.model, costume)
	(_star.get_node("StarTag") as CanvasItem).visible = costume != ""
	_costume_name.text = CostumeRules.display_name(costume) if costume != "" else HeroCatalog.name_of(LocalProfile.hero)
	_costume_tag.visible = costume != ""
	(_costume_tag.find_child("Value", true, false) as Label).text = "Kraliyet · Basamak %d" % at
	_layout()


func _layout() -> void:
	var area := body.size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	var star_w := maxf(STAR_MIN, area.x * STAR_RATIO)
	var text_h := 120.0
	var model_h := maxf(area.y - text_h, 200.0)
	_star.position = Vector2.ZERO
	_star.size = Vector2(star_w, area.y)
	if _model != null:
		# Model kutusu kafa için üstte boşluk bırakır (kafa kesik görünmesin).
		_model.position = Vector2(0.0, 0.0)
		_model.size = Vector2(star_w, model_h)
		_model.custom_minimum_size = _model.size
		_model.fit()
	var tag := _star.get_node("StarTag") as Control
	tag.position = Vector2(16.0, model_h - 6.0)
	_costume_name.position = Vector2(12.0, model_h + 16.0)
	_costume_tag.reset_size()
	_costume_tag.position = Vector2(16.0, model_h + 74.0)
	set_light(body.position + Vector2(star_w * 0.5, model_h * 0.5))

	var left := star_w + 12.0
	var header := _rewards.get_node("Header") as Control
	header.position = Vector2(left + 8.0, 0.0)
	header.size = Vector2(area.x - left, HEADER_H)
	_track.position = Vector2(left, HEADER_H + 6.0)
	_track.size = Vector2(area.x - left, area.y - HEADER_H - 6.0 - FOOTER_H)
	_royal_button.size = _royal_button.custom_minimum_size
	_royal_button.position = Vector2(area.x - _royal_button.size.x, area.y - _royal_button.size.y)
	_royal_note.position = Vector2(left, area.y - _royal_button.size.y)
	_royal_note.size = Vector2(_royal_button.position.x - left - 18.0, _royal_button.size.y)
	_status.position = Vector2(left + 8.0, area.y - _royal_button.size.y)
	_status.size = Vector2(_royal_button.position.x - left - 18.0, _royal_button.size.y)


## İlk alınabilir basamağa (yoksa ulaşılan basamağa) kayar.
func scroll_to_current() -> void:
	_scroll_to_current()


func _scroll_to_current() -> void:
	var reached := SeasonRules.tier_for_points(int(_state.get("points", 0)))
	var target := maxi(reached, 1)
	for tier in range(1, reached + 1):
		if SeasonRules.can_claim(_state, tier, "free") or SeasonRules.can_claim(_state, tier, "royal"):
			target = tier
			break
	_track.scroll_to_tier(target)


func _on_tier(track: String, tier: int) -> void:
	if SeasonRules.can_claim(_state, tier, track):
		_claim(track, tier)
		return
	_explain(track, tier, SeasonRules.tier_for_points(int(_state.get("points", 0))))
	# Alınamayan sandık ödülüne dokununca içinden ne çıkabileceği görünür.
	var reward := SeasonRules.reward(tier, track)
	if str(reward.get("type", "")) == "chest":
		if _odds == null:
			_odds = ChestOddsModal.new()
			add_child(_odds)
		_odds.open_for(str(reward.get("chest", "")))


func _explain(track: String, tier: int, reached: int) -> void:
	_status.modulate.a = 1.0
	if (_state.get("claimed_" + track, []) as Array).has(tier):
		_status.text = "Bu ödülü aldın."
	elif track == "royal" and not bool(_state.get("royal", false)):
		_status.text = "Önce Kraliyet Yolu'nu aç."
	elif tier > reached:
		_status.text = "Basamak %d'e ulaşınca alınır." % tier
	_royal_note.visible = _status.text == ""


func _claim(track: String, tier: int) -> void:
	if _busy:
		return
	_busy = true
	_status.text = ""
	_royal_note.visible = true
	var reward := SeasonRules.reward(tier, track)
	var from := _track.celebrate(track, tier)
	var result: Dictionary = await Backend.season("claim_tier",
		{"track": track, "tier": tier, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		_royal_note.visible = false
		return
	var pill := _wallet_pill(reward)
	if pill != null and not LocalProfile.reduce_effects:
		# Altın ve para birimi önce cüzdana uçar, sonra kart açılır.
		ShopFx.fly(self, RewardArt.texture(reward), from, pill.get_global_rect().get_center() + Vector2(-pill.size.x * 0.3, 0.0),
			7, func() -> void: ShopFx.bump(pill), 42.0)
		await get_tree().create_timer(0.75).timeout
	var chest := str(result.get("chest", ""))
	var title := PageSkin.upper(ChestRules.display_name(chest)) if chest != "" \
		else "BASAMAK %d ÖDÜLÜ" % tier
	chest_opened.emit(title, chest, result.get("cards", []))


## Ödülün uçacağı cüzdan hapı (altın, Mavi Tüy, Mavi Elmas); yoksa null.
func _wallet_pill(reward: Dictionary) -> Control:
	var kind := str(reward.get("type", ""))
	var wanted := ""
	if kind == "gold":
		wanted = "Gold"
	elif kind == "currency" and str(reward.get("id", "")) in ["feathers", "gems"]:
		wanted = "Wallet_" + str(reward["id"])
	if wanted == "":
		return null
	return find_child(wanted, true, false) as Control


func _unlock_royal() -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("unlock_royal")
	_busy = false
	var error := str(result.get("error", ""))
	_status.text = error
	_royal_note.visible = error == ""
	if error == "":
		_track.shimmer()
