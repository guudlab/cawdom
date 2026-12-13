class_name TutorialCoach
extends Control
## İlk av öğreticisi: adım adım koşmayı, saldırmayı, ultiyi ve canavarın
## vuruşundan atılarak kaçmayı anlatır, sonra canavarları salar. Her adım oyuncu o şeyi yapınca geçer
## (yerel oyuncunun eşitlenen durumuna bakılır: konum, son saldırı, atılma ve
## yetenek tick'i). Avı bekletmez ve sunucuya hiçbir şey göndermez.
##
## Yalnızca ilk bölümde, Normal kademede, kulede ve düelloda değilken ve daha
## önce bitirilmediyse çıkar; son adım bir daha göstermez
## (LocalProfile.tutorial_done). `--tutorial` argümanı her seferinde gösterir
## (ekran görüntüsü ve deneme için).

## Adımlar: ekranın üstünde tek satır, vurgulu başlık ve vurgulanan düğme.
## Kaan 2026-12-10: öğretici yazısı yalnızca üstte, tek başlık olsun; "Atla"
## yok. Her adımda yalnızca `target` kontrolü çalışır (TouchControls.allowed),
## diğerleri kararır; oyuncu onu yapınca sıradaki adım gelir. Hedefi olmayan
## son adım her şeyi açar ve kendiliğinden kapanır.
## Kaan 2026-12-10: canavarlar hemen gelmesin; önce yürü, sonra saldır, sonra
## ulti. Eğitim Avı'nda ilk dalga "monsters" adımı başlayınca doğar
## (HuntDirector.request_tutorial_start). Yapay zekâ arkadaş kapalı olduğu için
## "düşen arkadaşı kaldır" adımı yok.
## Kaan 2026-12-13: hızlı atılma da öğretilsin (PR #136).
## Kaan 2026-12-13 (ikinci tur): adımlar oyunun kendisiyle öğretilsin. Önce
## yalnızca çubuk açık, biraz koşulur. Sonra önde tek bir canavar belirir;
## yanına gidip vurulur, ardından ulti ona denenir. Sonra canavar saldırıya
## hazırlanır, kırmızı uyarı alanı yarıda donar ve yalnızca ATIL (ve çubuk)
## açılır: oyuncu atılınca vuruş boşa iner. Canavar HuntDirector'da
## (TutorialStage); öğretici sürerken ölmez.
## `target` vurgulanan düğme, `allow` o adımda çalışan kontroller.
const STEPS: Array[Dictionary] = [
	{"id": "move", "title": "Sol alttaki çubukla koş!", "target": "stick", "allow": "stick"},
	{"id": "attack", "title": "Canavarın yanına git, SALDIR'a dokun!", "target": "attack", "allow": "stick,attack"},
	{"id": "skill", "title": "Harika! Şimdi ultini kullan!", "target": "skill", "allow": "stick,skill"},
	{"id": "dash", "title": "Canavar vurmak üzere! ATIL ile kaç!", "target": "dodge", "allow": "stick,dodge",
		"wait_title": "Dikkat! Canavar saldırıya hazırlanıyor..."},
	{"id": "monsters", "title": "Canavarlar geliyor! Hepsini yen!", "target": "", "allow": ""},
]
## Yürüme adımı bu kadar metre yürüyünce biter.
const MOVE_METERS: float = 7.0
## Son (bilgi) adımı bu kadar saniye sonra kendiliğinden kapanır.
const LAST_SECONDS: float = 4.0
## Başlık, üstteki dalga kartının altında durur (tuval pikseli).
const BANNER_TOP: float = 116.0
const TITLE_SIZE: int = 40
## Canavar donunca ekran bu kadar kararır (ağır çekim hissi).
const HOLD_SHADE: float = 0.28
## Saldırı adımında canavar yoksa (ör. `--tutorial` ile normal av) bu kadar
## saniye beklenir, sonra eski davranış: herhangi bir saldırı yeter.
const NO_ENEMY_SECONDS: float = 1.5

var touch_controls: TouchControls

var _step: int = -1
var _finished: bool = false
## Eğitim Avı'nın ilk dalgası için sunucuya istek gitti mi (bir kez gider).
var _start_sent: bool = false
var _start_position: Vector3 = Vector3.ZERO
var _marks: Dictionary = {}
var _time: float = 0.0
var _step_time: float = 0.0
var _banner: PanelContainer
var _title: Label
var _ring: Control
var _shade: ColorRect
## Atılma adımı: canavar dondu ve ATIL açıldı mı?
var _dash_open: bool = false
var _hunt: HuntDirector


