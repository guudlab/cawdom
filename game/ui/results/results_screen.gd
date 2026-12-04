class_name ResultsScreen
extends Control
## Av sonucu ekranı: başlık ve yıldızlar, takımın kahramanları, oyuncu başına
## istatistik tablosu, ödüller ve iki düğme.
##
## Tüm sayılar sunucudan gelir (bkz. HuntSummary ve RewardService); bu ekran
## yalnızca gösterir.
##
## Ödül kutuları: altın, deneyim (seviye), malzeme ve günlük boss sandığı.
## PLACEHOLDER: Malzeme kutusu şimdilik kale simgesini kullanıyor.

signal lobby_pressed()
signal again_pressed()
## Bossu yenilen bölümden sonrakine geç (bkz. HuntDirector.request_next_chapter).
signal next_pressed()

## Sayı sütunlarının genişliği (hasar, kaldırma, alınan): geniş ve dar ekranda.
const COLUMNS_WIDE: Array[float] = [104.0, 150.0, 150.0]
const COLUMNS_NARROW: Array[float] = [92.0, 136.0, 100.0]
## Sol (kahramanlar) ve sağ (tablo) sütun arasındaki boşluk; yer yetmezse
## en küçük değerine kadar daralır.
const COLUMN_GAP: float = 40.0
const COLUMN_GAP_MIN: float = 16.0
## Yer hiç yetmezse uzun oyuncu adları en çok bu genişliğe kadar kısaltılır.
const NAME_MIN_WIDTH: float = 72.0
## Bu kadar oyuncuda tablo ekrana dikeyde sığsın diye satırlar ve ödül kutuları
## sıkışır.
const COMPACT_ROWS: int = 4
const LEFT_MIN_WIDTH: float = 400.0
## Takım dizilimindeki resimlerin boyu: öndeki (bu cihazın oyuncusu) ve diğerleri.
const LINEUP_FRONT: float = 250.0
const LINEUP_SIDE: float = 222.0
## Resimler bu kadar üst üste biner.
const LINEUP_OVERLAP: float = 64.0
## Yer daraldığında dizilim en çok bu orana kadar küçülür.
const LINEUP_MIN_SHRINK: float = 0.55
const TOP_MARGIN: float = 24.0
const BOTTOM_MARGIN: float = 30.0

## Sonuç ekranındaki gösteri zamanlaması (saniye).
const STAR_DELAY: float = 0.35
const STAR_STEP: float = 0.22
const TILE_DELAY: float = 0.15
const TILE_STEP: float = 0.12
const POP_SECONDS: float = 0.32

var _margin: MarginContainer
var _columns: HBoxContainer
var _title: Label
var _stars: Array[TextureRect] = []
## Ödül kutuları (sırayla "pıt" diye açılırlar).
var _tile_panels: Array[Control] = []
var _lineup: HBoxContainer
var _info: Label
var _info_pill: PanelContainer
var _right: VBoxContainer
var _rows: VBoxContainer
var _gold_value: Label
var _gold_label: Label
## Deneyim, malzeme ve boss sandığı kutuları (bkz. `_tile`).
var _xp_tile: Dictionary
var _material_tile: Dictionary
var _chest_tile: Dictionary
var _again: ShinyButton
var _next: ShinyButton
## "Sonraki bölüm" görünürken "Tekrar oyna"nın küçük hali.
var _replay: Button
## Sonraki bölümün adı ("": düğme gizli) ve yerel oyuncunun ona bastığı.
var _next_name: String = ""
var _next_chosen: bool = false
## Bu avda sonraki bölümün kilidi yeni açıldı (ödülden; düğmede yazar).
var _next_unlocked: bool = false
var _role_labels: Array[Label] = []
var _name_labels: Array[Label] = []
var _tile_icons: Array[TextureRect] = []
## Başlıktaki ve satırlardaki sayı hücreleri; her biri [etiket, sütun sırası].
var _number_cells: Array[Array] = []
var _header_cells: Array[Label] = []
var _lineup_rows: Array[Dictionary] = []
var _lineup_local: int = -1


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_background()

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_columns = Ui.hbox(roundi(COLUMN_GAP))
	_margin.add_child(_columns)
	_build_left(_columns)
	_build_right(_columns)
	apply_safe_area()
	resized.connect(_fit_width)


