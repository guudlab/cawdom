extends Node
## Önizleme aracı (oyuna girmez): Kuzgun Kapışı siperlerinin gerçek maçta
## görünüşü. Yerel oyuncuyu merkezdeki yıkık duvarın önüne yürütür, oku duvara
## doğru nişanlatır (şerit duvarda kırmızı biter), bir rakibi duvarın arkasına,
## bir rakibi çalının içine yürütür. Önce çalıdaki rakip gizliyken, sonra yerel
## oyuncu yanına gidip onu görünce görüntü alır.
##   xvfb-run godot --path game --resolution 1560x720 -s tools/cover_preview_run.gd -- \
##       --solo --touch --showdown --hero=1 --out=/tmp/cover

## Sabit girdi: bir noktaya yürür, istenirse nişan göstergesini açık tutar.
class Walker extends InputSource:
	var avatar: Player
	var goal: Vector3
	var aim: Vector2 = Vector2.ZERO

	func get_movement() -> Vector2:
		if avatar == null:
			return Vector2.ZERO
		var to := Vector2(goal.x - avatar.position.x, goal.z - avatar.position.z)
		if to.length() < 0.15:
			return Vector2.ZERO
		var steered := ArenaMap.steer(avatar.position, Vector3(to.x, 0.0, to.y), Balance.PLAYER_RADIUS)
		return Vector2(steered.x, steered.z) * minf(1.0, to.length() * 2.0)

	func preview_kind() -> int:
		return Preview.ATTACK if aim != Vector2.ZERO else Preview.NONE

	func preview_aim() -> Vector2:
		return aim

var _elapsed: float = 0.0
var _stage: int = 0
var _out: String = "/tmp/cover"
var _me: Walker
var _hider: Walker
## Önizlemede kimse düşmesin: canlar her tick'te dolar (kamp canavarları ve alan).
var _keep_alive: Array[Player] = []


func _ready() -> void:
	NetworkTime.before_tick.connect(func(_delta: float, _tick: int) -> void:
		for avatar in _keep_alive:
			if is_instance_valid(avatar):
				avatar.health = avatar.max_health()
		# Kamp canavarları görüntüye girip oyuncuları itmesin.
		if not _keep_alive.is_empty():
			for node in get_tree().get_nodes_in_group(&"enemies"):
				if node is AiEnemy and (node as AiEnemy).health > 0:
					(node as AiEnemy).health = 0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)


func _process(delta: float) -> void:
	_elapsed += delta
	if _stage == 0 and _elapsed > 8.0:
		_stage = 1
		_take_control()
	elif _stage == 1 and _elapsed > 22.0:
		_stage = 2
		_capture("1-siper-nisan-ve-cali.png")
	elif _stage == 2 and _elapsed > 23.0:
		# Yerel oyuncu çalının yanına gider: içindeki rakip görünür olur.
		_stage = 3
		_me.aim = Vector2.ZERO
		_me.goal = Vector3(-7.2, 0.0, 8.6)
	elif _stage == 3 and _elapsed > 28.0:
		_stage = 4
		_capture("2-cali-yakininda-gorunur.png")
	elif _stage == 4 and _elapsed > 29.0:
		# Yerel oyuncu çalıya girer: kendini yarı saydam görür.
		_stage = 5
		_me.goal = Vector3(-9.6, 0.0, 10.6)
	elif _stage == 5 and _elapsed > 33.0:
		_stage = 6
		await _capture("3-calida-saklanan-oyuncu.png")
		get_tree().quit()


func _take_control() -> void:
	var others: Array[Player] = []
	var me: Player = null
	for node in get_tree().root.find_children("*", "Player", true, false):
		var avatar := node as Player
		if avatar == null or avatar.peer_id == 0:
			continue
		if avatar.is_local():
			me = avatar
		else:
			others.append(avatar)
	if me == null:
		push_error("[siper] yerel oyuncu yok")
		get_tree().quit()
		return
	# Okçu: düz atışın şeridi gösterilsin (kahraman kilidi önizlemede aşılır).
	me.set_profile(1, me.display_name)
	_me = Walker.new()
	_me.avatar = me
	_me.goal = Vector3(-2.6, 0.0, 9.0)
	# Merkezdeki yıkık duvara doğru nişan (şerit duvarda kırmızı biter).
	_me.aim = Vector2(-1.9, -3.1).normalized()
	me.input.source = _me
	_keep_alive.append(me)
	_keep_alive.append_array(others)
	# En yakındakiler yürüsün: ilki duvarın arkasına, ikincisi çalıya.
	var spots: Array[Vector3] = [Vector3(-6.6, 0.0, 2.6), Vector3(-9.3, 0.0, 10.2)]
	others.sort_custom(func(a: Player, b: Player) -> bool:
		return a.position.distance_to(spots[1]) < b.position.distance_to(spots[1]))
	var hider_player := others.pop_front() as Player
	others.sort_custom(func(a: Player, b: Player) -> bool:
		return a.position.distance_to(spots[0]) < b.position.distance_to(spots[0]))
	others.insert(1, hider_player)
	for i in others.size():
		var walker := Walker.new()
		walker.avatar = others[i]
		# İlki duvarın arkasına, ikincisi çalıya; diğerleri uzakta bekler.
		walker.goal = spots[i] if i < 2 \
			else others[i].position.normalized() * 26.0
		others[i].input.source = walker
		if i == 1:
			_hider = walker


func _capture(file: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := _out + "/" + file
	var cam := get_viewport().get_camera_3d()
	print("[siper] ben=", _me.avatar.position, " saklanan=", _hider.avatar.position, " kamera=", cam.global_position,
		" bakış=", -cam.global_basis.z, " kesilme=", ArenaMap.cover_distance(_me.avatar.position,
			Vector3(_me.aim.x, 0, _me.aim.y), 12.0) if _me.aim != Vector2.ZERO else -1.0)
	get_tree().root.get_texture().get_image().save_png(path)
	print("[siper] ", path)
