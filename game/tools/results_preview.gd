extends SceneTree
## Geliştirme aracı: av sonucu ekranını örnek verilerle açar ve ekran görüntüsü
## alır. Oyunu oynamadan sonuç ekranının görünüşünü kontrol etmek içindir;
## dışa aktarılan oyuna girmez (bkz. export_presets.cfg exclude_filter).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/results_preview.gd -- \
##       --case=win --shot=/tmp/sonuc.png
##
## --case=win      Boss yenildi: 2 oyuncu, seviye atladı, taç parçası, destansı eşya, sonraki bölüm.
## --case=plain    Bosssuz zafer: 3 oyuncu, seviye atlamadı, eşya yok.
## --case=loss     Yenilgi: 4 oyuncu, az ödül.
## --case=hard    Kaan'ın iPhone'daki durumu: Zor kademe ilk kez bitti (uzun bilgi
##                 satırı), 4 ödül kartı, uzun adlı sonraki bölüm.
## --case=feather  Bölüm 4'ün bossu ilk kez yenildi: Taç Tüyü ve Gak'ın zafer kartı
##                 (--at=3.5 ile tüy ekranı görünür).
## --safe-area=L,T,R,B  Çentikli telefon taklidi (bkz. capture.gd).
## --at=<sn>       Görüntünün alınacağı an (gösteri animasyonları için; varsayılan 2.5).

var _case: String = "win"
var _shot: String = "results.png"
var _at: float = 2.5
var _elapsed: float = 0.0
## Türsüz: autoload'lar (Sfx vb.) bu betik derlenirken henüz yok.
var _screen: Control
var _done: bool = false
var _safe: Vector4 = Vector4.ZERO


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.substr(7)
		elif arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--safe-area="):
			var parts := arg.substr(12).split(",")
			if parts.size() == 4:
				_safe = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
		elif arg.begins_with("--at="):
			_at = float(arg.substr(5))
	_screen = (load("res://ui/results/results_screen.gd") as GDScript).new()
	root.add_child(_screen)
	_show.call_deferred()


func _show() -> void:
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
		_screen.apply_safe_area()
	var rows: Array[Dictionary] = []
	var summary := {"victory": _case != "loss", "stars": 3 if _case in ["win", "hard"] else (2 if _case == "plain" else 0),
		"ticks": 56 * 30, "rows": rows}
	var people: Array = [["Kaan", 0, 1038, 0, 175], ["Yoldaş", 1, 1292, 1, 36]]
	if _case == "hard":
		people[0][0] = "Şövalye Kaan"
	if _case == "plain":
		people.append(["Mehmet", 2, 640, 2, 210])
	elif _case == "loss":
		people = [["Kaan", 0, 420, 1, 380], ["Yoldaş", 1, 510, 0, 290],
			["Ayşegül Karaca", 2, 300, 3, 410], ["Deniz", 0, 380, 0, 330]]
	for i in people.size():
		var p: Array = people[i]
		rows.append({"slot": i, "name": p[0], "hero": p[1], "damage": p[2], "revives": p[3], "taken": p[4]})
	_screen.show_summary(summary, 0)
	if _case == "hard":
		# Önizlemede av yok (HuntDirector.current boş); bilgi satırı elle yazılır.
		_screen._info.text = "Çürük Koru  ·  Bölüm 6  ·  Zor    •    Süre 01:11"
	var reward := {"gold": 120, "xp": 250, "level_known": true, "level_before": 4, "level": 5,
		"level_xp": 80, "level_xp_needed": 400, "persisted": true,
		"materials": {"diken_lifi": 3, "bogurtlen_taci_parcasi": 1},
		"boss_chest": true, "boss_chests_today": 2, "boss_chests_limit": 3,
		"item": {"template": "tilsim_tuy", "rarity": "epic", "perks": ["kanat_kalkani"]}}
	if _case == "plain":
		reward = {"gold": 60, "xp": 140, "level_known": true, "level_before": 5, "level": 5,
			"level_xp": 220, "level_xp_needed": 400, "persisted": true,
			"materials": {"diken_lifi": 2, "yosun_kabugu": 1}, "boss_chest": false}
	elif _case == "loss":
		reward = {"gold": 15, "xp": 40, "level_known": true, "level_before": 5, "level": 5,
			"level_xp": 260, "level_xp_needed": 400, "persisted": true,
			"materials": {"diken_lifi": 1}, "boss_chest": false}
	if _case == "feather":
		reward["feather"] = 3
	if _case == "hard":
		reward["tier"] = 1
		reward["tier_cleared"] = "Zor"
	_screen.set_reward(reward)
	if _case == "win":
		_screen.set_next_chapter("Sisli Bataklık")
	elif _case == "hard":
		_screen.set_next_chapter("Göktaşı Krateri")
	_screen.set_ready_state(0, rows.size(), 12, false)


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed >= _at:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		print("[results_preview] kaydedildi: ", _shot)
		quit()
	return false