## Kenar boşluklarını cihazın güvenli alanına göre ayarlar (bkz. SafeArea).
func apply_safe_area() -> void:
	_margin.add_theme_constant_override("margin_left", roundi(SafeArea.left))
	_margin.add_theme_constant_override("margin_right", roundi(SafeArea.right))
	_margin.add_theme_constant_override("margin_top", roundi(SafeArea.top_margin(TOP_MARGIN)))
	_margin.add_theme_constant_override("margin_bottom", roundi(SafeArea.bottom_margin(BOTTOM_MARGIN)))
	_fit_width()


# --- Kurulum ---

func _build_background() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("2e3b6e"))
	gradient.set_color(1, Ui.NIGHT)
	gradient.add_point(0.55, Color("202a50"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(1.05, 1.0)
	texture.width = 128
	texture.height = 128
	var back := TextureRect.new()
	back.texture = texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Arkadaki oyuna dokunuş geçmesin.
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)


func _build_left(columns: HBoxContainer) -> void:
	var column := Ui.vbox(8)
	column.custom_minimum_size = Vector2(LEFT_MIN_WIDTH, 0)
	columns.add_child(column)

	_title = Ui.text("", 60, Ui.GOLD, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.drop_shadow(_title, 6)
	column.add_child(_title)

	var stars := Ui.hbox(16)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.custom_minimum_size = Vector2(0, 84)
	column.add_child(stars)
	for i in HuntScore.MAX_STARS:
		# Ortadaki yıldız daha büyük ve biraz yukarıda durur.
		var middle := i == 1
		var star := Ui.icon_rect("star_empty", 70.0 if middle else 54.0)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if middle else Control.SIZE_SHRINK_END
		stars.add_child(star)
		_stars.append(star)

	_lineup = Ui.hbox(-roundi(LINEUP_OVERLAP))
	_lineup.alignment = BoxContainer.ALIGNMENT_CENTER
	_lineup.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	column.add_child(_lineup)

	_info_pill = Ui.panel(Ui.padded(Ui.dark_box(26.0, 0.7), 26, 8, 26, 8))
	_info_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_info_pill)
	_info = Ui.text("", 20)
	_info_pill.add_child(_info)


func _build_right(columns: HBoxContainer) -> void:
	var column := Ui.vbox(12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(column)
	_right = column

	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	var header := Ui.hbox(0)
	column.add_child(header)
	var indent := Control.new()
	indent.custom_minimum_size = Vector2(102, 0)
	header.add_child(indent)
	for title: String in ["OYUNCU", "HASAR", "KALDIRMA", "ALINAN"]:
		var label := Ui.text(title, Ui.TEXT_MIN, Ui.MUTED)
		label.add_theme_font_override("font", spaced)
		if title == "OYUNCU":
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_header_cells.append(label)
		header.add_child(label)
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(24, 0)
	header.add_child(tail)

	_rows = Ui.vbox(10)
	column.add_child(_rows)

	var tiles := Ui.hbox(14)
	column.add_child(tiles)
	var gold := _tile(tiles, "coin", Color.WHITE, Color(Ui.CREAM, 0.22))
	_gold_value = gold["value"]
	_gold_label = gold["label"]
	_xp_tile = _tile(tiles, "arrow_up", Ui.CYAN, Color(Ui.CREAM, 0.12))
	_material_tile = _tile(tiles, "castle", Ui.MINT, Color(Ui.CREAM, 0.12))
	_chest_tile = _tile(tiles, "lock", Ui.GOLD, Color(Ui.CREAM, 0.12))
	_clear_reward()

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)

	var buttons := Ui.hbox(20)
	column.add_child(buttons)
	var lobby := Ui.button("Lobiye dön", ButtonSkin.Role.NEUTRAL, 32)
	lobby.name = "LobbyButton"
	lobby.custom_minimum_size = Vector2(250, 92)
	lobby.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lobby.pressed.connect(func() -> void: lobby_pressed.emit())
	buttons.add_child(lobby)
	_again = ShinyButton.new("Tekrar oyna", "", 36)
	_again.name = "AgainButton"
	_again.custom_minimum_size = Vector2(0, 101)
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(_again)
	_next = ShinyButton.new("Sonraki bölüm", "", 36)
	_next.name = "NextChapterButton"
	_next.custom_minimum_size = Vector2(0, 101)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.visible = false
	_next.pressed.connect(func() -> void:
		_next_chosen = true
		next_pressed.emit())
	_replay = Ui.button(_again_text(), ButtonSkin.Role.NEUTRAL, 28)
	_replay.name = "ReplayButton"
	_replay.custom_minimum_size = Vector2(220, 92)
	_replay.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_replay.visible = false
	_replay.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(_replay)
	buttons.add_child(_next)


## Ödül kutusu: simge, değer ve ad.
func _tile(parent: Control, icon_name: String, icon_color: Color, border: Color) -> Dictionary:
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NAVY, 0.6), border, 24.0), 8, 14, 8, 12))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 150)
	parent.add_child(panel)
	_tile_panels.append(panel)
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	var picture := Ui.icon_rect(icon_name, 52.0, icon_color)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	_tile_icons.append(picture)
	var value := Ui.text("", 32, Ui.CREAM, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value)
	var label := Ui.text("", Ui.TEXT_MIN, Ui.MUTED, false, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(label)
	return {"panel": panel, "value": value, "label": label}


# --- Gösterim ---

## Sunucudan gelen özeti gösterir (bkz. HuntSummary.summary_received).
func show_summary(summary: Dictionary, local_slot: int) -> void:
	var victory: bool = summary["victory"]
	var rows: Array[Dictionary] = summary["rows"]
	_title.text = "AV TAMAMLANDI" if victory else "AV BAŞARISIZ"
	_title.add_theme_color_override("font_color", Ui.GOLD if victory else Color("ff8d7d"))
	for i in _stars.size():
		_stars[i].texture = Ui.icon("star" if i < (summary["stars"] as int) else "star_empty")
	var chapter := HuntDirector.current.chapter if HuntDirector.current != null else 0
	_info.text = "%s  ·  Bölüm %d    •    Süre %s" % [
		HuntChapters.display_name(chapter), chapter + 1, Ui.clock(summary["ticks"])]

	_clear_reward()

	var damages: Array[int] = []
	for row in rows:
		damages.append(int(row.get("damage", 0)))
	var mvp := HuntScore.mvp_index(damages)

	for child in _rows.get_children():
		# Hemen çıkarılır: eski satırlar yeni yerleşimin ölçümüne karışmasın.
		_rows.remove_child(child)
		child.queue_free()
	_role_labels.clear()
	_name_labels.clear()
	_number_cells.clear()
	var compact := rows.size() >= COMPACT_ROWS
	_right.add_theme_constant_override("separation", 8 if compact else 12)
	_rows.add_theme_constant_override("separation", 6 if compact else 10)
	for picture in _tile_icons:
		picture.custom_minimum_size = Vector2.ONE * (38.0 if compact else 52.0)
	for i in rows.size():
		_rows.add_child(_row(rows[i], i == mvp, compact))
	_lineup_rows = rows
	_lineup_local = local_slot
	visible = true
	_fit_width()

	_again.title = _again_text()
	_again.disabled = false
	_next_chosen = false
	_next_unlocked = false
	set_next_chapter("")
	_next.title = "Sonraki bölüm"
	_next.disabled = false
	_replay.text = _again_text()
	_replay.disabled = false
	set_ready_state(0, rows.size(), Balance.HUNT_RESTART_DELAY_TICKS / Balance.TICKRATE, false)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	# Kazanılan yıldızlar birer birer çakılır.
	for i in mini(int(summary["stars"]), _stars.size()):
		_pop(_stars[i], STAR_DELAY + i * STAR_STEP, 1.8, &"ui_confirm")


## Bir öğeyi büyükten (ya da küçükten) yerine oturtarak gösterir. "Efektleri
## azalt" açıksa hareket yok.
func _pop(item: Control, delay: float, from_scale: float, sound: StringName = &"") -> void:
	if LocalProfile.reduce_effects or not is_inside_tree():
		return
	item.pivot_offset = item.size * 0.5
	item.scale = Vector2.ONE * from_scale
	item.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(delay)
	if sound != &"":
		tween.tween_callback(Sfx.play.bind(sound))
	tween.set_parallel(true)
	tween.tween_property(item, "modulate:a", 1.0, POP_SECONDS * 0.5)
	tween.tween_property(item, "scale", Vector2.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Ödül gelene kadar kutular bekleme durumunda.
func _clear_reward() -> void:
	_gold_value.text = "..."
	_gold_label.text = "Altın"
	(_xp_tile["value"] as Label).text = "..."
	(_xp_tile["label"] as Label).text = "Deneyim"
	(_material_tile["value"] as Label).text = "..."
	(_material_tile["label"] as Label).text = "Malzeme"
	(_chest_tile["value"] as Label).text = "—"
	(_chest_tile["label"] as Label).text = "Boss sandığı"


## Sunucunun bildirdiği ödül (bkz. RewardService._reward_for). `persisted`
## false ise ödül hesaba yazılmamıştır (tek başına deneme ya da yerel ağ odası).
func set_reward(reward: Dictionary) -> void:
	for i in _tile_panels.size():
		_pop(_tile_panels[i], TILE_DELAY + i * TILE_STEP, 0.55)
	var persisted: bool = reward.get("persisted", false)
	_gold_value.text = "+%s" % Ui.number(int(reward.get("gold", 0)))
	_gold_label.text = "Altın" if persisted else "Altın (hesaba yazılmadı)"
	if reward.get("test_save", false):
		# PLACEHOLDER (TEST MODU): ödül yalnızca bu cihazdaki test kaydına yazıldı.
		_gold_label.text = "Altın (test kaydı)"

	if reward.has("chapter_unlocked"):
		_next_unlocked = true
	(_xp_tile["value"] as Label).text = "+%s" % Ui.number(int(reward.get("xp", 0)))
	var xp_label := "Deneyim"
	if reward.get("level_known", false):
		var level := int(reward.get("level", 1))
		if level > int(reward.get("level_before", level)):
			xp_label = "Seviye %d oldu!" % level
		else:
			xp_label = "Seviye %d" % level
	(_xp_tile["label"] as Label).text = xp_label

	# Ayrıntılı döküm envanter ekranında; burada toplam ve boss parçası yeter.
	var materials: Dictionary = reward.get("materials", {})
	var total := 0
	for id: String in materials:
		total += int(materials[id])
	(_material_tile["value"] as Label).text = "+%d" % total
	(_material_tile["label"] as Label).text = "Taç parçası dahil" \
			if materials.has("bogurtlen_taci_parcasi") else "Malzeme"

	if reward.get("boss_chest", false) and not reward.get("level_known", false):
		# Günlük sayaç okunamadı (hesapsız deneme): yalnızca açıldığını göster.
		(_chest_tile["value"] as Label).text = "Açıldı"
		(_chest_tile["label"] as Label).text = "Boss sandığı"
	elif reward.get("boss_chest", false):
		(_chest_tile["value"] as Label).text = "%d/%d" % [
			mini(int(reward.get("boss_chests_today", 0)), int(reward.get("boss_chests_limit", 3))),
			int(reward.get("boss_chests_limit", 3))]
		(_chest_tile["label"] as Label).text = "Azaltılmış sandık" if reward.get("reduced", false) \
				else "Bugünkü boss sandığı"
	else:
		(_chest_tile["value"] as Label).text = "—"
		(_chest_tile["label"] as Label).text = "Boss sandığı yok"
	# Düşen eşya sandık kutusunda adıyla gösterilir.
	var item: Dictionary = reward.get("item", {})
	if not item.is_empty():
		var perks := GearModal.perk_names(item)
		(_chest_tile["label"] as Label).text = GearRules.display_name(item) \
				+ ("\n✦ " + perks if perks != "" else "")
		(_chest_tile["value"] as Label).add_theme_color_override("font_color",
				rarity_color(str(item.get("rarity", ""))))
	else:
		(_chest_tile["value"] as Label).remove_theme_color_override("font_color")


## Nadirliğin rengi (eşya adı ve kutusu için).
static func rarity_color(rarity_id: String) -> Color:
	match rarity_id:
		"rare":
			return Ui.CYAN
		"epic":
			return Color("c58cff")
		"legendary":
			return Ui.GOLD
	return Ui.CREAM


## "Tekrar oyna" düğmesinin durumu. Yeni av herkes hazır olunca ya da
## `seconds_left` dolunca başlar (karar sunucunundur, bkz. HuntRules.restart_due).
func set_ready_state(ready: int, players: int, seconds_left: int, local_ready: bool) -> void:
	if local_ready:
		_again.title = "Hazırsın" if not _next_chosen else _again_text()
		_again.disabled = true
		_next.disabled = true
		_replay.disabled = true
		if _next_chosen:
			_next.title = "Hazırsın"
	var waiting := "Hazır %d/%d" % [ready, players] if players > 1 else ""
	var timer := "%d sn" % seconds_left if seconds_left > 0 else "Başlıyor"
	if local_ready and players > 1 and ready < players:
		_again.subtitle = "%s  ·  takım bekleniyor  ·  %s" % [waiting, timer]
	elif waiting != "":
		_again.subtitle = "%s  ·  %s" % [waiting, timer]
	else:
		if RoomGate.is_room():
			_again.subtitle = "%s sonra odaya dönülür" % timer if seconds_left > 0 else "Odaya dönülüyor"
		else:
			_again.subtitle = "Yeni av %s sonra başlar" % timer if seconds_left > 0 else "Yeni av başlıyor"


	# Sonraki bölüm düğmesi görünüyorsa zamanlayıcı onun altında yazar.
	if _next.visible:
		_next.subtitle = ("Yeni: %s" if _next_unlocked else "%s") % _next_name + "  ·  " + timer
		_replay.text = _again_text()


## Bossu yenilen bölümden sonra açılan bölümün adı; boşsa düğme gizlenir.
func set_next_chapter(chapter_name: String) -> void:
	var changed := _next_name != chapter_name
	_next_name = chapter_name
	_next.visible = chapter_name != ""
	# Sonraki bölüm ana düğme olur; tekrar oynamak küçük düğmeyle kalır.
	_again.visible = not _next.visible
	_replay.visible = _next.visible
	if changed:
		_fit_width()


## Bekleme odasında oyun bitince yeni av yerine odaya dönülür.
func _again_text() -> String:
	return "Odaya dön" if RoomGate.is_room() else "Tekrar oyna"


func _row(row: Dictionary, is_mvp: bool, compact: bool) -> Control:
	var slot := int(row.get("slot", 0))
	var hero := ProfileRules.clean_hero(int(row.get("hero", 0)))
	var color := Ui.player_color(slot)
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NIGHT, 0.82), Color(color, 0.9), 24.0), 18, 7, 24, 7))
	var line := Ui.hbox(14)
	panel.add_child(line)
	var portrait := UiPortrait.new(48.0 if compact else 58.0, Color.TRANSPARENT)
	portrait.set_texture(Ui.portrait(HeroCatalog.id_of(hero)))
	line.add_child(portrait)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(4, 0)
	line.add_child(spacer)
	var name_label := Ui.text(str(row.get("name", "")), 27)
	line.add_child(name_label)
	_name_labels.append(name_label)
	var role := Ui.text(HeroCatalog.name_of(hero), 20, Ui.MUTED, false, true)
	line.add_child(role)
	_role_labels.append(role)
	if is_mvp:
		var badge := Ui.panel(Ui.padded(Ui.box(Ui.GOLD, Ui.GOLD, 16.0, 0.0), 14, 0, 14, 0))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(Ui.text("MVP", Ui.TEXT_MIN, Ui.NIGHT, true))
		line.add_child(badge)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	var keys: Array[String] = ["damage", "revives", "taken"]
	for column in keys.size():
		var value := Ui.text(Ui.number(int(row.get(keys[column], 0))), 27)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		_number_cells.append([value, column])
	return panel


