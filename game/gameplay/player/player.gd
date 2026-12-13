class_name Player
extends Node3D
## Oyuncu karakteri. Sunucu otoriterdir: konum, yön ve saldırı zamanı sunucunun
## durumudur. Yerel oyuncu aynı kuralları kendi cihazında tahminle (client-side
## prediction) çalıştırır; sunucu farklı sonuç bulursa netfox geri sarıp
## düzeltir (reconciliation).

## Sunucuda, saldırı ilk kez kesinleştiğinde bir kez yayılır (adı tarihsel:
## silah menzilli de olabilir, bkz. WeaponStats). Hasarı
## CombatServer hesaplar; istemcide hasar kodu çalışmaz.
signal melee_swing(player: Player)
## Sunucuda, özel güç (kahramana göre, bkz. SkillStats) ilk kez kesinleştiğinde bir kez yayılır.
signal skill_used(player: Player)
## Her süreçte, saldırı ya da yetenek ekranda gösterilecekken yayılır (yalnızca
## görsel; kare başına en fazla bir kez).
signal attack_shown()
signal skill_shown()
## Kahraman ya da ad değişti (yalnızca görünüm).
signal profile_changed()

## Bu yuvayı kontrol eden oyuncunun ağ kimliği; 0 ise yuva boştur.
## PlayerRoster tarafından atanır.
var peer_id: int = 0

## Yuvanın doğuş noktası. PlayerRoster tarafından atanır.
var spawn_point: Vector3 = Vector3.ZERO

## Yuvanın sırası (0-3); oyuncunun rengini belirler. PlayerRoster atar.
var slot: int = 0

## Seçilen kahraman (HeroCatalog sırası) ve oyuncunun adı. Kahraman canı, hızı,
## silahı, özel gücü ve pasifi belirler. Sunucu doğrular ve PlayerRoster ile
## herkese bildirir.
var hero: int = 0
var display_name: String = ""
## Giyilen kostüm (CostumeRules; "" klasik). Yalnızca görünüş, kuralları
## etkilemez. Sunucu kayıttan okur (ProgressService) ve PlayerRoster bildirir.
var costume: String = ""
## Karga Yoldaş görünüşü (PetRules sırası; -1: karga yok, ör. yapay zekâ takım
## arkadaşı). Yalnızca görünüş. Sunucu kayıttan seçer (ProgressService), eşitlenir.
var pet_skin: int = -1
## Elde görünen ekipman silahı (items.json şablon sırası; -1: kahramanın kendi
## silahı). Yalnızca görünüş. Sunucu kayıttan seçer (ProgressService), eşitlenir.
var weapon_skin: int = -1

const DEFAULT_FACING: Vector3 = Vector3(0.0, 0.0, -1.0)

# --- Geri sarılabilir durum (RollbackSynchronizer state_properties) ---
var facing: Vector3 = DEFAULT_FACING
var last_attack_tick: int = -100000
var last_skill_tick: int = -100000
## Son kaçınmanın başladığı tick ve yönü.
var dodge_tick: int = -100000
var dodge_dir: Vector3 = DEFAULT_FACING
## Son saldırının ve gücün elle nişanı (dünyada x, z; uzunluk 0-1 menzil oranı).
## Sıfır: otomatik hedefleme. Sunucu isabeti buna göre hesaplar; diğer
## oyuncular efekti doğru yere çizmek için bunu alır.
var attack_aim: Vector2 = Vector2.ZERO
var skill_aim: Vector2 = Vector2.ZERO
## Sıçrayış ve atılışın toplam yer değiştirmesi (bkz. SkillMotion).
var skill_move: Vector3 = Vector3.ZERO

# --- Sunucuya ait durum (StateSynchronizer) ---
## Can yalnızca sunucuda değişir; istemci yalnızca okur. 0 ise karakter yerdedir.
var health: int = HeroCatalog.max_health(0)

## Kahramanın seviyesi (1-30). Canı ve hasarı büyütür. Yalnızca sunucu
## ayarlar (ProgressService); istemci gösterir.
var level: int = 1
## Takılı ekipmanın bonusları (0.1 = %10). Yalnızca sunucu ayarlar
## (ProgressService, GearRules.totals); istemci gösterir ve bekleme süresini tahmin eder.
var gear_damage: float = 0.0
var gear_health: float = 0.0
var gear_cooldown: float = 0.0
## Yetenek dallarının istemcinin de bilmesi gereken etkileri (bkz. SkillRules):
## özel gücün alan çarpanı payı ve bekleme kısalması. Yalnızca sunucu ayarlar.
var skill_area: float = 0.0
var skill_haste: float = 0.0

