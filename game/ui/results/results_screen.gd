class_name ResultsScreen
extends Control
## Av sonucu ekranı: başlık ve yıldızlar, takımın kahramanları, oyuncu başına
## istatistik tablosu, ödüller ve iki düğme.
##
## Tüm sayılar sunucudan gelir (bkz. HuntSummary ve RewardService); bu ekran
## yalnızca gösterir.
##
## Ödül kartları (ekranın asıl anı, sağ sütunun en üstünde): altın, seviye
## (deneyim çubuğuyla), taç parçası / malzeme ve düşen eşya ya da boss sandığı.
## Kart ikonları Quaternius'un CC0 eşya paketinden (assets/ui/rewards, bkz.
## assets/LICENSES-CC0.md). Kartlar sırayla açılır, sayılar sayarak dolar.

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
## Dar ekranda sol sütun (başlık ve kahramanlar) en çok buna kadar daralır.
const LEFT_TIGHT_WIDTH: float = 300.0
## Başlığın yazı boyu: normalde ve yer daraldığında en küçük hali.
const TITLE_SIZE: int = 60
const TITLE_SIZE_MIN: int = 42
## Bilgi hapının iç boşluğu (sol + sağ); yazı bu pay düşülüp kaydırılır.
const INFO_PAD: float = 52.0
## Bilgi satırındaki bölümlerin ayracı; yer yetmezse satır buradan bölünür.
const INFO_SEP: String = "    •    "
## Düğme satırı: Lobiye dön ve küçük Tekrar oyna düğmesinin normal ve dar
## ekrandaki genişliği.
const LOBBY_WIDTH: float = 250.0
const LOBBY_WIDTH_TIGHT: float = 190.0
const REPLAY_WIDTH: float = 220.0
const REPLAY_WIDTH_TIGHT: float = 170.0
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
## Altın ve deneyim sayılarının sayarak dolma süresi.
const COUNT_SECONDS: float = 0.7

## Ödül kartlarının yüksekliği ve ikon boyu: normal ve kalabalık takımda.
const CARD_HEIGHT: float = 216.0
const CARD_HEIGHT_COMPACT: float = 164.0
const CARD_ICON: float = 100.0
const CARD_ICON_COMPACT: float = 64.0
const REWARD_DIR: String = "res://assets/ui/rewards/"
## Boss malzemesi; düştüyse malzeme kartı onu gösterir.
const CROWN_SHARD: String = "bogurtlen_taci_parcasi"
## Krem kartların üstündeki ikincil yazı rengi.
const INK_SOFT: Color = Color("5e507a")
## Yıldızın ışık yansıması: bir geçişin süresi ve geçişler arası bekleme.
## Yıldızlar sırayla oturduğu için yansıma da yıldızdan yıldıza kayar.
const SHINE_SHADER: Shader = preload("res://ui/theme/star_shine.gdshader")
const SHINE_SECONDS: float = 0.75
const SHINE_PAUSE: float = 2.4

## Kazanılan ve kazanılmayan yıldız (12 Stars Asset Pack, CC0).
const STAR_ON: Texture2D = preload("res://assets/ui/rewards/star_gold.png")
const STAR_OFF: Texture2D = preload("res://assets/ui/rewards/star_empty.png")
## Sayarak dolan sayılarda en çok bu kadar titreşim tıkı (sayaç tık tık dolar).
const COUNT_TICKS: int = 8

var _margin: MarginContainer
var _columns: HBoxContainer
var _title: Label
var _stars: Array[TextureRect] = []
## Yıldızların ışık yansıması (star_shine.gdshader) ve onu tekrar tekrar
## oynatan tween'ler.
var _shines: Array[ShaderMaterial] = []
var _shine_tweens: Array[Tween] = []
var _background: TextureRect
## Kahramanların arkasındaki ışık hüzmeleri (yalnızca zaferde).
var _stage_rays: SunRays
## Ödül kutuları (sırayla "pıt" diye açılırlar).
var _tile_panels: Array[Control] = []
var _lineup: HBoxContainer
var _info: Label
var _info_pill: PanelContainer
var _right: VBoxContainer
var _left: VBoxContainer
var _rows: VBoxContainer
## Ödül kartları (bkz. `_card`).
var _gold_card: Dictionary
var _xp_card: Dictionary
var _material_card: Dictionary
var _chest_card: Dictionary
## Günün Avı'nda kalan hak (-1: Günün Avı değil).
var _daily_tries: int = -1
var _again: ShinyButton
var _lobby: Button
var _buttons: HBoxContainer
## Sığdırma bir sonraki kareye ertelendi (bkz. `_queue_fit`).
var _fit_queued: bool = false
## Kahraman dizilimini en son kuran ölçü; değişmediyse dizilim yeniden kurulmaz.
var _lineup_key: String = ""
var _next: ShinyButton
## "Sonraki bölüm" görünürken "Tekrar oyna"nın küçük hali.
var _replay: Button
## Eğitim Avı kazanıldı: yalnızca "Devam" görünür (bkz. set_tutorial).
var _tutorial_victory: bool = false
## Sonraki bölümün adı ("": düğme gizli) ve yerel oyuncunun ona bastığı.
var _next_name: String = ""
var _next_chosen: bool = false
## Bu avda sonraki bölümün kilidi yeni açıldı (ödülden; düğmede yazar).
var _next_unlocked: bool = false
var _role_labels: Array[Label] = []
var _name_labels: Array[Label] = []
var _cards: Array[Dictionary] = []
## Başlıktaki ve satırlardaki sayı hücreleri; her biri [etiket, sütun sırası].
var _number_cells: Array[Array] = []
var _header_cells: Array[Label] = []
var _lineup_rows: Array[Dictionary] = []
var _lineup_local: int = -1
## Taç Tüyü ödülü: bossu ilk kez yenilen bölümde ödül kartlarından sonra açılır.
var feather_reveal: FeatherReveal
## Ödül kartlarının açılması bittikten sonra tüyün gelme gecikmesi (saniye).
const FEATHER_DELAY: float = 1.8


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
	feather_reveal = FeatherReveal.new()
	add_child(feather_reveal)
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
	_background = TextureRect.new()
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Arkadaki oyuna dokunuş geçmesin.
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_background)
	_set_mood(true)


