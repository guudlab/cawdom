class_name ChestTrack
extends Control
## Tam sayfa ekranlardaki ödül yolu: bir ilerleme çubuğu ve üstünde eşit
## aralıklı sandıklar. Her sandığın altında eşiği yazar; eşiğe ulaşıldıysa
## yeşil "Al" düğmesi, alındıysa tik durur, ulaşılmadıysa sandık soluktur.
## Dar halinde (`compact`) "Al" düğmesi eşik yazısının yerine gelir.
## Günün Avı (puan eşikleri) ve Karga Kulesi (boss katları) kullanır.
##
## Yalnızca gösterir; "Al" basılınca `claim_pressed` yayılır, ödülü çağıran alır.

signal claim_pressed(id: int)

const CHEST: float = 92.0
const BAR_HEIGHT: float = 16.0
const LABEL_HEIGHT: float = 26.0
const BUTTON: Vector2 = Vector2(104, 56)
const FILL: Color = Color("ffe05a")
const BACK: Color = Color(0.1, 0.03, 0.15, 0.45)

var _ratio: float = 0.0
var _marks: Array[Dictionary] = []
var _compact: bool = false


## `compact`: yer dar; "Al" düğmesi eşik yazısının altına değil yerine gelir.
func _init(compact: bool = false) -> void:
	_compact = compact
	custom_minimum_size = Vector2(0, CHEST + BUTTON.y + (0.0 if compact else LABEL_HEIGHT))
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `entries`: [{"id": int, "at": float, "label": String, "chest": String,
## "claimed": bool, "name": String (isteğe bağlı: "Al" düğmesinin düğüm adı)}],
## küçükten büyüğe. `value`: oyuncunun ulaştığı değer. `base`: çubuğun başladığı
## değer (ilk sandıktan önceki eşik).
func show_track(entries: Array, value: float, base: float = 0.0) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_marks.clear()
	_ratio = fill_ratio(entries, value, base)
	for entry: Dictionary in entries:
		var reached := value >= float(entry.get("at", 0.0))
		var claimed := bool(entry.get("claimed", false))
		var chest := PageSkin.picture(RewardArt.chest_texture(str(entry.get("chest", ""))), CHEST)
		chest.name = "Chest_%d" % int(entry.get("id", 0))
		if claimed:
			chest.modulate = Color(1, 1, 1, 0.45)
		elif not reached:
			chest.modulate = Color(0.72, 0.72, 0.8, 0.9)
		add_child(chest)
		var label := PageSkin.text(str(entry.get("label", "")), 22, PageSkin.TEXT if reached else PageSkin.TEXT_SOFT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
		var under: Control = null
		if claimed:
			under = Ui.icon_rect("check", 30.0, PageSkin.BETTER)
			under.name = "Taken_%d" % int(entry.get("id", 0))
		elif reached:
			var take := Ui.button("Al", ButtonSkin.Role.POSITIVE, 24)
			take.name = str(entry.get("name", "Take_%d" % int(entry.get("id", 0))))
			take.pressed.connect(func() -> void: claim_pressed.emit(int(entry.get("id", 0))))
			under = take
		if under != null:
			add_child(under)
			label.visible = not (_compact and under is Button)
		_marks.append({"chest": chest, "label": label, "under": under})
	_place()
	queue_redraw()


## Çubuğun dolu oranı (0-1). Sandıklar eşit aralıklı durur; dolgu iki eşik
## arasında orantılı ilerler.
static func fill_ratio(entries: Array, value: float, base: float = 0.0) -> float:
	var count := entries.size()
	if count == 0:
		return 0.0
	var ratio := 0.0
	var last := base
	for index in count:
		var at := float((entries[index] as Dictionary).get("at", 0.0))
		if value >= at:
			ratio = float(index + 1) / float(count)
		else:
			if at > last:
				ratio += clampf((value - last) / (at - last), 0.0, 1.0) / float(count)
			break
		last = at
	return clampf(ratio, 0.0, 1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()
		queue_redraw()


func _bar_rect() -> Rect2:
	return Rect2(0.0, (CHEST - BAR_HEIGHT) * 0.5 + 8.0, maxf(size.x - CHEST * 0.5, 1.0), BAR_HEIGHT)


func _place() -> void:
	var bar := _bar_rect()
	var count := _marks.size()
	for index in count:
		var mark := _marks[index]
		var x := bar.position.x + bar.size.x * float(index + 1) / float(count)
		var chest := mark["chest"] as Control
		chest.size = Vector2(CHEST, CHEST)
		chest.position = Vector2(x - CHEST * 0.5, 0.0)
		var label := mark["label"] as Label
		label.size = Vector2(140, LABEL_HEIGHT)
		label.position = Vector2(x - 70.0, CHEST - 2.0)
		var under := mark["under"] as Control
		var below := CHEST + (0.0 if _compact else LABEL_HEIGHT)
		if under is Button:
			under.size = BUTTON
			under.position = Vector2(x - BUTTON.x * 0.5, below)
		elif under != null:
			under.size = Vector2(30, 30)
			under.position = Vector2(x - 15.0, CHEST + LABEL_HEIGHT + 2.0)


func _draw() -> void:
	var bar := _bar_rect()
	draw_style_box(Ui.box(BACK, BACK, BAR_HEIGHT * 0.5, 0.0), bar)
	if _ratio > 0.0:
		var fill := Rect2(bar.position, Vector2(maxf(bar.size.x * _ratio, BAR_HEIGHT), bar.size.y))
		draw_style_box(Ui.box(FILL, FILL, BAR_HEIGHT * 0.5, 0.0), fill)