# --- Yalnızca sunucu: ekipmanın sunucuda uygulanan özellikleri ve yan etkileri ---
## Savunma: alınan hasar bu oranda azalır (0.1 = %10; bkz. GearRules.MAX_DEFENSE).
var gear_defense: float = 0.0
## Element gücü: ateş ve buz isabetleri bu oranda fazla vurur.
var gear_elemental: float = 0.0
## Takılı eşyaların yan etki kimlikleri (bkz. GearRules.perks_of).
var perks: Array[String] = []
## "Kor Vuruş" ve "Buz Dokunuşu" için isabetli saldırı sayacı.
var perk_hit_count: int = 0
## "Kanat Kalkanı": bu tick'e kadar alınan hasar yarıya iner.
var shield_until_tick: int = -1

# --- Yalnızca sunucu: yetenek dalları ---
var skill_power: float = 0.0
var skill_leech: float = 0.0
var skill_guard: float = 0.0
## Güçten sonraki koruma: bu tick'e kadar hasar `skill_guard` kadar azalır.
var guard_until_tick: int = -1

# --- Savaş Lütufları (yalnızca av; bkz. BoonRules, BoonServer) ---
## Lütufların en yüksek cana eklediği oran. Eşitlenir: istemci can çubuğunu doğru çizsin.
var boon_health: float = 0.0
## Yalnızca sunucu: bu avda seçilen lütuflar {id: seviye}.
var boons: Dictionary = {}
## Yalnızca sunucu: Ayaz Dokunuşu / Kor Alevi için isabetli saldırı sayacı.
var boon_hit_count: int = 0
## Yalnızca sunucu: Anka Tüyü bu avda kullanıldı mı.
var boon_phoenix_used: bool = false
## Yalnızca sunucu: bu avda kalan "Yenile" hakkı.
var boon_rerolls: int = 0
## Yalnızca sunucu: bu avda Kuzgun Pazarlığı kartı sunuldu mu (en çok 1 kez).
var boon_deal_offered: bool = false
## Yalnızca sunucu: Demir Girdap; bu tick'e kadar hasar almaz.
var boon_ward_until_tick: int = -1

## Düello: doğduktan sonra bu tick'e kadar hasar almaz. Yalnızca sunucu.
var spawn_guard_until_tick: int = -1
## Sunucu karakteri doğuş noktasına her taşıdığında artar (eşitlenir). Yerel
## tahmin bu ışınlanmayı bilemez; ölçüm bunu tahmin hatası saymaz (NetMetrics).
var spawn_serial: int = 0

## Yere düşen oyuncuyu kaldırma ilerlemesi (tick). Sunucu ReviveServer ile yürütür.
var revive_progress: int = 0

## Sunucuda toplam alınan hasar (doğrulama testleri için).
var total_damage_taken: int = 0
## Geçici güçlendirmelerin bitiş tick'leri (bkz. PowerupRules). Sunucu yazar.
var buffs: PackedInt32Array = PowerupRules.empty()
## Kuzgun Kapışı: toplanan Güç Tüyü (hasar ve can artar; bkz. ShowdownRules).
## Sunucu yazar; maç başında sıfırlanır. Başka modda hep 0.
var power_feathers: int = 0
## Yalnızca sunucu (Kuzgun Kapışı): son vuranın peer kimliği (akıştaki "kim
## kimi düşürdü" için). 0: canavar, LAST_HIT_ZONE: zehirli alan.
var last_hit_by: int = 0
## Kapışma çalılığında yerel oyuncunun gözünden görünüş (yalnızca görsel;
## PlayerVisual yazar, can göstergesi ve evcil karga okur).
enum BushView { SHOWN, GHOST, HIDDEN }
var bush_view: int = BushView.SHOWN
const LAST_HIT_ZONE: int = -100000

@onready var input: PlayerInput = $Input
@onready var attack_action: RewindableAction = $AttackAction
@onready var skill_action: RewindableAction = $SkillAction
@onready var rollback_synchronizer: RollbackSynchronizer = $RollbackSynchronizer

