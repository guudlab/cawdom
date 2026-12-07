class_name BoonBook
extends RefCounted
## Lütuf Defteri: bu cihazda bulunan Lütuf Evrimleri (bkz. BoonRules). Bir
## evrim ilk kez alınınca deftere yazılır; seçim ekranının altındaki şerit
## bulunanları resmiyle, bulunmayanları "?" ile gösterir.
##
## PLACEHOLDER (TEST MODU): defter TestSave'de ("boon_book") durur. Test kaydı
## kapalıyken (backend'e bağlı) yalnızca uygulama açıkken bellekte tutulur;
## Nakama'ya taşınınca orada saklanacak.

static var _memory: Array[String] = []


## Bulunan evrimler (tablo sırasıyla).
static func discovered() -> Array[String]:
	var saved: Array = TestSave.shared().data.get("boon_book", []) if TestSave.enabled() else _memory
	var result: Array[String] = []
	for id in BoonRules.evolution_ids():
		if saved.has(id):
			result.append(id)
	return result


## Evrimi deftere yazar. Döner: yeni bulundu mu.
static func record(id: String) -> bool:
	if not BoonRules.is_evolution(id):
		return false
	if TestSave.enabled():
		return TestSave.shared().record_evolution(id)
	if _memory.has(id):
		return false
	_memory.append(id)
	return true


## Defter yuvası: bulunduysa krem daire içinde evrimin resmi (altın kenar),
## değilse mor daire içinde "?".
static func slot(id: String, found: bool, size: float) -> Control:
	var holder := PanelContainer.new()
	holder.name = "Book_" + id
	holder.custom_minimum_size = Vector2.ONE * size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.tooltip_text = BoonRules.display_name(id) if found else "?"
	var style := Ui.box(Color("fff3c9") if found else Color("d9d0f0"),
			Ui.GOLD if found else Color("8a7cb0"), size * 0.5, 4.0 if found else 3.0)
	holder.add_theme_stylebox_override("panel", style)
	if found:
		var picture := TextureRect.new()
		picture.texture = ItemIcons.named(BoonRules.icon(id))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * (size - 14.0)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pad := MarginContainer.new()
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["left", "top", "right", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, 7)
		pad.add_child(picture)
		holder.add_child(pad)
	else:
		var mark := Ui.text("?", int(size * 0.5), Color("7a6a9a"), true)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(mark)
	return holder