## Zaferde sıcak, ışıklı mor-lacivert; yenilgide soğuk ve sönük zemin.
func _set_mood(victory: bool) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("4a4fa8") if victory else Color("3b3d5c"))
	gradient.set_color(1, Ui.NIGHT)
	gradient.add_point(0.5, Color("2a2f66") if victory else Color("272a45"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	# Işık sol sütundaki kahramanların üstünden gelir.
	texture.fill_from = Vector2(0.2, 0.5)
	texture.fill_to = Vector2(1.1, 1.1)
	texture.width = 128
	texture.height = 128
	_background.texture = texture
	if _stage_rays != null:
		_stage_rays.visible = victory


func _build_left(columns: HBoxContainer) -> void:
	var column := Ui.vbox(4)
	column.custom_minimum_size = Vector2(LEFT_MIN_WIDTH, 0)
	_left = column
	columns.add_child(column)

	_title = Ui.text("", TITLE_SIZE, Ui.GOLD, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(_title, 12)
	Ui.drop_shadow(_title, 6, Ui.INK)
	column.add_child(_title)

	var stars := Ui.hbox(4)
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.custom_minimum_size = Vector2(0, 96)
	column.add_child(stars)
	for i in HuntScore.MAX_STARS:
		# Ortadaki yıldız daha büyük ve biraz yukarıda durur.
		var middle := i == 1
		var star := TextureRect.new()
		star.texture = STAR_OFF
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2.ONE * (96.0 if middle else 72.0)
		star.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if middle else Control.SIZE_SHRINK_END
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars.add_child(star)
		_stars.append(star)
		var shine := ShaderMaterial.new()
		shine.shader = SHINE_SHADER
		star.material = shine
		_shines.append(shine)
		_shine_tweens.append(null)

	# Sahne: arkada ışık hüzmeleri ve ayakların altında gölge, önde kahramanlar.
	var stage := Ui.panel(StyleBoxEmpty.new())
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stage)
	var back := Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(_draw_podium.bind(back))
	stage.add_child(back)
	_stage_rays = SunRays.new(Color(1.0, 0.86, 0.55, 0.13), 330.0)
	_stage_rays.count = 14
	_stage_rays.anchor_left = 0.5
	_stage_rays.anchor_right = 0.5
	_stage_rays.anchor_top = 0.52
	_stage_rays.anchor_bottom = 0.52
	back.add_child(_stage_rays)
	_lineup = Ui.hbox(-roundi(LINEUP_OVERLAP))
	_lineup.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(_lineup)

	_info_pill = Ui.panel(Ui.padded(Ui.dark_box(26.0, 0.7), 26, 8, 26, 8))
	_info_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_info_pill)
	_info = Ui.text("", 20)
	# Uzun bilgi satırı (bölüm, süre, "Zor tamamlandı") sütuna sığmazsa alt
	# satıra geçer; sütunu genişletip sağ sütunu ekrandan itmez.
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_pill.add_child(_info)


## Kahramanların durduğu yer: ayakların altında yumuşak, yassı gölge.
func _draw_podium(canvas: Control) -> void:
	var width := minf(canvas.size.x * 0.46, 230.0)
	var center := Vector2(canvas.size.x * 0.5, canvas.size.y - 22.0)
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.16))
	canvas.draw_circle(Vector2.ZERO, width, Color(Ui.INK, 0.4))
	canvas.draw_circle(Vector2.ZERO, width * 0.72, Color(Ui.INK, 0.3))
	canvas.draw_set_transform(Vector2.ZERO)