var _needs_respawn: bool = false
## Teşhis (sunucu): girdisi gelmemiş taze tick sayısı.
var missing_input_ticks: int = 0


func _ready() -> void:
	# Saldırının durumu değişirse (ör. sunucu reddederse) bu düğüm ilgili
	# tick'ten itibaren yeniden simüle edilir.
	attack_action.mutate(self)
	skill_action.mutate(self)
	add_to_group(&"players")
	NetworkTime.after_tick_loop.connect(_after_tick_loop)
	# Başka oyuncunun karakteri ekranda akıcı görünsün (yalnızca görsel).
	if DisplayServer.get_name() != "headless":
		var smoother := RemoteSmoother.new()
		smoother.name = "RemoteSmoother"
		smoother.player = self
		add_child(smoother)
		# İlk çocuk: görünüm (Visual) konumu okumadan önce yazılır.
		move_child(smoother, 0)


## Yuvayı bir oyuncuya atar (0: boşalt). Boş yuva görünmez.
func assign(new_peer_id: int) -> void:
	peer_id = new_peer_id
	var peer := multiplayer.multiplayer_peer
	var connected := peer != null \
			and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if connected and multiplayer.is_server():
		level = 1
		gear_damage = 0.0
		gear_health = 0.0
		gear_cooldown = 0.0
		gear_defense = 0.0
		gear_elemental = 0.0
		perks.clear()
		perk_hit_count = 0
		shield_until_tick = -1
		set_skills({})
		clear_boons()
		health = max_health()
		revive_progress = 0
	visible = new_peer_id != 0
	if new_peer_id == 0:
		set_profile(0, "")
		power_feathers = 0
	# Konum geri sarılabilir durumdur; sıfırlama sunucuda, tick içinde yapılır.
	_needs_respawn = true
	spawn_serial += 1


## Görünümü (kahraman ve ad) ayarlar. Değerler ProfileRules ile temizlenmiş olmalıdır.
func set_profile(new_hero: int, new_name: String) -> void:
	if new_hero == hero and new_name == display_name:
		return
	var was_full := health >= max_health()
	hero = new_hero
	display_name = new_name
	# Kahramanın canı farklıdır: dolu can yeni sınıra dolar, eksik can sınırı aşmaz.
	if multiplayer.multiplayer_peer != null and multiplayer.is_server() and peer_id != 0:
		health = max_health() if was_full and health > 0 else mini(health, max_health())
	profile_changed.emit()


## Kahramanın silahı (saldırının şekli, hasarı, elementi ve bekleme süresi).
func weapon() -> WeaponStats:
	return WeaponStats.for_hero(hero)


## Kahramanın özel gücü.
func skill() -> SkillStats:
	return SkillStats.for_hero(hero)


## Kahramanın pasif özelliğinin kimliği (bkz. HeroCatalog.PASSIVE_*).
func passive_id() -> String:
	return HeroCatalog.passive_id(hero)


## Arayüzde gösterilecek ad; oyuncu ad girmediyse kahramanının adı.
func shown_name() -> String:
	return display_name if display_name != "" else HeroCatalog.name_of(hero)


## Çarpışma ve isabet yarıçapı (düşmanlarla aynı arayüz; bkz. Enemy.radius).
func radius() -> float:
	return Balance.PLAYER_RADIUS


func is_local() -> bool:
	return peer_id != 0 and peer_id == multiplayer.get_unique_id()


func is_downed() -> bool:
	return health <= 0


## Düşmanların hedef alabileceği, hayattaki bir oyuncu mu?
func is_targetable() -> bool:
	return peer_id != 0 and health > 0


## Yalnızca sunucu: lütuf seçerken engellenen vuruş sayısı (doğrulama için).
var boon_guarded_hits: int = 0


## Yalnızca sunucu çağırır. Anka Tüyü lütfu varsa ilk düşüşte oyuncu yerine
## canının bir kısmıyla ayakta kalır (`ignore_boons`: testin bilerek düşürmesi).
func take_damage(amount: int, ignore_boons: bool = false) -> void:
	if not multiplayer.is_server() or not is_targetable() or amount <= 0:
		return
	# Lütuf kartı seçen oyuncu oynayamaz (bkz. PlayerInput._gather); bu yüzden
	# seçene kadar hasar da almaz (geç gelen vuruş, mermi, zehir bulutu...).
	if not ignore_boons and BoonServer.is_choosing(slot):
		boon_guarded_hits += 1
		return
	health = maxi(0, health - amount)
	total_damage_taken += amount
	revive_progress = 0
	if health == 0 and not ignore_boons and not boon_phoenix_used and boon("phoenix") > 0.0:
		boon_phoenix_used = true
		health = maxi(1, int(round(max_health() * boon("phoenix"))))
		print("[boon] Anka Tüyü: oyuncu %d yere düşmedi" % peer_id)


