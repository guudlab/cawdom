extends SceneTree
## Geliştirme aracı: oyunu açar ve istenen anlarda ekran görüntüsü kaydeder.
## Görsel değişiklikleri telefona yüklemeden kontrol etmek içindir; dışa
## aktarılan oyuna girmez.
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/capture.gd -- \
##       --solo --touch --hunt-bot --shots=4,9 --shot-dir=/tmp/shots
##
## Ek argümanlar:
##   --intro                Açılış animasyonunu (stüdyo logosu) atlama.
##   --first-launch         İlk açılış akışını (giriş, takma ad) göster.
##   --shots=4,9            Bu saniyelerde görüntü al (dosya: shot_<saniye>.png).
##   --shot-dir=<klasör>    Görüntülerin yazılacağı klasör.
##   --do=<sn>:press:<yol>  O saniyede, yolu verilen düğmeye basılmış gibi yap.
##   --do=<sn>:call:<yol>:<metot>   O saniyede düğümün metodunu çağır.
##   <yol> tam düğüm yolu ya da yalnızca düğümün adı olabilir (ör. PlayButton);
##   "FirstLaunch/Nickname" gibi adlar sırayla iç içe aranır.
##   --fake-keyboard=0.55   Yazı kutusu odaktayken ekranın bu oranında sahte
##                          ekran klavyesi varmış gibi davran (UiModal).
## Çentikli bir telefonu taklit etmek için oyunun `--safe-area=sol,üst,sağ,alt`
## argümanı da verilebilir (tuval pikseli; iPhone'da yatayda yaklaşık 108,0,108,38).
## Son görüntüden yarım saniye sonra kapanır.

var _shots: Array[float] = []
var _actions: Array[Dictionary] = []
var _dir: String = "."
var _elapsed: float = 0.0
var _busy: bool = false


func _initialize() -> void:
	var show_intro := false
	var show_first_launch := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			for part in arg.substr(8).split(",", false):
				_shots.append(float(part))
		elif arg.begins_with("--shot-dir="):
			_dir = arg.substr(11)
		elif arg.begins_with("--do="):
			var parts := arg.substr(5).split(":", false, 3)
			if parts.size() >= 3:
				_actions.append({"at": float(parts[0]), "kind": parts[1], "path": parts[2],
					"method": parts[3] if parts.size() > 3 else ""})
		elif arg == "--intro":
			show_intro = true
		elif arg == "--first-launch":
			show_first_launch = true
	_shots.sort()
	# Açılış animasyonu (stüdyo logosu) olağan çekimlerde lobiyi örtmesin.
	# (Ad yerine yükleme: bu betik derlenirken autoload'lar henüz tanımlı değildir.)
	(load("res://ui/studio_intro.gd") as Script).set("skip", not show_intro)
	# İlk açılış (giriş, takma ad) da yalnızca istenince: --first-launch.
	(load("res://ui/onboarding/first_launch.gd") as Script).set("skip", not show_first_launch)
	# Giriş takvimi kendiliğinden açılmasın (yalnızca --calendar-popup ile).
	(load("res://ui/lobby/lobby_screen.gd") as Script).set("auto_calendar", OS.get_cmdline_user_args().has("--calendar-popup"))
	if show_first_launch:
		(load("res://backend/account.gd") as Script).set("force_onboarding", 1)
	DirAccess.make_dir_recursive_absolute(_dir)
	# Sahne hemen eklenir: oturum açılış olayları ilk karede yayılır ve sahnenin
	# o sırada hazır olması gerekir (oyunun normal açılışındaki sıra).
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene


func _process(delta: float) -> bool:
	_elapsed += delta
	for action in _actions:
		if not action.get("done", false) and _elapsed >= (action["at"] as float):
			action["done"] = true
			_run(action)
	if not _busy and not _shots.is_empty() and _elapsed >= _shots[0]:
		_take(_shots.pop_front())
	return false


func _run(action: Dictionary) -> void:
	var path := action["path"] as String
	var node := root.get_node_or_null(NodePath(path))
	if node == null:
		# Arayüz kodla kurulduğu için ara düğümlerin adı belli değildir; yol
		# bulunamazsa düğüm adıyla aranır (ör. "MenuButton").
		node = root.find_child(path, true, false)
	if node == null and path.contains("/"):
		# "FirstLaunch/Nickname": her parça bir öncekinin içinde adıyla aranır
		# (aynı adlı düğümler farklı pencerelerde olduğunda).
		node = root
		for part in path.split("/", false):
			node = node.find_child(part, true, false) if node != null else null
	if node == null:
		push_warning("[capture] düğüm bulunamadı: %s" % path)
		return
	match action["kind"]:
		"press":
			node.emit_signal(&"pressed")
		"call":
			node.call(action["method"])


func _take(at: float) -> void:
	_busy = true
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "%s/shot_%s.png" % [_dir, str(at).replace(".", "_")]
	image.save_png(path)
	print("[capture] ", path)
	_busy = false
	if _shots.is_empty():
		await create_timer(0.5).timeout
		quit()