func _build_right(columns: HBoxContainer) -> void:
	var column := Ui.vbox(14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(column)
	_right = column

	# Ödüller en üstte: bu ekranın asıl anı.
	var cards := Ui.hbox(14)
	column.add_child(cards)
	_gold_card = _card(cards, "reward_gold")
	_xp_card = _card(cards, "reward_level")
	_material_card = _card(cards, "reward_crown_shard")
	_chest_card = _card(cards, "reward_chest_gold")
	# Deneyim kartında seviye çubuğu, eşya kartında ışık hüzmeleri var.
	var bar := UiBar.new(14.0, Ui.CYAN)
	bar.back_color = Color(Ui.INK, 0.14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(_xp_card["column"] as VBoxContainer).add_child(bar)
	(_xp_card["column"] as VBoxContainer).move_child(bar, 2)
	_xp_card["bar"] = bar
	var rays := SunRays.new(Color(1.0, 1.0, 1.0, 0.5), 66.0)
	rays.anchor_left = 0.5
	rays.anchor_right = 0.5
	rays.anchor_top = 0.5
	rays.anchor_bottom = 0.5
	(_chest_card["icon_box"] as Control).add_child(rays)
	(_chest_card["icon_box"] as Control).move_child(rays, 0)
	_chest_card["rays"] = rays
	_clear_reward()

	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	var table := Ui.vbox(6)
	column.add_child(table)
	var header := Ui.hbox(0)
	table.add_child(header)
	var indent := Control.new()
	indent.custom_minimum_size = Vector2(102, 0)
	header.add_child(indent)
	for title: String in ["OYUNCU", "HASAR", "KALDIRMA", "ALINAN"]:
		var label := Ui.text(title, Ui.TEXT_MIN, Color(Ui.MUTED, 0.75))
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
	table.add_child(_rows)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)

	var buttons := Ui.hbox(20)
	column.add_child(buttons)
	_buttons = buttons
	var lobby := Ui.button("Lobiye dön", ButtonSkin.Role.NEUTRAL, 32)
	_lobby = lobby
	lobby.name = "LobbyButton"
	lobby.custom_minimum_size = Vector2(LOBBY_WIDTH, 92)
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
	_replay.custom_minimum_size = Vector2(REPLAY_WIDTH, 92)
	_replay.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_replay.visible = false
	_replay.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(_replay)
	buttons.add_child(_next)


## Ödül kartı (Oyuncak Kutusu krem kartı): büyük ikon, değer, ad ve alt not.
## İkonun üstünde yazı (seviye numarası) ve sağ üst köşede küçük çip olabilir.
func _card(parent: Control, icon_name: String) -> Dictionary:
	var style := Ui.padded(Ui.cream_card(24.0), 10, 12, 10, 14)
	var panel := Ui.panel(style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.0
	panel.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	parent.add_child(panel)
	_tile_panels.append(panel)
	var column := Ui.vbox(2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2.ONE * CARD_ICON
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon_box)
	var picture := TextureRect.new()
	picture.texture = _reward_texture(icon_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(picture)
	var badge := Ui.text("", 34, Color.WHITE, true)
	Ui.outline(badge, 10)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.offset_top = 6.0
	icon_box.add_child(badge)

	var value := Ui.text("", 34, Ui.INK, true)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(value)
	var label := Ui.text("", Ui.TEXT_MIN, INK_SOFT, false, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(label)
	var foot := Ui.text("", Ui.TEXT_MIN, INK_SOFT, false, true)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(foot)

	# Köşe çipi (ör. bugünkü boss sandığı 2/3, "Yeni seviye").
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(overlay)
	var corner := Ui.panel(Ui.padded(Ui.dark_box(14.0, 0.92), 10, 0, 10, 2))
	corner.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_left = 0.0
	corner.offset_right = 4.0
	corner.offset_top = -4.0
	corner.visible = false
	overlay.add_child(corner)
	var corner_label := Ui.text("", Ui.TEXT_MIN, Ui.CREAM, true)
	corner.add_child(corner_label)

	var card := {"panel": panel, "style": style, "column": column, "icon_box": icon_box,
		"icon": picture, "badge": badge, "value": value, "label": label, "foot": foot,
		"corner": corner, "corner_label": corner_label}
	_cards.append(card)
	return card


static func _reward_texture(icon_name: String) -> Texture2D:
	var path := REWARD_DIR + icon_name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


# --- Gösterim ---

## Sunucudan gelen özeti gösterir (bkz. HuntSummary.summary_received).
func show_summary(summary: Dictionary, local_slot: int) -> void:
	var victory: bool = summary["victory"]
	var rows: Array[Dictionary] = summary["rows"]
	var tower_floor := int(summary.get("tower_floor", 0))
	var in_tower := HuntDirector.current != null and HuntDirector.current.tower
	_title.text = ("KAT %d" % tower_floor) if in_tower else ("AV TAMAMLANDI" if victory else "AV BAŞARISIZ")
	_title.add_theme_color_override("font_color", Ui.GOLD if victory or in_tower else Color("ff8d7d"))
	_set_mood(victory)
	for i in _stars.size():
		var earned := i < (summary["stars"] as int)
		_stars[i].texture = STAR_ON if earned else STAR_OFF
		_shine(i, false)
	var chapter := HuntDirector.current.chapter if HuntDirector.current != null else 0
	var tier := HuntDirector.current.tier if HuntDirector.current != null else 0
	_info.text = "%s  ·  Bölüm %d%s    •    Süre %s" % [
		HuntChapters.display_name(chapter), chapter + 1,
		"  ·  " + DifficultyRules.display_name(tier) if tier > 0 else "", Ui.clock(summary["ticks"])]
	if HuntChapters.tutorial:
		_info.text = "Eğitim Avı  ·  %s    •    Süre %s" % [HuntChapters.display_name(chapter), Ui.clock(summary["ticks"])]
	if in_tower:
		_info.text = "Karga Kulesi  ·  %s ulaştın    •    Süre %s" % [TowerRules.to_floor(tower_floor),
				Ui.clock(summary["ticks"])]
	_daily_tries = -1
	if HuntDirector.current != null and HuntDirector.current.daily:
		# Günün Avı: başlıkta takımın puanı, altta günün rekoru ve kalan hak.
		var score := HuntDirector.current.daily_score
		var best := score
		_daily_tries = 1
		if TestSave.enabled():
			var state := TestSave.shared().daily_state()
			best = maxi(best, int(state["best"]))
			_daily_tries = DailyRules.tries_left(state)
		_title.text = "PUAN %s" % DailyRules.format_score(score)
		_title.add_theme_color_override("font_color", Ui.GOLD)
		_info.text = "Günün Avı  ·  %s    •    Bugünkü en iyi %s    •    Kalan hak %d/%d" % [
				HuntDirector.current.boss_name(), DailyRules.format_score(best), _daily_tries, DailyRules.tries()]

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
	_right.add_theme_constant_override("separation", 10 if compact else 14)
	_rows.add_theme_constant_override("separation", 6 if compact else 10)
	for card in _cards:
		(card["panel"] as Control).custom_minimum_size.y = CARD_HEIGHT_COMPACT if compact else CARD_HEIGHT
		(card["icon_box"] as Control).custom_minimum_size = Vector2.ONE * (CARD_ICON_COMPACT if compact else CARD_ICON)
	for i in rows.size():
		_rows.add_child(_row(rows[i], i == mvp, compact))
	_lineup_rows = rows
	_lineup_local = local_slot
	visible = true
	_fit_width()

	_again.title = _again_text()
	_again.disabled = _daily_tries == 0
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
	# Her yıldız oturduğu an parıltı saçar ve telefon titrer; sonra yüzeyinde
	# ışıltılar yanıp söner.
	for i in mini(int(summary["stars"]), _stars.size()):
		_pop(_stars[i], STAR_DELAY + i * STAR_STEP, 1.8, &"ui_confirm", _star_landed.bind(i))


func _star_landed(index: int) -> void:
	_shine(index, true)
	Haptics.bump()


## Kazanılan yıldızda ışık yansıması: oturur oturmaz bir kez, sonra birkaç
## saniyede bir sol alttan sağ üste geçer. Yıldızlar sırayla parlar.
## "Efektleri azalt" açıksa yansıma yok.
func _shine(index: int, on: bool) -> void:
	var tween := _shine_tweens[index]
	if tween != null and tween.is_valid():
		tween.kill()
	_shine_tweens[index] = null
	var shine := _shines[index]
	shine.set_shader_parameter("progress", 0.0)
	if not on or LocalProfile.reduce_effects or not is_inside_tree():
		return
	tween = create_tween().set_loops()
	tween.tween_method(func(v: float) -> void: shine.set_shader_parameter("progress", v),
			0.0, 1.0, SHINE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(SHINE_PAUSE)
	_shine_tweens[index] = tween


## Bir öğeyi büyükten (ya da küçükten) yerine oturtarak gösterir. "Efektleri
## azalt" açıksa hareket yok.
## `landed` öğe yerine oturduğu an çağrılır (efektler azaltılmışsa hemen).
func _pop(item: Control, delay: float, from_scale: float, sound: StringName = &"",
		landed: Callable = Callable()) -> void:
	if LocalProfile.reduce_effects or not is_inside_tree():
		if landed.is_valid():
			landed.call()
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
	if landed.is_valid():
		var land := create_tween()
		land.tween_interval(delay + POP_SECONDS * 0.55)
		land.tween_callback(landed)


## Ödül gelene kadar kartlar bekleme durumunda: ikonlar soluk, değerler "...".
func _clear_reward() -> void:
	if feather_reveal != null:
		feather_reveal.close()
	for card in _cards:
		_card_state(card, true)
		(card["value"] as Label).text = "..."
		(card["value"] as Label).add_theme_color_override("font_color", Ui.INK)
		(card["foot"] as Label).text = ""
		(card["foot"] as Label).visible = false
		(card["badge"] as Label).text = ""
		(card["corner"] as Control).visible = false
	(_gold_card["label"] as Label).text = "Altın"
	(_xp_card["label"] as Label).text = "Deneyim"
	(_xp_card["bar"] as UiBar).visible = false
	(_material_card["icon"] as TextureRect).texture = _reward_texture("reward_crown_shard")
	(_material_card["label"] as Label).text = "Malzeme"
	(_chest_card["icon"] as TextureRect).texture = _reward_texture("reward_chest_gold")
	(_chest_card["value"] as Label).text = "—"
	(_chest_card["label"] as Label).text = "Boss sandığı"
	(_chest_card["rays"] as SunRays).visible = false


## Kartın zemini ve ikonu: `dim` ise (ödül yok ya da bekleniyor) soluk.
func _card_state(card: Dictionary, dim: bool, fill: Color = Color("fff8e8")) -> void:
	(card["style"] as StyleBoxFlat).bg_color = Color("e9dcc4") if dim else fill
	(card["icon"] as TextureRect).modulate = Color(1, 1, 1, 0.4) if dim else Color.WHITE


## Kartın alt notu (boşsa gizlenir ki kart içeriği ortada kalsın).
static func _set_foot(card: Dictionary, text: String) -> void:
	(card["foot"] as Label).text = text
	(card["foot"] as Label).visible = text != ""


## Kartın sağ üst köşesindeki çip (boşsa gizli).
static func _set_corner(card: Dictionary, text: String, fill: Color = Color(Ui.NIGHT, 0.92)) -> void:
	(card["corner"] as Control).visible = text != ""
	(card["corner_label"] as Label).text = text
	var style := (card["corner"] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = fill


## Sunucunun bildirdiği ödül (bkz. RewardService._reward_for). `persisted`
## false ise ödül hesaba yazılmamıştır (tek başına deneme ya da yerel ağ odası).
func set_reward(reward: Dictionary) -> void:
	for i in _tile_panels.size():
		_pop(_tile_panels[i], TILE_DELAY + i * TILE_STEP, 0.55)
	if reward.has("chapter_unlocked"):
		_next_unlocked = true
	if reward.has("feather"):
		_after(FEATHER_DELAY, feather_reveal.reveal.bind(int(reward["feather"])))

	# Altın.
	var gold := int(reward.get("gold", 0))
	_card_state(_gold_card, gold <= 0)
	_count_up(_gold_card["value"], gold, "+%s", TILE_DELAY + POP_SECONDS * 0.5)
	(_gold_card["label"] as Label).text = "Altın"
	if reward.get("test_save", false):
		# PLACEHOLDER (TEST MODU): ödül yalnızca bu cihazdaki test kaydına yazıldı.
		_set_foot(_gold_card, "test kaydı")
	elif not reward.get("persisted", false):
		_set_foot(_gold_card, "hesaba yazılmadı")
	else:
		_set_foot(_gold_card, "")
	# Sezon Yolu puanı (YP) altın kartının köşesinde.
	var pass_points := int(reward.get("pass_points", 0))
	_set_corner(_gold_card, "+%d YP" % pass_points if pass_points > 0 else "", Color("5a3d9a"))
	var tier := int(reward.get("tier", 0))
	if tier > DifficultyRules.NORMAL:
		# Zor / Kâbus: altın ve XP kademeyle çarpıldı.
		_set_corner(_gold_card, "%s x%s" % [DifficultyRules.display_name(tier),
				String.num(DifficultyRules.reward(tier), 1).replace(".", ",").trim_suffix(",0")],
				DifficultyRules.color(tier).darkened(0.25))
	if reward.has("tier_cleared"):
		_info.text += "    •    %s tamamlandı: yeni yıldız!" % str(reward["tier_cleared"])
		_queue_fit()
	if reward.get("replay", false):
		# Daha önce temizlenen bölüm: ödül azaltılmış (bkz. LootRules.REPLAY_SCALE).
		_set_corner(_gold_card, "Tekrar: %%%d" % roundi(LootRules.REPLAY_SCALE * 100.0), Color("6b6b7a"))

	# Deneyim ve seviye: yıldızın üstünde seviye, altında bir sonrakine çubuk.
	var xp := int(reward.get("xp", 0))
	_card_state(_xp_card, xp <= 0)
	_count_up(_xp_card["value"], xp, "+%s XP", TILE_DELAY + TILE_STEP + POP_SECONDS * 0.5)
	var bar := _xp_card["bar"] as UiBar
	if reward.get("level_known", false):
		var level := int(reward.get("level", 1))
		var leveled := level > int(reward.get("level_before", level))
		(_xp_card["badge"] as Label).text = str(level)
		(_xp_card["label"] as Label).text = "Seviye %d" % level
		_set_corner(_xp_card, "Yeni seviye" if leveled else "", Color("2f9e5b"))
		var needed := int(reward.get("level_xp_needed", 0))
		var into := int(reward.get("level_xp", 0))
		var target := 1.0 if needed <= 0 else clampf(float(into) / float(needed), 0.0, 1.0)
		var start := 0.0 if leveled or needed <= 0 else clampf(float(into - xp) / float(needed), 0.0, 1.0)
		bar.visible = true
		# Seviye atlandıysa çubuk dolunca yıldız parlar ve telefon güçlü titrer.
		_fill_bar(bar, start, target, TILE_DELAY + TILE_STEP + POP_SECONDS,
				_card_burst.bind(_xp_card, true) if leveled else Callable())
	else:
		(_xp_card["badge"] as Label).text = ""
		(_xp_card["label"] as Label).text = "Deneyim"
		_set_corner(_xp_card, "")
		bar.visible = false

	# Malzeme: taç parçası düştüyse kart onun; diğerleri alt notta toplanır.
	# Ayrıntılı döküm envanter ekranında.
	var materials: Dictionary = reward.get("materials", {})
	var total := 0
	var most := ""
	for id: String in materials:
		total += int(materials[id])
		if most == "" or int(materials[id]) > int(materials[most]):
			most = id
	var shards := int(materials.get(CROWN_SHARD, 0))
	var picture := _material_card["icon"] as TextureRect
	if shards > 0:
		picture.texture = _reward_texture("reward_crown_shard")
		(_material_card["value"] as Label).text = "+%d" % shards
		(_material_card["label"] as Label).text = "Taç parçası"
		_set_foot(_material_card, "+%d malzeme" % (total - shards) if total > shards else "")
	else:
		picture.texture = ItemIcons.for_material(most) if most != "" else ItemIcons.named("pouch")
		(_material_card["value"] as Label).text = "+%d" % total if total > 0 else "—"
		(_material_card["label"] as Label).text = "Malzeme" if total > 0 else "Malzeme yok"
		_set_foot(_material_card, "")
	_card_state(_material_card, total <= 0)
	if shards > 0:
		_after(TILE_DELAY + 2 * TILE_STEP + POP_SECONDS * 0.55, _card_burst.bind(_material_card, false))

	# Eşya ya da boss sandığı. Bugünkü sandık sayısı köşedeki çipte.
	var chests := ""
	if reward.get("boss_chest", false) and reward.get("level_known", false):
		chests = "%d/%d" % [
			mini(int(reward.get("boss_chests_today", 0)), int(reward.get("boss_chests_limit", 3))),
			int(reward.get("boss_chests_limit", 3))]
	var item: Dictionary = reward.get("item", {})
	var rays := _chest_card["rays"] as SunRays
	var value := _chest_card["value"] as Label
	var chest_icon := _chest_card["icon"] as TextureRect
	if not item.is_empty():
		var rarity_id := str(item.get("rarity", ""))
		var colors: Array = ItemIcons.TILE_COLORS.get(rarity_id, ItemIcons.TILE_COLORS["common"])
		_card_state(_chest_card, false, (colors[0] as Color).lightened(0.35))
		chest_icon.texture = ItemIcons.for_template(str(item.get("template", "")))
		rays.visible = true
		rays.color = Color(colors[1] as Color, 0.4)
		value.text = str(GearRules.rarity(rarity_id).get("name", ""))
		value.add_theme_color_override("font_color", rarity_ink(rarity_id))
		(_chest_card["label"] as Label).text = str(GearRules.template(str(item.get("template", ""))).get("name", ""))
		var perks := GearModal.perk_names(item)
		_set_foot(_chest_card, "✦ " + perks if perks != "" else "")
		_set_corner(_chest_card, chests)
		# Eşya en son ve daha gösterişli açılır.
		_pop(_chest_card["icon_box"], TILE_DELAY + 4 * TILE_STEP + POP_SECONDS, 2.2, &"ui_confirm",
				_card_burst.bind(_chest_card, true))
	elif reward.get("boss_chest", false):
		_card_state(_chest_card, false)
		chest_icon.texture = _reward_texture("reward_chest_gold")
		rays.visible = false
		value.text = chests if chests != "" else "Açıldı"
		value.add_theme_color_override("font_color", Ui.INK)
		(_chest_card["label"] as Label).text = "Azaltılmış sandık" if reward.get("reduced", false) \
				else "Bugünkü boss sandığı"
		_set_foot(_chest_card, "")
		_set_corner(_chest_card, "")
	else:
		_card_state(_chest_card, true)
		chest_icon.texture = _reward_texture("reward_chest_open")
		rays.visible = false
		value.text = "—"
		value.add_theme_color_override("font_color", Ui.INK)
		(_chest_card["label"] as Label).text = "Boss sandığı yok"
		_set_foot(_chest_card, "")
		_set_corner(_chest_card, "")


## Önemli bir ödülün anı: telefon titrer (`big`: en güçlü).
func _card_burst(_card_data: Dictionary, big: bool) -> void:
	if big:
		Haptics.thud()
	else:
		Haptics.bump()


## `delay` saniye sonra `action`ı çağırır (efektler azaltılmışsa hemen).
func _after(delay: float, action: Callable) -> void:
	if LocalProfile.reduce_effects or not is_inside_tree():
		action.call()
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(action)


## Sayı etiketini sıfırdan `target`a sayarak doldurur (`pattern` örn. "+%s").
## Sayarken telefon tık tık titrer (en çok COUNT_TICKS kez), bitince bir kez
## daha güçlü titrer.
func _count_up(label: Label, target: int, pattern: String, delay: float) -> void:
	label.text = pattern % Ui.number(target)
	if target <= 0:
		return
	if LocalProfile.reduce_effects or not is_inside_tree():
		Haptics.bump()
		return
	label.text = pattern % "0"
	var ticks := mini(COUNT_TICKS, target)
	var state := {"tick": 0}
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(func(v: float) -> void:
		label.text = pattern % Ui.number(roundi(v))
		var tick := floori(v / float(target) * float(ticks))
		if tick > int(state["tick"]) and tick < ticks:
			state["tick"] = tick
			Haptics.tap(),
			0.0, float(target), COUNT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Haptics.bump)


## Deneyim çubuğunu eski yerinden yenisine doldurur; dolunca `filled` çağrılır.
func _fill_bar(bar: UiBar, from: float, to: float, delay: float, filled: Callable = Callable()) -> void:
	bar.ratio = to
	if LocalProfile.reduce_effects or not is_inside_tree():
		if filled.is_valid():
			filled.call()
		return
	bar.ratio = from
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(bar, "ratio", to, COUNT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if filled.is_valid():
		tween.tween_callback(filled)


## Nadirliğin krem kart üstünde okunan koyu rengi.
static func rarity_ink(rarity_id: String) -> Color:
	match rarity_id:
		"rare":
			return Color("1d6fa3")
		"epic":
			return Color("7a3cba")
		"legendary":
			return Color("a8640a")
	return Color("6b5a3e")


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
	if _daily_tries >= 0:
		# Günün Avı kendiliğinden yeniden başlamaz: her deneme bir hak ister.
		_again.subtitle = "Bugünkü hakların bitti" if _daily_tries == 0 \
				else "Bir hak kullanılır  ·  kalan %d" % _daily_tries
		if _daily_tries == 0:
			_again.disabled = true
		return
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
	# Düğme yazıları değişti; satır hâlâ sığıyor mu bakılır.
	_queue_fit()


## Bossu yenilen bölümden sonra açılan bölümün adı; boşsa düğme gizlenir.
func set_next_chapter(chapter_name: String) -> void:
	var changed := _next_name != chapter_name
	_next_name = chapter_name
	_next.visible = chapter_name != ""
	# Sonraki bölüm ana düğme olur; tekrar oynamak küçük düğmeyle kalır.
	_again.visible = not _next.visible and not _tutorial_victory
	_replay.visible = _next.visible
	if changed:
		_fit_width()


## Eğitim Avı: zaferde tek düğme "Devam" (ilk açılış akışı sürer), yenilgide
## "Tekrar dene" ve küçük "Geç". Diğer avlarda düğmeler eski haline döner.
func set_tutorial(on: bool, victory: bool) -> void:
	_lobby.text = ("Devam" if victory else "Geç") if on else "Lobiye dön"
	Ui.set_button_role(_lobby, ButtonSkin.Role.PRIMARY if on and victory else ButtonSkin.Role.NEUTRAL)
	_lobby.custom_minimum_size = Vector2(LOBBY_WIDTH, 92)
	_lobby.size_flags_horizontal = Control.SIZE_EXPAND_FILL if on and victory else Control.SIZE_FILL
	if on and victory:
		_again.visible = false
		_replay.visible = false
		_next.visible = false
	_tutorial_victory = on and victory
	_fit_width()


## Bekleme odasında oyun bitince yeni av yerine odaya dönülür.
func _again_text() -> String:
	if RoomGate.is_room():
		return "Odaya dön"
	if _daily_tries >= 0:
		return "Tekrar dene" if _daily_tries > 0 else "Hak kalmadı"
	return "Tekrar oyna"


func _row(row: Dictionary, is_mvp: bool, compact: bool) -> Control:
	var slot := int(row.get("slot", 0))
	var hero := ProfileRules.clean_hero(int(row.get("hero", 0)))
	var color := Ui.player_color(slot)
	var style := Ui.box(Color(Ui.NIGHT, 0.86), color, 22.0, 4.0)
	style.shadow_color = Color(Ui.INK, 0.6)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 4.0)
	var panel := Ui.panel(Ui.padded(style, 18, 4 if compact else 6, 24, 4 if compact else 6))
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
## göre küçülür. Yine yetmezse sırayla: düğmeler daralır, başlık küçülür, sol
## sütun `LEFT_TIGHT_WIDTH`'e kadar daralır, sütun arası boşluk daralır ve en
## son uzun adlar kısaltılır. Bilgi hapı sol sütuna göre alt satıra geçer.
## Böylece uzun adlar, uzun bilgi satırı ya da çentik yüzünden daralan ekran
## sağ sütunu güvenli alanın dışına taşırmaz.
func _fit_width() -> void:
	_fit_queued = false
	if not is_inside_tree():
		return
	_limit_names(INF)
	# Bilgi hapı ölçüme karışmasın: genişliği en sonda sol sütuna göre verilir.
	_info.custom_minimum_size.x = 0.0
	_set_tight_buttons(false)
	_title.add_theme_font_size_override("font_size", TITLE_SIZE)
	var room := size.x - SafeArea.left - SafeArea.right - COLUMN_GAP
	var left_min := maxf(LEFT_MIN_WIDTH, _title.get_combined_minimum_size().x)
	var layouts: Array[Array] = [[COLUMNS_WIDE, true], [COLUMNS_WIDE, false], [COLUMNS_NARROW, false]]
	var lineup_room := left_min
	for layout in layouts:
		_set_table(layout[0], layout[1])
		lineup_room = room - _right.get_combined_minimum_size().x
		if lineup_room >= left_min:
			break
	if lineup_room < left_min:
		_set_tight_buttons(true)
		lineup_room = room - _right.get_combined_minimum_size().x
	if lineup_room < left_min:
		# Başlık yere göre küçülür; sol sütun da başlıkla birlikte daralır.
		var title_size := TITLE_SIZE
		while title_size > TITLE_SIZE_MIN and _title.get_combined_minimum_size().x > maxf(lineup_room, LEFT_TIGHT_WIDTH):
			title_size -= 2
			_title.add_theme_font_size_override("font_size", title_size)
		left_min = clampf(lineup_room, maxf(LEFT_TIGHT_WIDTH, _title.get_combined_minimum_size().x), left_min)
	_left.custom_minimum_size.x = left_min
	var over := maxf(0.0, left_min - lineup_room)
	var gap := COLUMN_GAP - minf(over, COLUMN_GAP - COLUMN_GAP_MIN)
	_columns.add_theme_constant_override("separation", roundi(gap))
	if over > COLUMN_GAP - gap:
		_limit_names(room + COLUMN_GAP - gap - left_min)
	var left_width := maxf(lineup_room, left_min)
	_fit_info(left_width)
	var key := "%d|%d|%d" % [_lineup_rows.size(), _lineup_local, roundi(left_width)]
	if key != _lineup_key:
		_lineup_key = key
		_fill_lineup(_lineup_rows, _lineup_local, left_width)


## Sığdırmayı bu karenin sonuna erteler; aynı karedeki birden çok değişiklik
## (ödül, düğme yazıları) tek ölçüme düşer.
func _queue_fit() -> void:
	if _fit_queued:
		return
	_fit_queued = true
	_fit_width.call_deferred()


## Bilgi hapı yazısı tek satıra sığıyorsa tek satır kalır; sığmıyorsa "•"
## ayraçlarından alt satırlara bölünür (parçanın ortasından kırılmaz). Tek bir
## parça bile sığmazsa sözcükten kaydırılır.
func _fit_info(width: float) -> void:
	var limit := maxf(width - INFO_PAD, 0.0)
	var parts := _info.text.replace("\n", INFO_SEP).split(INFO_SEP)
	var lines: Array[String] = []
	for part in parts:
		if not lines.is_empty() and _info_width(lines[-1] + INFO_SEP + part) <= limit:
			lines[-1] += INFO_SEP + part
		else:
			lines.append(part)
	_info.text = "\n".join(lines)
	var widest := 0.0
	for line in lines:
		widest = maxf(widest, _info_width(line))
	_info.custom_minimum_size.x = ceilf(minf(widest, limit))


func _info_width(line: String) -> float:
	var font := _info.get_theme_font("font")
	return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_info.get_theme_font_size("font_size")).x + 2.0


## Dar ekranda Lobiye dön ve küçük Tekrar oyna düğmeleri daralır ki Sonraki
## bölüm düğmesine yer kalsın.
func _set_tight_buttons(tight: bool) -> void:
	_lobby.custom_minimum_size.x = LOBBY_WIDTH_TIGHT if tight else LOBBY_WIDTH
	_replay.custom_minimum_size.x = REPLAY_WIDTH_TIGHT if tight else REPLAY_WIDTH
	_buttons.add_theme_constant_override("separation", 12 if tight else 20)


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
