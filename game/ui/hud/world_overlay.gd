class_name WorldOverlay
extends Control
## Sahnedeki karakterlerin üstüne çizilen 2B katman: oyuncu adları ve can
## barları, düşman can barları, uçuşan hasar sayıları, boss'un hazırladığı
## saldırının adı ve "kaldırılıyor" göstergesi.
##
## Her şey tek bir tuvalde, her karede yeniden çizilir (düğüm oluşturulmaz).
## Yalnızca görseldir: eşitlenen durumu okur, hiçbir şeyi değiştirmez.

const NUMBER_SECONDS: float = 0.85
const MAX_NUMBERS: int = 24

var roster: PlayerRoster

var _numbers: Array[Dictionary] = []
var _back: StyleBoxFlat = StyleBoxFlat.new()
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _plate: StyleBoxFlat = Ui.box(Color(Ui.NIGHT, 0.84), Ui.MINT, 20.0, 3.0)
var _seed: int = 0
## Kuzgun Kapışı: göstergelerin hasar izi (örnek kimliği -> {"trail", "hold"}).
var _trails: Dictionary = {}
## İz, hasardan bu kadar sonra erimeye başlar (sn) ve saniyede çubuğun bu oranı kadar erir.
const TRAIL_HOLD: float = 0.35
const TRAIL_SPEED: float = 0.9


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.anti_aliasing = true
	_fill.anti_aliasing = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for number in _numbers:
		number["age"] = (number["age"] as float) + delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return (n["age"] as float) < NUMBER_SECONDS)
	_age_trails(delta)
	queue_redraw()


## Can azalmalarını uçuşan sayıya çevirmek için olayları dinler.
func listen(watch: CombatWatch) -> void:
	watch.enemy_damaged.connect(_on_enemy_damaged)
	watch.player_damaged.connect(_on_player_damaged)


func _on_enemy_damaged(enemy: Enemy, amount: int) -> void:
	if not is_visible_in_tree():
		return
	# Yetenek vuruşu (büyük hasar) altın ve iri yazılır.
	var strong := amount >= Balance.SKILL_DAMAGE
	_add_number(enemy.global_position + Vector3(0.0, enemy.radius() * 2.4, 0.0),
		str(amount), Ui.GOLD if strong else Ui.CREAM, 62 if strong else 46)


func _on_player_damaged(player: Player, amount: int) -> void:
	if not is_visible_in_tree():
		return
	_add_number(player.global_position + Vector3(0.0, 2.0, 0.0), "-%d" % amount, Ui.RED, 42)


func _add_number(at: Vector3, content: String, color: Color, font_size: int) -> void:
	_seed += 1
	if _numbers.size() >= MAX_NUMBERS:
		_numbers.pop_front()
	_numbers.append({
		"at": at, "text": content, "color": color, "size": font_size, "age": 0.0,
		# Üst üste binmesinler diye her sayı biraz farklı yöne süzülür.
		"drift": Vector2(sin(float(_seed) * 2.4) * 34.0, 0.0),
		"tilt": sin(float(_seed) * 1.7) * 0.12,
	})


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_draw_enemies(camera)
	_draw_rule_plates(camera)
	if ShowdownDirector.is_on():
		_draw_showdown(camera)
	else:
		_draw_players(camera)
	_draw_numbers(camera)


func _draw_enemies(camera: Camera3D) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_targetable() or enemy is ShowdownCrate or enemy is RuleNest:
			continue
		var boss := enemy as BossEnemy
		if boss != null:
			# Boss'un can barı ekranın üstündedir; burada yalnızca hazırladığı
			# saldırının adı ve kalan süresi gösterilir.
			if boss.state == EnemyBrain.State.WINDUP:
				_draw_boss_attack(camera, boss)
			continue
		var height := enemy.radius() * 3.3
		if enemy is TrainingDummy:
			height = 2.2
		var at := _project(camera, enemy.global_position + Vector3(0.0, height, 0.0))
		if at == Vector2.INF:
			continue
		var width := 84.0
		var ratio := float(enemy.health) / float(maxi(enemy.max_health(), 1))
		_bar(Rect2(at.x - width * 0.5, at.y - 6.0, width, 12.0), ratio, Ui.LIME)