## Takımın kahramanları yan yana; bu cihazın oyuncusu ortada ve öndedir.
## Resimler `room` genişliğine sığacak kadar küçülür ki sol sütun tabloyu
## ekranın dışına itmesin.
func _fill_lineup(rows: Array[Dictionary], local_slot: int, room: float) -> void:
	for child in _lineup.get_children():
		_lineup.remove_child(child)
		child.queue_free()
	var others := float(maxi(rows.size() - 1, 0))
	var full_width := LINEUP_FRONT + others * (LINEUP_SIDE - LINEUP_OVERLAP)
	var shrink := clampf(room / full_width, LINEUP_MIN_SHRINK, 1.0)
	_lineup.add_theme_constant_override("separation", -roundi(LINEUP_OVERLAP * shrink))
	var ordered: Array[Dictionary] = []
	var local: Dictionary = {}
	for row in rows:
		if int(row.get("slot", -1)) == local_slot:
			local = row
		else:
			ordered.append(row)
	if not local.is_empty():
		ordered.insert(ordered.size() / 2, local)
	for row in ordered:
		var hero := ProfileRules.clean_hero(int(row.get("hero", 0)))
		var front := row == local or ordered.size() == 1
		var picture := TextureRect.new()
		picture.texture = Ui.portrait(HeroCatalog.id_of(hero) + "_full")
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * floorf((LINEUP_FRONT if front else LINEUP_SIDE) * shrink)
		picture.size_flags_vertical = Control.SIZE_SHRINK_END
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.z_index = 1 if front else 0
		_lineup.add_child(picture)


