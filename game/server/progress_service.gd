class_name ProgressService
extends Node
## Sunucu: oyuncuların kalıcı ilerlemesini (kahraman XP'si) Nakama'dan okur ve
## her oyuncunun seviyesini avatarına uygular. Seviye canı ve hasarı artırır
## (bkz. ProgressionRules.stat_multiplier).
##
## Takılı ekipmanın bonusları da (GearRules) burada uygulanır.
##
## Oyuncu odaya kabul edilince ilerlemesi bir kez okunur ve önbellekte tutulur.
## Kahraman değişince seviye yeniden hesaplanır; av ödülü kaydedilince
## RewardService yeni XP'yi `note_xp` ile bildirir.
##
## Backend yoksa (tek başına deneme, yerel ağ odası) herkes 1. seviyededir.
## PLACEHOLDER (TEST MODU): o durumda odayı açan bu cihazdaki oyuncu, cihazdaki
## test kaydını (TestSave) kullanır.
## Yapay zekâ takım arkadaşı odadaki en yüksek oyuncu seviyesini alır; tek
## başına oynayan oyuncu yanında zayıf bir yoldaş taşımasın.

@export var admission: PlayerAdmission
@export var roster: PlayerRoster

## Doğrulama testleri için: backend'den okunan oyuncu sayısı.
var progress_loaded: int = 0

## user_id -> ilerleme kaydı (bkz. LootRules.empty_progress).
var _progress: Dictionary = {}

## Test kaydının önbellekteki anahtarı (gerçek user_id'lerle çakışmaz).
const TEST_KEY: String = "@test-kaydi"


func _ready() -> void:
	admission.peer_admitted.connect(_on_peer_admitted)
	admission.peer_removed.connect(_on_peer_removed)
	roster.profile_changed.connect(func(_avatar: Player) -> void: apply_levels())
	roster.avatar_assigned.connect(func(_avatar: Player) -> void: apply_levels())


func _on_peer_admitted(_peer_id: int, user_id: String) -> void:
	if not multiplayer.is_server() or user_id == "" or not ServerBackend.enabled(admission):
		return
	var response := await ServerBackend.call_rpc(self, "server_get_progress", {"user_ids": [user_id]})
	var all: Variant = response.get("progress", {})
	if all is Dictionary and (all as Dictionary).get(user_id) is Dictionary:
		_progress[user_id] = (all as Dictionary)[user_id]
		progress_loaded += 1
	else:
		push_warning("[progress] %s için ilerleme okunamadı; seviye 1 sayılıyor" % user_id)
	apply_levels()


func _on_peer_removed(_peer_id: int, _user_id: String) -> void:
	# Önbellek bilerek tutulur: oyuncu geri bağlanırsa yeniden okumak gerekmez.
	pass


## Kaydedilen av ödülünün XP'sini önbelleğe ekler ve seviyeleri günceller.
func note_xp(user_id: String, hero_id: String, xp: int) -> void:
	if not _progress.has(user_id):
		return
	var progress: Dictionary = _progress[user_id]
	var heroes: Variant = progress.get("heroes", {})
	if not heroes is Dictionary:
		heroes = {}
		progress["heroes"] = heroes
	var hero: Variant = (heroes as Dictionary).get(hero_id, {})
	if not hero is Dictionary:
		hero = {}
	(hero as Dictionary)["xp"] = LootRules.hero_xp(progress, hero_id) + xp
	(heroes as Dictionary)[hero_id] = hero
	apply_levels()


## Oyuncunun kahramanının seviyesi (ilerlemesi bilinmiyorsa 1).
func level_of(user_id: String, hero: int) -> int:
	if not _progress.has(user_id):
		return 1
	return ProgressionRules.level_for_xp(LootRules.hero_xp(_progress[user_id], HeroCatalog.id_of(hero)))


## Oyuncunun kahramanına takılı eşyalar (kayıt yoksa boş).
func items_of(user_id: String, hero: int) -> Array[Dictionary]:
	if not _progress.has(user_id):
		return []
	return GearRules.equipped_items(_progress[user_id], HeroCatalog.id_of(hero))