## Bölüm kuralının nesneleri (yuva, totem): sandıkla aynı sayılı gösterge,
## üstünde adı (bkz. ChapterRuleDirector.plates).
func _draw_rule_plates(camera: Camera3D) -> void:
	var rules := ChapterRuleDirector.current
	if rules == null:
		return
	var limit := size.x - 12.0
	for plate: Dictionary in rules.plates():
		var at := _project(camera, plate["at"])
		if at == Vector2.INF:
			continue
		at.x = clampf(at.x, 12.0 + HpPlate.CRATE_WIDTH * 0.5, limit - HpPlate.CRATE_WIDTH * 0.5)
		if _under_corner_hud(at):
			continue
		var hp: int = plate["hp"]
		HpPlate.draw_crate(self, at, hp, plate["max"], _trail_of(plate["key"], hp))
		_text(plate["name"], at + Vector2(0.0, -HpPlate.CRATE_HEIGHT - 12.0), 20, Color("ffe9b0"), false,
			Color(Ui.NIGHT, 0.9), 6)
	for tag: Dictionary in rules.tags():
		var at := _project(camera, tag["at"])
		if at == Vector2.INF or _under_corner_hud(at):
			continue
		_text(tag["text"], at, 17, tag["color"], false, Color(Ui.NIGHT, 0.9), 6)


func _draw_boss_attack(camera: Camera3D, boss: BossEnemy) -> void:
	var strike := boss.stats()
	var center := boss.global_position
	if strike.shape == EnemyStats.Shape.CIRCLE:
		center = boss.aim_point
	else:
		center += Vector3(boss.facing.x, 0.0, boss.facing.z) * strike.strike_range * 0.6
	var at := _project(camera, center)
	if at == Vector2.INF:
		return
	_text(boss.attack_name(), at + Vector2(0.0, -8.0), 31, Ui.CREAM, true, Color("7a1810"), 10)
	_bar(Rect2(at.x - 88.0, at.y + 8.0, 176.0, 13.0), boss.windup_progress(), Ui.RED)


func _draw_players(camera: Camera3D) -> void:
	for node in get_tree().get_nodes_in_group(&"players"):
		var avatar := node as Player
		if avatar == null or avatar.peer_id == 0:
			continue
		if avatar.bush_view == Player.BushView.HIDDEN:
			continue
		var at := _project(camera, avatar.global_position + Vector3(0.0, 2.05, 0.0))
		if at == Vector2.INF:
			continue
		var color := Ui.player_color(avatar.slot)
		if avatar.is_downed():
			_draw_downed(avatar, at)
			continue
		_text("%s · Sv %d" % [avatar.shown_name(), avatar.level], at + Vector2(0.0, -12.0), 21, Ui.CREAM, false, Ui.NIGHT, 7)
		var ratio := float(avatar.health) / float(avatar.max_health())
		_bar(Rect2(at.x - 50.0, at.y - 6.0, 100.0, 13.0), ratio, color)


## Kuzgun Kapışı: sandık ve oyuncuların üstünde sayılı can göstergesi (bkz. HpPlate).
## Rakiplerinki önce, seninki en son (üstte) çizilir.
func _draw_showdown(camera: Camera3D) -> void:
	var limit := size.x - 12.0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var crate := node as ShowdownCrate
		if crate == null or not crate.is_targetable():
			continue
		var at := _project(camera, crate.global_position + Vector3(0.0, 1.55, 0.0))
		if at == Vector2.INF:
			continue
		at.x = clampf(at.x, 12.0 + HpPlate.CRATE_WIDTH * 0.5, limit - HpPlate.CRATE_WIDTH * 0.5)
		if _under_corner_hud(at):
			continue
		HpPlate.draw_crate(self, at, crate.health, crate.max_health(), _trail_of(crate, crate.health))
	var mine: Player = null
	for node in get_tree().get_nodes_in_group(&"players"):
		var avatar := node as Player
		if avatar == null or avatar.peer_id == 0 or avatar.is_downed():
			continue
		if avatar.is_local():
			mine = avatar
			continue
		if avatar.bush_view == Player.BushView.HIDDEN:
			continue
		_draw_player_plate(camera, avatar, false)
	if mine != null:
		_draw_player_plate(camera, mine, true)


func _draw_player_plate(camera: Camera3D, avatar: Player, mine: bool) -> void:
	var at := _project(camera, avatar.global_position + Vector3(0.0, 2.05, 0.0))
	if at == Vector2.INF:
		return
	at.x = clampf(at.x, 40.0 + HpPlate.PLAYER_WIDTH * 0.5, size.x - 12.0 - HpPlate.PLAYER_WIDTH * 0.5)
	if not mine and _under_corner_hud(at):
		return
	HpPlate.draw_player(self, at, "%s · Sv %d" % [avatar.shown_name(), avatar.level], avatar.health,
		avatar.max_health(), _trail_of(avatar, avatar.health), mine, avatar.power_feathers)