## İki sütunu, kenar boşlukları düşüldükten sonra kalan genişliğe sığdırır.
## Tablo en zengin halinden (geniş sütunlar, sınıf adları) en yalın haline doğru
## denenir; kahraman dizilimine yer bırakan ilk hal kalır, dizilim de artan yere
## göre küçülür. O da yetmezse önce sütun arası boşluk daralır, sonra uzun adlar
## kısaltılır. Böylece uzun adlar ya da çentik yüzünden daralan ekran tabloyu
## güvenli alanın dışına taşırmaz.
func _fit_width() -> void:
	if not is_inside_tree():
		return
	_limit_names(INF)
	var room := size.x - SafeArea.left - SafeArea.right - COLUMN_GAP
	var left_min := maxf(LEFT_MIN_WIDTH, maxf(
		_title.get_combined_minimum_size().x, _info_pill.get_combined_minimum_size().x))
	var layouts: Array[Array] = [[COLUMNS_WIDE, true], [COLUMNS_WIDE, false], [COLUMNS_NARROW, false]]
	var lineup_room := left_min
	for layout in layouts:
		_set_table(layout[0], layout[1])
		lineup_room = room - _right.get_combined_minimum_size().x
		if lineup_room >= left_min:
			break
	var over := maxf(0.0, left_min - lineup_room)
	var gap := COLUMN_GAP - minf(over, COLUMN_GAP - COLUMN_GAP_MIN)
	_columns.add_theme_constant_override("separation", roundi(gap))
	if over > COLUMN_GAP - gap:
		_limit_names(room + COLUMN_GAP - gap - left_min)
	_fill_lineup(_lineup_rows, _lineup_local, maxf(lineup_room, left_min))


## Tablonun satırlarını `width` genişliğe sığdırır: sığmayan satırdaki oyuncu
## adı taştığı kadar kısalır ve sonu "…" olur. INF verilirse adlar tam yazılır.
func _limit_names(width: float) -> void:
	for i in _name_labels.size():
		var label := _name_labels[i]
		label.clip_text = false
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		label.custom_minimum_size.x = 0.0
		var row := _rows.get_child(i) as Control
		var over := row.get_combined_minimum_size().x - width
		if over > 0.0:
			var full := label.get_combined_minimum_size().x
			label.clip_text = true
			# Kısa adlarda da "…" görünsün diye zorlanır.
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
			label.custom_minimum_size.x = maxf(NAME_MIN_WIDTH, full - over)


## Tablonun sayı sütunlarının genişliğini ve sınıf adlarının görünürlüğünü ayarlar.
func _set_table(widths: Array, roles: bool) -> void:
	for label in _role_labels:
		if is_instance_valid(label):
			label.visible = roles
	for i in _header_cells.size():
		_header_cells[i].custom_minimum_size.x = widths[i]
	for cell in _number_cells:
		var label := cell[0] as Label
		if is_instance_valid(label):
			label.custom_minimum_size.x = widths[cell[1]]