## Takılı silahın şablon sırası (silah yoksa -1); elde görünen modeli seçer.
static func _weapon_skin(items: Array[Dictionary]) -> int:
	for item in items:
		if GearRules.slot_of(item) == "weapon":
			return GearRules.template_index(str(item.get("template", "")))
	return -1


## Oyuncunun kahramanına takılı ekipmanın toplam bonusu (bkz. GearRules.totals).
func gear_of(user_id: String, hero: int) -> Dictionary:
	if not _progress.has(user_id):
		return {}
	var items := items_of(user_id, hero)
	var totals := GearRules.totals(items)
	totals["perks"] = GearRules.perks_of(items)
	return totals


## Oyuncunun kahramanının yetenek dalı bonusları (bkz. SkillRules.bonuses).
func skills_of(user_id: String, hero: int, level: int) -> Dictionary:
	if not _progress.has(user_id):
		return {}
	var hero_id := HeroCatalog.id_of(hero)
	return SkillRules.bonuses(SkillRules.allocation(_progress[user_id], hero_id), hero_id, level)


static func _skill_state(avatar: Player) -> String:
	return "alan%.2f,güç%.2f,can%.2f,koruma%.2f,hız%.2f" % [avatar.skill_area, avatar.skill_power,
		avatar.skill_leech, avatar.skill_guard, avatar.skill_haste]


## Oyuncunun önbellekteki ilerleme kaydı (yoksa boş).
func progress_of(user_id: String) -> Dictionary:
	return _progress.get(user_id, {})


## Oyuncunun önbellek anahtarı: user_id ya da (test modunda oda sahibi) TEST_KEY.
func _key_of(peer_id: int) -> String:
	if TestSave.applies_to(peer_id, multiplayer.get_unique_id()):
		# Lobide değişen ekipman hemen işlesin diye her seferinde yeniden okunur.
		_progress[TEST_KEY] = TestSave.shared().progress()
		return TEST_KEY
	return admission.user_id_of(peer_id)


## Bütün yuvaların seviyesini ve ekipman bonusunu ayarlar. Yalnızca sunucuda.
func apply_levels() -> void:
	if not multiplayer.is_server():
		return
	var top := 1
	for avatar in roster.slots:
		if avatar.peer_id != 0 and not CompanionRules.is_companion(avatar.peer_id):
			var before := [avatar.level, avatar.max_health(), avatar.gear_damage, avatar.perks.duplicate(),
				_skill_state(avatar)]
			var user_id := _key_of(avatar.peer_id)
			avatar.set_level(level_of(user_id, avatar.hero))
			avatar.set_gear(gear_of(user_id, avatar.hero))
			avatar.set_skills(skills_of(user_id, avatar.hero, avatar.level))
			roster.set_costume(roster.slot_of(avatar.peer_id),
				CostumeRules.equipped_of(progress_of(user_id), HeroCatalog.id_of(avatar.hero)))
			avatar.pet_skin = PetRules.index_of(PetRules.equipped(progress_of(user_id), LootRules.today_utc()))
			avatar.weapon_skin = _weapon_skin(items_of(user_id, avatar.hero))
			if [avatar.level, avatar.max_health(), avatar.gear_damage, avatar.perks, _skill_state(avatar)] != before:
				print("[progress] oyuncu=%d kahraman=%s seviye=%d can=%d silah=%.3f tılsım=%.3f perk=%s yetenek=%s" % [
					avatar.peer_id, HeroCatalog.id_of(avatar.hero), avatar.level, avatar.max_health(),
					avatar.gear_damage, avatar.gear_cooldown, ",".join(avatar.perks), _skill_state(avatar)])
			top = maxi(top, avatar.level)
	for avatar in roster.slots:
		if avatar.peer_id == 0 or CompanionRules.is_companion(avatar.peer_id):
			roster.set_costume(roster.slots.find(avatar), "")
			avatar.pet_skin = -1
			avatar.weapon_skin = -1
		if CompanionRules.is_companion(avatar.peer_id):
			# Kapışmada rakipler oyuncunun seviyesinin çevresinde, her biri farklı.
			avatar.set_level(ShowdownDirector.companion_level(avatar.slot, top))
		elif avatar.peer_id == 0:
			avatar.set_level(1)
			avatar.set_gear({})
			avatar.set_skills({})