## Üst köşelerdeki HUD (profil kartı, altın + duraklat) altına düşen gösterge
## çizilmez: üst üste binip ikisini de okunmaz yapmasın.
func _under_corner_hud(at: Vector2) -> bool:
	if at.y > 135.0:
		return false
	return at.x < 420.0 or at.x > size.x - 300.0


## Göstergenin hasar izi: can azalınca iz bir an eski yerinde kalır, sonra erir.
func _trail_of(node: Node, health: int) -> int:
	var key := node.get_instance_id()
	var entry: Dictionary = _trails.get(key, {})
	if entry.is_empty() or health > float(entry["trail"]):
		entry = {"trail": float(health), "hold": 0.0, "max": float(maxi(health, 1)), "hp": health}
	elif health < int(entry["hp"]):
		entry["hold"] = TRAIL_HOLD
	entry["hp"] = health
	entry["max"] = maxf(float(entry["max"]), float(health))
	_trails[key] = entry
	return roundi(float(entry["trail"]))


func _age_trails(delta: float) -> void:
	for key: int in _trails.keys():
		var entry: Dictionary = _trails[key]
		if float(entry["hold"]) > 0.0:
			entry["hold"] = float(entry["hold"]) - delta
			continue
		entry["trail"] = move_toward(float(entry["trail"]), float(entry["hp"]),
			float(entry["max"]) * TRAIL_SPEED * delta)


## Yere düşen oyuncu: adı, durumu ve kaldırma ilerlemesi küçük bir plakada.
func _draw_downed(avatar: Player, at: Vector2) -> void:
	var reviving := avatar.revive_progress > 0
	var line := "%s kaldırılıyor" % avatar.shown_name() if reviving \
			else "%s yerde! Yanına gel" % avatar.shown_name()
	if DuelDirector.is_on():
		# Düelloda kaldırma yok: yerdeki oyuncu birazdan kendi tarafında doğar.
		reviving = false
		line = "%s yerde" % avatar.shown_name()
	var font := Ui.FONT_BODY
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 36.0
	var rect := Rect2(at.x - width * 0.5, at.y - 46.0, width, 54.0 if reviving else 38.0)
	draw_style_box(_plate, rect)
	_text(line, Vector2(at.x, rect.position.y + 19.0), 21, Ui.CREAM, false, Color.TRANSPARENT, 0)
	if reviving:
		var ratio := float(avatar.revive_progress) / float(Balance.PLAYER_REVIVE_TICKS)
		UiBar.draw_bar(self, Rect2(rect.position.x + 16.0, rect.position.y + 34.0, width - 32.0, 11.0),
			ratio, Ui.MINT, Color(Ui.CREAM, 0.2), 0.0, _back, _fill)


func _draw_numbers(camera: Camera3D) -> void:
	for number in _numbers:
		var at := _project(camera, number["at"])
		if at == Vector2.INF:
			continue
		var t := (number["age"] as float) / NUMBER_SECONDS
		# Önce hızla büyür, sonra yukarı süzülerek solar.
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - t * 6.0)
		var alpha := 1.0 - smoothstep(0.6, 1.0, t)
		var offset := (number["drift"] as Vector2) * t + Vector2(0.0, -70.0 * (1.0 - (1.0 - t) * (1.0 - t)))
		var color := number["color"] as Color
		draw_set_transform(at + offset, number["tilt"], Vector2.ONE * pop)
		_text(number["text"], Vector2.ZERO, number["size"], Color(color, alpha), true,
			Color(Ui.NIGHT, alpha), 10)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Dünya noktasını ekrana çevirir; kameranın arkasındaysa Vector2.INF döner.
func _project(camera: Camera3D, at: Vector3) -> Vector2:
	if camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at)


## Koyu çerçeveli can barı.
func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	UiBar.draw_bar(self, rect, ratio, color, Ui.NIGHT, 2.5, _back, _fill)


## Ortalanmış metin (`at` metnin orta noktasıdır).
func _text(
	content: String,
	at: Vector2,
	font_size: int,
	color: Color,
	display: bool,
	outline_color: Color,
	outline_size: int
) -> void:
	var font := Ui.font(display)
	var width := 600.0
	var baseline := at.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var origin := Vector2(at.x - width * 0.5, baseline)
	if outline_size > 0:
		draw_string_outline(font, origin, content, HORIZONTAL_ALIGNMENT_CENTER, width, font_size,
			outline_size, outline_color)
	draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