func _init() -> void:
	name = "TutorialCoach"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_shade = ColorRect.new()
	_shade.name = "HoldShade"
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(Ui.NIGHT, 0.0)
	add_child(_shade)

	_ring = Control.new()
	_ring.name = "Highlight"
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)

	# Koyu, yarı saydam şerit; içinde altın renkli tek başlık.
	var style := Ui.padded(Ui.dark_box(30.0, 0.72), 30, 6, 30, 8)
	style.border_color = Color(Ui.GOLD_LIGHT, 0.9)
	style.set_border_width_all(3)
	_banner = Ui.panel(style)
	_banner.name = "Banner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var row := Ui.hbox(18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(row)
	_title = Ui.text("", TITLE_SIZE, Ui.GOLD_LIGHT, true)
	_title.name = "TutorialTitle"
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.drop_shadow(_title, 4)
	row.add_child(_title)


## Bu av için öğretici gösterilmeli mi?
static func wanted(hunt: HuntDirector) -> bool:
	if hunt == null or hunt.tower or DuelDirector.is_on():
		return false
	if OS.get_cmdline_user_args().has("--tutorial") or HuntChapters.tutorial:
		return true
	return not LocalProfile.tutorial_done and hunt.chapter == 0 and hunt.tier == DifficultyRules.NORMAL


## Her kare GameUi çağırır. `story_busy`: Gak'ın hikâye kartı ya da lütuf
## seçimi açık (öğretici o sırada gizlenir, sonra kaldığı adımdan sürer).
func update(delta: float, local: Player, hunt: HuntDirector, playing: bool, story_busy: bool) -> void:
	# Eğitim Avı canavarları öğreticiyi bekler: öğretici bittiyse ya da hiç
	# gösterilmeyecekse ilk dalgayı hemen başlat.
	if hunt == null or not hunt.waiting_for_tutorial():
		_start_sent = false
	elif not _start_sent and (_finished or _step >= STEPS.size() - 1):
		_start_sent = true
		hunt.request_tutorial_start()
	# 3-2-1 sırasında başlık gizli: önce sayım, sonra ilk adım.
	if _finished or local == null or not playing or not wanted(hunt) or story_busy \
			or HuntDirector.is_counting(NetworkTime.tick):
		visible = false
		_lock("")
		return
	_hunt = hunt
	if _step < 0:
		_begin(0, local)
	visible = true
	# Sayım ya da hikâye kartı kilidi açmış olabilir: her karede yeniden kilitle.
	_lock(_allow())
	_time += delta
	_step_time += delta
	var dash := str(STEPS[_step]["id"]) == "dash"
	if dash:
		_update_dash()
	# Canavar donunca ekran hafifçe kararır, atılınca açılır.
	var shade := HOLD_SHADE if dash and enemy_held(_enemy()) else 0.0
	_shade.color.a = move_toward(_shade.color.a, shade, delta * 2.0)
	if _done(STEPS[_step]["id"], local):
		Sfx.play(&"ui_tap")
		if _step + 1 >= STEPS.size():
			finish()
			return
		_begin(_step + 1, local)
	_layout()
	_ring.queue_redraw()


## Öğreticiyi kapatır ve bir daha göstermez.
func finish() -> void:
	_finished = true
	visible = false
	_shade.color.a = 0.0
	_lock("")
	if not LocalProfile.tutorial_done:
		LocalProfile.tutorial_done = true
		LocalProfile.save()


## Şu anki adımın kimliği (testler için; "" bitti ya da başlamadı).
func current_step() -> String:
	return "" if _step < 0 or _finished else str(STEPS[_step]["id"])


func _begin(index: int, local: Player) -> void:
	_step = index
	_step_time = 0.0
	_dash_open = false
	_start_position = local.position
	_marks = {"attack": local.last_attack_tick, "dash": local.dodge_tick, "skill": local.last_skill_tick}
	var step := STEPS[index]
	_show_title(str(step.get("wait_title", step["title"])))
	_lock(_allow())
	if _hunt != null:
		match str(step["id"]):
			"attack":
				_hunt.request_tutorial_stage(HuntDirector.TutorialStage.TARGET)
			"dash":
				_hunt.request_tutorial_stage(HuntDirector.TutorialStage.STRIKE)
	var enemy := _enemy()
	_marks["enemy_health"] = enemy.health if enemy != null else -1