## Yalnızca sunucu çağırır: canı doldurur ve doğuş noktasına döndürür (av baştan).
func restore() -> void:
	if not multiplayer.is_server():
		return
	health = max_health()
	revive_progress = 0
	buffs = PowerupRules.empty()
	_needs_respawn = true
	spawn_serial += 1


## Yalnızca sunucu (Kuzgun Kapışı): Güç Tüyü ekler. En yüksek can artınca aradaki
## fark da doldurulur. Döner: gerçekten eklenen tüy.
func add_feathers(count: int) -> int:
	if not multiplayer.is_server() or not is_targetable() or count <= 0:
		return 0
	var before := max_health()
	var added := mini(count, ShowdownRules.feather_max() - power_feathers)
	if added <= 0:
		return 0
	power_feathers += added
	health = mini(max_health(), health + maxi(max_health() - before, 0))
	return added


## Yalnızca sunucu çağırır: ayaktaki oyuncuyu iyileştirir.
func heal(amount: int) -> void:
	if not multiplayer.is_server() or not is_targetable() or amount <= 0:
		return
	health = mini(max_health(), health + amount)


## Kahramanın canı; seviye, zırh ve lütuflarla büyür.
func max_health() -> int:
	return int(round(ProgressionRules.scaled(HeroCatalog.max_health(hero), level) * (1.0 + gear_health + boon_health)
		* ShowdownRules.feather_health_scale(power_feathers)))


## Seviye, silah ve lütuflara göre büyütülmüş hasar.
func scaled_damage(base: int) -> int:
	return int(round(ProgressionRules.scaled(base, level) * (1.0 + gear_damage + boon("damage"))
		* PowerupRules.damage_scale(buffs, NetworkTime.tick) * ShowdownRules.feather_damage_scale(power_feathers)))


## Lütufların `stat` etkisinin toplamı (bkz. BoonRules); Karga Kulesi'nde
## haftanın kuralları da eklenir (bkz. TowerRules.combine). Düelloda hep 0: av
## dışında lütuf gücü yoktur.
func boon(stat: String) -> float:
	if DuelDirector.is_on():
		return 0.0
	var own := 0.0 if boons.is_empty() else BoonRules.value(boons, stat)
	if HuntDirector.rule_effects.is_empty():
		return own
	return TowerRules.combine(stat, own, float(HuntDirector.rule_effects.get(stat, 0.0)))


