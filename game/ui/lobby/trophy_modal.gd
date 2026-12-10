class_name TrophyModal
extends UiModal
## Kupa Yolu: ligler, her ligin ödülü ve kupa ilerlemesi. Kupa düellolardan
## gelir (bkz. TrophyRules). Lig ödülü bir kez alınır ve sandık açılışıyla
## gösterilir. 4. ve 5. kahraman henüz yok; kartlarında "yakında" yazar.

signal chest_opened(title: String, chest_id: String, cards: Array)

const WIDTH: float = 1180.0
const CARD: Vector2 = Vector2(196, 210)

var _progress: Dictionary = {}
var _busy: bool = false
var _count: Label
var _row: HBoxContainer
var _bar: UiBar
var _status: Label


func _init() -> void:
	super._init("Kupa Yolu", WIDTH, "trophy")
	name = "TrophyModal"
	var header := Ui.hbox(12)
	content.add_child(header)
	var chip := Ui.panel(Ui.padded(Ui.dark_box(20.0, 1.0), 10, 4, 16, 6))
	header.add_child(chip)
	var chip_row := Ui.hbox(8)
	chip.add_child(chip_row)
	chip_row.add_child(ItemIcons.small(ItemIcons.named("crown"), 30.0))
	_count = Ui.text("", 21, Color("fff8e8"), true)
	_count.name = "Count"
	chip_row.add_child(_count)
	_status = Ui.text("", Ui.TEXT_MIN, WindowSkin.color("warn"))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_status)

	_row = Ui.hbox(14)
	_row.name = "Leagues"
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_row)
	_bar = UiBar.new(18.0, Ui.GOLD)
	_bar.name = "Progress"
	content.add_child(_bar)

	var info := Ui.hbox(16)
	content.add_child(info)
	info.add_child(_info_card("Kupa nasıl kazanılır?",
		"Düello galibiyeti +30, yenilgi −15 kupa. Kuzgun Kapışı'nda sıraya göre: 1. +10 kupa. Şimdilik kupa bu cihazda tutulur, gerçek sıralı lig sunucu gelince açılır."))
	info.add_child(_info_card("Lig güç tavanı",
		"Sıralı arenada her ligin bir güç tavanı olacak: ekipman PvP'de belli bir gücü geçmez, beceri öne çıkar."))

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))


func open() -> void:
	show_progress(Backend.progress)
	super.open()


func show_progress(progress: Dictionary) -> void:
	_progress = progress
	var trophies := TrophyRules.trophies_of(progress)
	var all := TrophyRules.leagues()
	var index := TrophyRules.league_index(trophies)
	var text := "Kupan: %d  ·  %s Ligi" % [trophies, all[index]["name"]]
	if index + 1 < all.size():
		text += "  ·  %s'ya %d kaldı" % [all[index + 1]["name"], int(all[index + 1]["min"]) - trophies]
	_count.text = text
	var top := float(all.back().get("min", 1))
	_bar.ratio = clampf(float(trophies) / maxf(top, 1.0), 0.0, 1.0)
	for child in _row.get_children():
		child.queue_free()
	for entry in all:
		_row.add_child(_league_card(entry, trophies, index))


func _league_card(entry: Dictionary, trophies: int, current: int) -> Control:
	var id := str(entry.get("id", ""))
	var reached := trophies >= int(entry.get("min", 0))
	var claimable := TrophyRules.can_claim(_progress, id)
	var claimed := TrophyRules.claimed_of(_progress).has(id)
	var column := Ui.vbox(6)
	column.name = "League_" + id
	var head := Ui.text("%s · %d" % [entry.get("name", ""), int(entry.get("min", 0))], 26,
		Ui.GOLD if TrophyRules.leagues().find(entry) == current else Ui.MUTED, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var style := Ui.box(Color("fff8e8"), Ui.INK, 20.0, 5.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 6)
	if claimable:
		style.border_color = Color.WHITE
		style.shadow_color = Ui.GOLD
		style.shadow_size = 8
		style.shadow_offset = Vector2.ZERO
	# Kart ve köşe rozeti ayrı katmanda: PanelContainer çocuğunu tüm kutuya yayar.
	var holder := Control.new()
	holder.custom_minimum_size = CARD
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var card := Ui.panel(Ui.padded(style, 8, 10, 8, 10))
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.add_child(card)
	var inside := Ui.vbox(4)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	var reward: Dictionary = entry.get("reward", {})
	if reward.is_empty():
		var faces := Ui.hbox(0)
		faces.alignment = BoxContainer.ALIGNMENT_CENTER
		for hero in HeroCatalog.count():
			faces.add_child(ItemIcons.small(Ui.portrait(HeroCatalog.id_of(hero)), 58.0))
		inside.add_child(faces)
		inside.add_child(_caption("3 kahraman\nbaşlangıçta açık"))
	else:
		var picture := RewardArt.picture(reward, 90.0)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not reached:
			picture.modulate = Color(1, 1, 1, 0.55)
		inside.add_child(picture)
		var words := ChestRules.display_name(str(reward.get("chest", ""))) if reward.get("type") == "chest" \
			else "Kostüm parçası x%d" % int(reward.get("amount", 0))
		if entry.has("hero"):
			words = "%s (yakında)\n+ %s" % [entry["hero"], words]
		inside.add_child(_caption(words))
		if claimable:
			var take := Ui.button("Topla", ButtonSkin.Role.PRIMARY, 22)
			take.name = "Claim_" + id
			take.custom_minimum_size = Vector2(0, 46)
			take.pressed.connect(_claim.bind(id))
			inside.add_child(take)
		elif claimed:
			inside.add_child(_caption("✓ alındı"))
	if not reached:
		var badge := Ui.panel(Ui.box(Ui.INK, Ui.INK, 17.0, 3.0))
		badge.custom_minimum_size = Vector2(34, 34)
		badge.position = Vector2(CARD.x - 40, 6)
		var lock := Ui.icon_rect("lock", 18.0)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(lock)
		holder.add_child(badge)
	return column


func _caption(text: String) -> Label:
	var label := Ui.text(text, 17, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _info_card(title: String, body: String) -> Control:
	var card := Ui.panel(Ui.padded(WindowSkin.card_box(18.0), 16, 10, 16, 12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(4)
	card.add_child(column)
	column.add_child(Ui.text(title, 22, Ui.CREAM, true))
	var text := Ui.text(body, 17, Ui.MUTED, false, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	return card


func _claim(id: String) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("claim_league",
		{"league": id, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var chest := str(result.get("chest", ""))
	var title := ChestRules.display_name(chest).to_upper() if chest != "" else "LİG ÖDÜLÜ"
	chest_opened.emit(title, chest, result.get("cards", []))
