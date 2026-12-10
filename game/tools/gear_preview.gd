extends SceneTree
## Geliştirme aracı: ekipman sayfasını örnek bir kayıtla açar ve ekran
## görüntüsü alır. Oyunu oynamadan pencerenin görünüşünü kontrol etmek içindir;
## dışa aktarılan oyuna girmez (bkz. export_presets.cfg exclude_filter).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/gear_preview.gd -- \
##       --hero=0 --select=u3 --shot=/tmp/ekipman.png
##
## --hero=N        Kahraman (0 şövalye, 1 okçu, 2 büyücü).
## --select=<uid>  Seçili eşya (ayrıntı paneli onu gösterir).
## --filter=<yuva> Çanta süzgeci: all, weapon, armor, charm.
## --empty         Boş çanta (yeni oyuncu).
## --tab=N         Sekme: 0 Kuşan, 1 Yetenek, 2 Üret.
## --safe-area=L,T,R,B  Çentikli telefon taklidi (bkz. capture.gd).

var _shot: String = "ekipman.png"
var _hero: int = 0
var _select: String = ""
var _filter: String = ""
var _empty: bool = false
var _tab: int = 0
var _elapsed: float = 0.0
var _done: bool = false
var _safe: Vector4 = Vector4.ZERO
## Türsüz: autoload'lar bu betik derlenirken henüz yok.
var _modal: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--hero="):
			_hero = int(arg.substr(7))
		elif arg.begins_with("--select="):
			_select = arg.substr(9)
		elif arg.begins_with("--filter="):
			_filter = arg.substr(9)
		elif arg == "--empty":
			_empty = true
		elif arg.begins_with("--tab="):
			_tab = int(arg.substr(6))
		elif arg.begins_with("--safe-area="):
			var parts := arg.substr(12).split(",")
			if parts.size() == 4:
				_safe = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	var backdrop := ColorRect.new()
	backdrop.color = Color("3d6b8c")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	_modal = (load("res://ui/lobby/gear_page.gd") as GDScript).new()
	root.add_child(_modal)
	_show.call_deferred()


func _show() -> void:
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
	root.get_node("/root/Backend").set("gold", 1250)
	var progress := sample_progress(_empty)
	if _select != "":
		_modal.set("_selected", _select)
	if _filter != "" and _modal.has_method("set_filter"):
		_modal.call("set_filter", _filter)
	_modal.call("show_progress", progress, _hero)
	_modal.call("open")
	_modal.call("select_tab", _tab)


static func sample_progress(empty: bool) -> Dictionary:
	var inventory: Array = []
	if not empty:
		inventory = [
			{"uid": "u1", "template": "kilic_diken", "rarity": "rare", "level": 4, "perks": ["dev_avcisi"]},
			{"uid": "u2", "template": "zirh_kabuk", "rarity": "epic", "level": 7, "perks": ["kacis_kalkani"]},
			{"uid": "u3", "template": "tilsim_tuy", "rarity": "legendary", "level": 2,
				"perks": ["kanat_kalkani", "hizli_el"]},
			{"uid": "u4", "template": "kilic_diken", "rarity": "common", "level": 1, "perks": []},
			{"uid": "u5", "template": "zirh_kabuk", "rarity": "common", "level": 3, "perks": []},
			{"uid": "u6", "template": "yay_yosun", "rarity": "rare", "level": 2, "perks": ["kor_vurus"]},
			{"uid": "u7", "template": "asa_kor", "rarity": "epic", "level": 5, "perks": ["kor_vurus"]},
		]
		for extra: Array in [["balta_bataklik", "epic", 3, ["kor_vurus"]], ["kilic_dev", "rare", 1, ["buz_dokunusu"]],
				["zirh_demir", "rare", 5, ["son_direnis"]], ["zirh_kara", "legendary", 1, ["dayaniklilik", "son_direnis"]],
				["yuzuk_ay", "rare", 2, ["avci_sezgisi"]], ["kolye_kalp", "common", 6, []],
				["tilsim_kar", "epic", 1, ["hizli_el"]], ["yay_altin", "legendary", 4, ["dev_avcisi", "buz_dokunusu"]],
				["kitap_ayaz", "rare", 3, ["buz_dokunusu"]], ["ok_ayaz", "epic", 2, ["kor_vurus"]], ["zirh_altin", "common", 2, []]]:
			inventory.append({"uid": "x_" + str(extra[0]), "template": extra[0], "rarity": extra[1],
				"level": extra[2], "perks": extra[3]})
	return {
		"inventory": inventory,
		"equipped": {} if empty else {"hero_knight": {"weapon": "u1", "armor": "u2", "charm": "u3"},
			"hero_archer": {"weapon": "u6"}, "hero_mage": {"weapon": "u7"}},
		"materials": {"diken_lifi": 34, "yosun_kabugu": 12, "bogurtlen_taci_parcasi": 3},
		"heroes": {"hero_knight": {"xp": 2400}, "hero_archer": {"xp": 300}, "hero_mage": {"xp": 900}},
	}


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed >= 1.2:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		for part: String in ["Hero", "Bag", "Detail", "Slots", "Stats"]:
			var node := _modal.find_child(part, true, false) as Control
			if node != null:
				print("[gear_preview] %s: %s" % [part, node.get_combined_minimum_size()])
		print("[gear_preview] kaydedildi: ", _shot)
		quit()
	return false