## Yalnızca sunucu: lütufları ayarlar. En yüksek can artarsa aradaki fark da
## doldurulur (yeni can, boş değil dolu gelir).
func set_boons(levels: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var before := max_health()
	boons = levels.duplicate()
	boon_health = BoonRules.value(boons, "health")
	var gained := max_health() - before
	if gained > 0 and is_targetable():
		health += gained
	health = mini(health, max_health())


## Yalnızca sunucu: lütufları ve sayaçlarını siler (yeni av, yuva boşaldı).
func clear_boons() -> void:
	if not multiplayer.is_server():
		return
	boons = {}
	boon_health = 0.0
	boon_hit_count = 0
	boon_phoenix_used = false
	boon_deal_offered = false
	boon_ward_until_tick = -1
	boon_rerolls = BoonRules.rerolls()
	health = mini(health, max_health())


## Yalnızca sunucu: güçlendirmeyi verir (aynı türse süre baştan başlar).
func grant_buff(kind: int, tick: int) -> void:
	if not multiplayer.is_server():
		return
	buffs = PowerupRules.granted(buffs, kind, tick)


## Tılsımla kısalmış özel güç bekleme süresi.
func skill_cooldown_ticks() -> int:
	return maxi(1, int(round(skill().cooldown_ticks * (1.0 - gear_cooldown) * (1.0 - skill_haste))))


## Yetenek dallarıyla büyümüş özel güç alanı çarpanı.
func skill_area_scale() -> float:
	return 1.0 + skill_area


## Yetenek dalı bonuslarını ayarlar (bkz. SkillRules.bonuses). Yalnızca sunucu.
func set_skills(bonus: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	skill_area = float(bonus.get("area", 0.0))
	skill_haste = float(bonus.get("haste", 0.0))
	skill_power = float(bonus.get("power", 0.0))
	skill_leech = float(bonus.get("leech", 0.0))
	skill_guard = float(bonus.get("guard", 0.0))


func has_perk(id: String) -> bool:
	return perks.has(id)


## Ekipman bonuslarını ayarlar (bkz. GearRules.totals). Yalnızca sunucu çağırır.
func set_gear(totals: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	gear_damage = float(totals.get("damage", 0.0))
	gear_health = float(totals.get("health", 0.0))
	gear_cooldown = float(totals.get("skill_cooldown", 0.0))
	gear_defense = float(totals.get("defense", 0.0))
	gear_elemental = float(totals.get("elemental", 0.0))
	var new_perks: Array[String] = []
	new_perks.assign(totals.get("perks", []))
	perks = new_perks
	health = mini(health, max_health())


## Seviyeyi ayarlar. Yalnızca sunucu çağırır. Seviye düşerse can yeni sınıra
## indirilir; yükselirse can aynı kalır (yeni av başında dolar).
func set_level(new_level: int) -> void:
	if not multiplayer.is_server():
		return
	new_level = clampi(new_level, 1, ProgressionRules.max_level())
	if new_level == level:
		return
	level = new_level
	health = mini(health, max_health())


## Yalnızca sunucu çağırır: yere düşen oyuncuyu olduğu yerde kaldırır.
func revive() -> void:
	if not multiplayer.is_server() or peer_id == 0 or health > 0:
		return
	health = mini(ProgressionRules.scaled(Balance.PLAYER_REVIVE_HEALTH, level), max_health())
	revive_progress = 0


func _rollback_tick(delta: float, tick: int, _is_fresh: bool) -> void:
	# Teşhis (sunucu): oyuncunun bu tick için girdisi yoksa say ve ilk birkaçını yaz.
	if _is_fresh and multiplayer.is_server() and peer_id > 0 and not rollback_synchronizer.has_input():
		missing_input_ticks += 1
		if missing_input_ticks <= 12:
			print("[metrics] girdi yok: oyuncu=%d tick=%d son_girdi=%d" % [
				peer_id, tick, rollback_synchronizer.get_last_known_input()])
	if _needs_respawn and multiplayer.is_server():
		_needs_respawn = false
		position = spawn_point
		facing = DEFAULT_FACING
		dodge_tick = -100000
		last_skill_tick = -100000
		last_attack_tick = -100000
		skill_move = Vector3.ZERO

	# Yerdeki karakter hareket edemez ve saldıramaz. Can sunucudan geldiği için
	# istemci bu geçişi en fazla bir gecikme kadar geç görür. Av başlangıcının
	# 3-2-1 geri sayımında da herkes yerinde bekler (bkz. HuntDirector.is_counting).
	# Lütuf kartı seçen oyuncunun girdisi PlayerInput'ta sıfırlanır (seçim
	# durumu istemciye gecikmeli geldiği için burada bakılırsa tahmin bozulur).
	var frozen := is_downed() or HuntDirector.is_counting(tick) or ShowdownDirector.is_waiting()
	var movement := Vector2.ZERO if frozen else input.movement

	# Sıçrayış ve atılış sürerken karakter kendi yürüyemez, kaçınamaz, saldıramaz.
	var skill_moving := not frozen and SkillMotion.is_moving(skill(), last_skill_tick, tick)
	if not frozen and not skill_moving and input.dodge and DodgeRules.can_start(dodge_tick, tick):
		dodge_tick = tick
		dodge_dir = DodgeRules.direction(movement, facing)

	var dodging := DodgeRules.is_dodging(dodge_tick, tick) and not frozen
	if skill_moving:
		position = SkillMotion.step(position, skill_move, skill(), delta)
		if skill_move.length_squared() > 0.0001:
			facing = skill_move.normalized()
		dodging = true
	elif dodging:
		position = MovementRules.step(
			position, Vector2(dodge_dir.x, dodge_dir.z), Balance.DODGE_SPEED, delta,
			ArenaMap.NO_SQUARE_CLAMP
		)
		facing = dodge_dir
	else:
		position = MovementRules.step(
			position, movement, HeroCatalog.speed(hero) * PowerupRules.speed_scale(buffs, tick), delta,
			ArenaMap.NO_SQUARE_CLAMP
		)
		# Saldırıdan hemen sonra karakter hedefine dönük kalır; sonra yürüdüğü
		# yöne döner.
		if CombatRules.cooldown_ready(last_attack_tick, tick, Balance.ATTACK_FACE_HOLD_TICKS) \
				and CombatRules.cooldown_ready(last_skill_tick, tick, Balance.ATTACK_FACE_HOLD_TICKS):
			facing = MovementRules.facing(facing, movement)

	if rollback_synchronizer.is_predicting():
		return

	var wants_attack := input.attack and not frozen and not dodging and CombatRules.cooldown_ready(
		last_attack_tick, tick, weapon().cooldown_ticks
	)
	attack_action.set_active(wants_attack)
	if wants_attack:
		attack_aim = _manual_aim()
		_face_aim_or_nearest(weapon().attack_range, weapon().shape != WeaponStats.Shape.BLAST)

	match attack_action.get_status():
		RewindableAction.CONFIRMING, RewindableAction.ACTIVE:
			last_attack_tick = tick
			# Hasar yalnızca sunucuda ve aynı saldırı için yalnızca bir kez
			# uygulanır; tick yeniden simüle edilse bile context bunu korur.
			if multiplayer.is_server() and not attack_action.has_context():
				attack_action.set_context(true)
				melee_swing.emit(self)
		RewindableAction.CANCELLING:
			attack_action.erase_context()

	var wants_skill := input.skill and not frozen and not dodging and CombatRules.cooldown_ready(
		last_skill_tick, tick, skill_cooldown_ticks()
	)
	skill_action.set_active(wants_skill)
	if wants_skill:
		skill_aim = _manual_aim()
	if wants_skill and skill().shape != SkillStats.Shape.NOVA:
		_face_aim_or_nearest(skill().attack_range,
			skill().shape == SkillStats.Shape.FAN or skill().shape == SkillStats.Shape.DASH)
	if wants_skill and skill().moves():
		var positions: Array[Vector3] = []
		var radii: Array[float] = []
		for target in hostile_targets():
			positions.append(target.position)
			radii.append(target.call(&"radius"))
		skill_move = SkillMotion.plan(skill(), position, facing, skill_aim, positions, radii)
		if skill_move.length_squared() > 0.0001:
			facing = skill_move.normalized()

	match skill_action.get_status():
		RewindableAction.CONFIRMING, RewindableAction.ACTIVE:
			last_skill_tick = tick
			if multiplayer.is_server() and not skill_action.has_context():
				skill_action.set_context(true)
				skill_used.emit(self)
		RewindableAction.CANCELLING:
			skill_action.erase_context()


## Oyuncu düğmeyi kaydırarak elle nişan aldıysa o yöne, almadıysa en yakın
## düşmana döner. Elle nişanda isabet tam o yöne ve o noktaya hesaplanır
## (bkz. CombatServer); otomatik hedefleme yardımı yoktur.
func _face_aim_or_nearest(max_range: float, need_sight: bool = true) -> void:
	if CombatRules.is_manual_aim(input.aim):
		facing = CombatRules.aim_direction(input.aim)
	else:
		_face_nearest(max_range, need_sight)


## Girdideki elle nişan (sınırlı) ya da sıfır.
func _manual_aim() -> Vector2:
	return input.aim.limit_length(1.0) if CombatRules.is_manual_aim(input.aim) else Vector2.ZERO


## Saldırı başlarken menzildeki en yakın düşmana döner; bakış yönü önemli
## değildir. Menzilde düşman yoksa bakış yönü değişmez. `facing` geri sarılabilir
## durumdur; sunucu kendi düşman konumlarıyla aynı hesabı yapar ve sonucu belirler.
func _face_nearest(max_range: float, need_sight: bool = true) -> void:
	var positions: Array[Vector3] = []
	var radii: Array[float] = []
	for target in hostile_targets():
		positions.append(target.position)
		radii.append(target.call(&"radius"))
	positions = aim_positions(hostile_targets(), positions, need_sight)
	var index := CombatRules.nearest_in_range(position, max_range, positions, radii)
	if index < 0:
		return
	var to_target := Vector3(positions[index].x - position.x, 0.0, positions[index].z - position.z)
	if to_target.length_squared() > 0.0001:
		facing = to_target.normalized()


## Siper (Kapışma ve Düello): otomatik nişan bu hedefi seçebilir mi? Duvar
## arkasındaki hedef (`need_sight`; havadan düşen saldırılar için false) ve
## çalıda gizlenen rakip seçilmez.
func can_aim_at(target: Node3D, need_sight: bool = true) -> bool:
	if not ArenaMap.cover_active():
		return true
	if need_sight and ArenaMap.shot_blocked(position, target.position):
		return false
	var other := target as Player
	return other == null or not other.hidden_from(position, NetworkTime.tick)


## Çalıdaki bu oyuncu `viewer` noktasından gizli mi (bkz. ArenaMap.hidden_in_bush).
func hidden_from(viewer: Vector3, tick: int) -> bool:
	return ArenaMap.hidden_in_bush(position, viewer, maxi(last_attack_tick, last_skill_tick), tick)


## Otomatik nişan için hedef konumları: seçilemeyen hedefler menzil dışına
## taşınır (sıralar değişmez, isabet hesabı gerçek konumla yapılır).
func aim_positions(targets: Array[Node3D], positions: Array[Vector3], need_sight: bool = true) -> Array[Vector3]:
	if not ArenaMap.cover_active():
		return positions
	var result: Array[Vector3] = positions.duplicate()
	for i in targets.size():
		if not can_aim_at(targets[i], need_sight):
			result[i] = Vector3(1.0e6, 0.0, 1.0e6)
	return result


## Bu oyuncunun vurabileceği hayattaki hedefler: düşmanlar ve düelloda
## rakip takımın oyuncuları. Sunucu (CombatServer) ve tahmin aynı listeyi kullanır.
func hostile_targets() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable():
			result.append(enemy)
	if DuelDirector.is_fighting():
		for node in get_tree().get_nodes_in_group(&"players"):
			var other := node as Player
			if other != null and other.is_targetable() and DuelDirector.are_rivals(self, other):
				result.append(other)
	return result


func _after_tick_loop() -> void:
	# Görsel efekt tick döngüsünün sonunda, kare başına en fazla bir kez oynar.
	if attack_action.has_confirmed():
		attack_shown.emit()
	if skill_action.has_confirmed():
		skill_shown.emit()


## Dokunarak kullanılan sıçrayışın ve atılışın nişanı (bkz. SkillMotion.auto_aim).
func auto_skill_aim() -> Vector2:
	var positions: Array[Vector3] = []
	var radii: Array[float] = []
	for target in hostile_targets():
		positions.append(target.position)
		radii.append(target.call(&"radius"))
	return SkillMotion.auto_aim(skill(), position, facing,
		aim_positions(hostile_targets(), positions, skill().shape == SkillStats.Shape.DASH), radii)


## Bu tick'te hasar almaz mı: kaçınma ya da Gölge Atılışı sürerken.
func is_untouchable(tick: int) -> bool:
	return DodgeRules.is_invulnerable(dodge_tick, tick) \
		or SkillMotion.is_invulnerable(skill(), last_skill_tick, tick)


## Gücün hareketi (sıçrayış, atılış) bu tick'te sürüyor mu?
func is_skill_moving(tick: int) -> bool:
	return SkillMotion.is_moving(skill(), last_skill_tick, tick)


## Yeteneğin yeniden kullanılabilmesine kalan oran (0: hazır, 1: yeni kullanıldı).
func skill_cooldown_ratio() -> float:
	var elapsed := NetworkTime.tick - last_skill_tick
	if elapsed < 0:
		return 0.0
	return clampf(1.0 - float(elapsed) / float(skill_cooldown_ticks()), 0.0, 1.0)


## Kaçınmanın yeniden kullanılabilmesine kalan oran (0: hazır, 1: yeni kullanıldı).
func dodge_cooldown_ratio() -> float:
	var elapsed := NetworkTime.tick - dodge_tick
	if elapsed < 0:
		return 0.0
	return clampf(1.0 - float(elapsed) / float(Balance.DODGE_COOLDOWN_TICKS), 0.0, 1.0)