func _show_title(text: String) -> void:
	_title.text = text
	# Yeni başlık hafifçe büyüyüp yerine oturur.
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(1.15, 1.15)
	var tween := _banner.create_tween()
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Eğitim Avı'nın öğretici canavarı (yoksa null).
func _enemy() -> AiEnemy:
	return _hunt.tutorial_enemy() if _hunt != null else null


## Canavarın uyarı alanı dondu mu (sunucu atılana kadar bekletiyor)?
static func enemy_held(enemy: AiEnemy) -> bool:
	return enemy != null and enemy.state == EnemyBrain.State.WINDUP and enemy.windup_hold >= 0 \
			and enemy.windup_ticks_left() <= enemy.stats().windup_ticks - enemy.windup_hold


## Atılma adımı: canavar saldırıya hazırlanıp donunca ATIL açılır ve ekran
## hafifçe kararır. Canavar yoksa (normal av) ATIL hemen açılır.
func _update_dash() -> void:
	var enemy := _enemy()
	if not _dash_open and (enemy_held(enemy) or enemy == null):
		_dash_open = true
		_show_title(str(STEPS[_step]["title"]))
		_lock(_allow())
		Sfx.play(&"ui_tap")


## Bu adımda çalışan kontroller. Atılma adımı canavar donana kadar her şeyi
## kilitler (oyuncu erken atılmasın).
func _allow() -> String:
	var step := STEPS[_step]
	if step.has("wait_title") and not _dash_open:
		return "none"
	return str(step["allow"])


## Dokunmatik kontrolleri adımın hedefine kilitler ("" = hepsi açık).
func _lock(target: String) -> void:
	if touch_controls != null:
		touch_controls.allowed = target


func _done(id: String, local: Player) -> bool:
	match id:
		"move":
			var moved := local.position - _start_position
			return Vector2(moved.x, moved.z).length() >= MOVE_METERS
		"attack":
			# Canavar varsa ona vurmak gerekir; yoksa herhangi bir saldırı yeter.
			var enemy := _enemy()
			if enemy != null:
				if int(_marks["enemy_health"]) < 0:
					_marks["enemy_health"] = enemy.health
				return enemy.health < int(_marks["enemy_health"])
			if _hunt != null and _hunt.waiting_for_tutorial() and _step_time < NO_ENEMY_SECONDS:
				return false
			return local.last_attack_tick != int(_marks["attack"])
		"dash":
			return _dash_open and local.dodge_tick != int(_marks["dash"])
		"skill":
			return local.last_skill_tick != int(_marks["skill"])
		"monsters":
			return _step_time >= LAST_SECONDS
	return true


func _layout() -> void:
	_banner.reset_size()
	_banner.pivot_offset = _banner.size * 0.5
	_banner.position = Vector2((size.x - _banner.size.x) * 0.5, SafeArea.top_margin(BANNER_TOP))
	# Başlık hafifçe nabız gibi parlar ki gözden kaçmasın.
	var glow := 0.5 + 0.5 * sin(_time * 4.0)
	_title.add_theme_color_override("font_color", Ui.GOLD_LIGHT.lerp(Color.WHITE, 0.35 * glow))


## Vurgulanan düğmenin çevresinde nabız gibi atan altın halka.
func _draw_ring() -> void:
	if _step < 0 or touch_controls == null or not touch_controls.visible:
		return
	var target := str(STEPS[_step]["target"])
	if str(STEPS[_step]["id"]) == "dash" and not _dash_open:
		return
	var center := Vector2.ZERO
	var radius := 0.0
	match target:
		"stick":
			center = touch_controls.stick_rest()
			radius = TouchControls.JOYSTICK_RADIUS
		"attack":
			center = touch_controls.attack_center()
			radius = TouchControls.ATTACK_RADIUS
		"dodge":
			center = touch_controls.dodge_center()
			radius = TouchControls.DODGE_RADIUS
		"skill":
			center = touch_controls.skill_center()
			radius = TouchControls.SKILL_RADIUS
		_:
			return
	center = touch_controls.get_global_transform() * center - get_global_transform().origin
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var grow := 10.0 + 8.0 * pulse
	_ring.draw_arc(center, radius + grow, 0.0, TAU, 64, Color(Ui.GOLD_LIGHT, 0.95), 7.0, true)
	_ring.draw_arc(center, radius + grow + 10.0, 0.0, TAU, 64, Color(Ui.GOLD_LIGHT, 0.35 * (1.0 - pulse)), 5.0, true)
