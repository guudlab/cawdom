class_name SfxCatalog
extends RefCounted
## Oyundaki ses efektlerinin listesi ve çalma ayarları. Saf veridir; sesi `Sfx`
## çalar.
##
## Dosyalar ElevenLabs Sound Effects ile üretildi (istemler ve işleme adımları:
## docs/ses.md). Bir sesi değiştirmek için dosyayı aynı adla değiştirmek yeter;
## buradaki adlar ve ayarlar kalır. Dosyaların tepe düzeyi -1 dBFS'e eşitlidir,
## böylece aşağıdaki düzeyler seslerin birbirine göre dengesini belirler.

const DIR: String = "res://assets/audio/sfx/"

const VOLUME: int = 0
const PITCH_JITTER: int = 1
const MIN_GAP_MS: int = 2

## Ad -> [ses düzeyi (dB), perde oynaması (oran), aynı sesin art arda iki
## çalınışı arasındaki en kısa süre (ms)]. Sık çalan sesler (dokunuş, savurma)
## kısık, seyrek ve önemli olanlar (zafer, yere düşme) yüksek tutulur. Perde
## oynaması, tekrarlanan sesin makine gibi duyulmasını önler.
const SOUNDS: Dictionary = {
	# Arayüz
	&"ui_tap": [-10.0, 0.03, 40],
	&"ui_confirm": [-6.0, 0.0, 120],
	&"ui_open": [-12.0, 0.0, 80],
	&"ui_close": [-12.0, 0.0, 80],
	&"ui_toggle": [-9.0, 0.02, 40],
	# Açılıştaki stüdyo logosu tınısı (kendi sentezimiz, bkz. docs/marka.md).
	&"studio_sting": [-7.0, 0.0, 2000],
	# Dövüş
	&"swing": [-12.0, 0.08, 90],
	&"skill": [-6.0, 0.04, 200],
	&"dodge": [-12.0, 0.06, 150],
	# Silahlar ve özel güçler (yay, asa, buz yelpazesi, meteor, yanma, donma)
	&"bow_shot": [-11.0, 0.06, 90],
	&"staff_cast": [-10.0, 0.05, 90],
	&"frost_fan": [-6.0, 0.03, 200],
	&"meteor": [-4.0, 0.03, 200],
	&"burn_tick": [-14.0, 0.1, 120],
	&"freeze_hit": [-9.0, 0.06, 80],
	&"hit": [-6.0, 0.08, 45],
	&"hit_strong": [-3.0, 0.05, 60],
	&"enemy_die": [-7.0, 0.1, 60],
	&"hurt": [-4.0, 0.05, 120],
	&"down": [-3.0, 0.0, 400],
	&"revive": [-4.0, 0.0, 400],
	# Av durumu
	# Av başlangıcı geri sayımı: 3-2-1 tıkı ve "Başla!" (kendi sentezimiz, bkz. docs/ses.md).
	&"countdown_tick": [-6.0, 0.0, 400],
	&"countdown_go": [-4.0, 0.0, 1000],
	&"wave_start": [-5.0, 0.0, 1000],
	&"boss_warning": [-3.0, 0.0, 1500],
	&"victory": [-3.0, 0.0, 2000],
	&"defeat": [-4.0, 0.0, 2000],
	&"coin": [-6.0, 0.0, 200],
	# Ödül açılışı (ChestOpening)
	&"chest_land": [-5.0, 0.0, 200],
	&"chest_shake": [-7.0, 0.06, 120],
	&"chest_burst": [-2.0, 0.0, 600],
	&"card_flip": [-8.0, 0.05, 60],
	&"reward_shine": [-5.0, 0.0, 300],
	# Düşmanlar: her türün kendi saldırı (hazırlık), vuruş ve ölüm sesi.
	&"enemy_chaser_attack": [-13.0, 0.08, 250],
	&"enemy_chaser_hit": [-9.0, 0.08, 60],
	&"enemy_chaser_die": [-8.0, 0.08, 80],
	&"enemy_spitter_attack": [-13.0, 0.08, 250],
	&"enemy_spitter_hit": [-9.0, 0.08, 60],
	&"enemy_spitter_die": [-8.0, 0.08, 80],
	&"enemy_bat_attack": [-13.0, 0.08, 250],
	&"enemy_bat_hit": [-9.0, 0.08, 60],
	&"enemy_bat_die": [-8.0, 0.08, 80],
	&"enemy_slime_attack": [-13.0, 0.08, 250],
	&"enemy_slime_hit": [-9.0, 0.08, 60],
	&"enemy_slime_die": [-8.0, 0.08, 80],
	&"enemy_skeleton_attack": [-13.0, 0.08, 250],
	&"enemy_skeleton_hit": [-9.0, 0.08, 60],
	&"enemy_skeleton_die": [-8.0, 0.08, 80],
	&"enemy_ghost_attack": [-13.0, 0.08, 250],
	&"enemy_ghost_hit": [-9.0, 0.08, 60],
	&"enemy_ghost_die": [-8.0, 0.08, 80],
	&"enemy_imp_attack": [-13.0, 0.08, 250],
	&"enemy_imp_hit": [-9.0, 0.08, 60],
	&"enemy_imp_die": [-8.0, 0.08, 80],
	&"enemy_flame_skull_attack": [-13.0, 0.08, 250],
	&"enemy_flame_skull_hit": [-9.0, 0.08, 60],
	&"enemy_flame_skull_die": [-8.0, 0.08, 80],
	&"enemy_cactus_attack": [-13.0, 0.08, 250],
	&"enemy_cactus_hit": [-9.0, 0.08, 60],
	&"enemy_cactus_die": [-8.0, 0.08, 80],
	&"enemy_crab_attack": [-13.0, 0.08, 250],
	&"enemy_crab_hit": [-9.0, 0.08, 60],
	&"enemy_crab_die": [-8.0, 0.08, 80],
	&"enemy_mushroom_attack": [-13.0, 0.08, 250],
	&"enemy_mushroom_hit": [-9.0, 0.08, 60],
	&"enemy_mushroom_die": [-8.0, 0.08, 80],
	&"enemy_bee_attack": [-13.0, 0.08, 250],
	&"enemy_bee_hit": [-9.0, 0.08, 60],
	&"enemy_bee_die": [-8.0, 0.08, 80],
	# Bosslar
	&"enemy_bramble_king_attack": [-5.0, 0.03, 600],
	&"enemy_bramble_king_hit": [-9.0, 0.06, 90],
	&"enemy_bramble_king_die": [-2.0, 0.0, 2000],
	&"enemy_fog_beast_attack": [-5.0, 0.03, 600],
	&"enemy_fog_beast_hit": [-9.0, 0.06, 90],
	&"enemy_fog_beast_die": [-2.0, 0.0, 2000],
	&"enemy_frost_giant_attack": [-5.0, 0.03, 600],
	&"enemy_frost_giant_hit": [-9.0, 0.06, 90],
	&"enemy_frost_giant_die": [-2.0, 0.0, 2000],
	&"enemy_ash_dragon_attack": [-5.0, 0.03, 600],
	&"enemy_ash_dragon_hit": [-9.0, 0.06, 90],
	&"enemy_ash_dragon_die": [-2.0, 0.0, 2000],
	&"enemy_cyclops_attack": [-5.0, 0.03, 600],
	&"enemy_cyclops_hit": [-9.0, 0.06, 90],
	&"enemy_cyclops_die": [-2.0, 0.0, 2000],
	&"enemy_old_root_attack": [-5.0, 0.03, 600],
	&"enemy_old_root_hit": [-9.0, 0.06, 90],
	&"enemy_old_root_die": [-2.0, 0.0, 2000],
	# Bölüm 7-10 düşmanları ve bossları.
	&"enemy_alien_attack": [-13.0, 0.08, 250],
	&"enemy_alien_hit": [-9.0, 0.08, 60],
	&"enemy_alien_die": [-8.0, 0.08, 80],
	&"enemy_squidle_attack": [-13.0, 0.08, 250],
	&"enemy_squidle_hit": [-9.0, 0.08, 60],
	&"enemy_squidle_die": [-8.0, 0.08, 80],
	&"enemy_blue_demon_attack": [-13.0, 0.08, 250],
	&"enemy_blue_demon_hit": [-9.0, 0.08, 60],
	&"enemy_blue_demon_die": [-8.0, 0.08, 80],
	&"enemy_pigeon_attack": [-13.0, 0.08, 250],
	&"enemy_pigeon_hit": [-9.0, 0.08, 60],
	&"enemy_pigeon_die": [-8.0, 0.08, 80],
	&"enemy_bunny_attack": [-13.0, 0.08, 250],
	&"enemy_bunny_hit": [-9.0, 0.08, 60],
	&"enemy_bunny_die": [-8.0, 0.08, 80],
	&"enemy_monkroose_attack": [-13.0, 0.08, 250],
	&"enemy_monkroose_hit": [-9.0, 0.08, 60],
	&"enemy_monkroose_die": [-8.0, 0.08, 80],
	&"enemy_ninja_attack": [-13.0, 0.08, 250],
	&"enemy_ninja_hit": [-9.0, 0.08, 60],
	&"enemy_ninja_die": [-8.0, 0.08, 80],
	&"enemy_hywirl_attack": [-13.0, 0.08, 250],
	&"enemy_hywirl_hit": [-9.0, 0.08, 60],
	&"enemy_hywirl_die": [-8.0, 0.08, 80],
	&"enemy_star_king_attack": [-5.0, 0.03, 600],
	&"enemy_star_king_hit": [-9.0, 0.06, 90],
	&"enemy_star_king_die": [-2.0, 0.0, 2000],
	&"enemy_glacier_wing_attack": [-5.0, 0.03, 600],
	&"enemy_glacier_wing_hit": [-9.0, 0.06, 90],
	&"enemy_glacier_wing_die": [-2.0, 0.0, 2000],
	&"enemy_farm_lord_attack": [-5.0, 0.03, 600],
	&"enemy_farm_lord_hit": [-9.0, 0.06, 90],
	&"enemy_farm_lord_die": [-2.0, 0.0, 2000],
	&"enemy_gold_dragon_attack": [-5.0, 0.03, 600],
	&"enemy_gold_dragon_hit": [-9.0, 0.06, 90],
	&"enemy_gold_dragon_die": [-2.0, 0.0, 2000],
	# Geçici güçlendirmeler.
	&"powerup_pickup": [-6.0, 0.04, 120],
	&"powerup_end": [-10.0, 0.04, 200],
}


## Ad -> o sesin kaç çeşidi var (asıl dosya dahil). Çeşitler `<ad>_2.wav`,
## `<ad>_3.wav` ... adıyla durur; çalarken biri rastgele seçilir, aynısı art arda
## gelmez. Düzey, perde oynaması ve en kısa aralık asıl adınkidir. Burada olmayan
## sesin tek dosyası vardır.
const VARIANTS: Dictionary = {
	&"enemy_chaser_attack": 3,
	&"enemy_chaser_hit": 3,
	&"enemy_chaser_die": 3,
	&"enemy_spitter_attack": 3,
	&"enemy_spitter_hit": 3,
	&"enemy_spitter_die": 3,
	&"enemy_bat_attack": 3,
	&"enemy_bat_hit": 3,
	&"enemy_bat_die": 3,
	&"enemy_slime_attack": 3,
	&"enemy_slime_hit": 3,
	&"enemy_slime_die": 3,
	&"enemy_skeleton_attack": 3,
	&"enemy_skeleton_hit": 3,
	&"enemy_skeleton_die": 3,
	&"enemy_ghost_attack": 3,
	&"enemy_ghost_hit": 3,
	&"enemy_ghost_die": 3,
	&"enemy_imp_attack": 3,
	&"enemy_imp_hit": 3,
	&"enemy_imp_die": 3,
	&"enemy_flame_skull_attack": 3,
	&"enemy_flame_skull_hit": 3,
	&"enemy_flame_skull_die": 3,
	&"enemy_cactus_attack": 3,
	&"enemy_cactus_hit": 3,
	&"enemy_cactus_die": 3,
	&"enemy_crab_attack": 3,
	&"enemy_crab_hit": 3,
	&"enemy_crab_die": 3,
	&"enemy_mushroom_attack": 3,
	&"enemy_mushroom_hit": 3,
	&"enemy_mushroom_die": 3,
	&"enemy_bee_attack": 3,
	&"enemy_bee_hit": 3,
	&"enemy_bee_die": 3,
	&"enemy_alien_attack": 3,
	&"enemy_alien_hit": 3,
	&"enemy_alien_die": 3,
	&"enemy_squidle_attack": 3,
	&"enemy_squidle_hit": 3,
	&"enemy_squidle_die": 3,
	&"enemy_blue_demon_attack": 3,
	&"enemy_pigeon_hit": 3,
	&"enemy_pigeon_die": 3,
	&"enemy_bunny_attack": 3,
	&"enemy_bunny_hit": 3,
}


## Silaha göre normal saldırı sesi (Player.weapon().id).
static func attack_sound(weapon_id: String) -> StringName:
	match weapon_id:
		"bow":
			return &"bow_shot"
		"staff":
			return &"staff_cast"
	return &"swing"


## Özel güce göre ses (Player.skill().id).
static func skill_sound(skill_id: String) -> StringName:
	match skill_id:
		"frost_fan":
			return &"frost_fan"
		"meteor":
			return &"meteor"
	return &"skill"


## Düşman türüne göre olay sesi: `event` "attack", "hit" ya da "die". O türün
## kendi sesi yoksa genel ses (saldırıda hiç ses yok) döner.
static func enemy_sound(kind: String, event: String) -> StringName:
	var own := StringName("enemy_%s_%s" % [kind, event])
	if SOUNDS.has(own):
		return own
	match event:
		"hit":
			return &"hit"
		"die":
			return &"enemy_die"
	return &""


static func names() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in SOUNDS:
		out.append(key)
	return out


static func has(sound: StringName) -> bool:
	return SOUNDS.has(sound)


static func path(sound: StringName) -> String:
	return "%s%s.wav" % [DIR, sound]


## Sesin çeşit sayısı (en az 1).
static func variant_count(sound: StringName) -> int:
	return int(VARIANTS.get(sound, 1))


## `index`. çeşidin dosyası; 0 asıl dosyadır, 1 `<ad>_2.wav` ve böyle sürer.
static func variant_path(sound: StringName, index: int) -> String:
	if index <= 0:
		return path(sound)
	return "%s%s_%d.wav" % [DIR, sound, index + 1]


## Bir önceki çalınan çeşit (`last`, yoksa -1) dışında rastgele bir çeşit seçer.
## `roll` 0..1 arası rastgele sayıdır (test edilebilsin diye dışarıdan gelir).
static func pick_variant(count: int, last: int, roll: float) -> int:
	if count <= 1:
		return 0
	if last < 0 or last >= count:
		return mini(int(roll * count), count - 1)
	var pick := mini(int(roll * (count - 1)), count - 2)
	return pick + 1 if pick >= last else pick


static func volume_db(sound: StringName) -> float:
	return float(_entry(sound)[VOLUME])


static func pitch_jitter(sound: StringName) -> float:
	return float(_entry(sound)[PITCH_JITTER])


static func min_gap_ms(sound: StringName) -> int:
	return int(_entry(sound)[MIN_GAP_MS])


static func _entry(sound: StringName) -> Array:
	return SOUNDS.get(sound, [0.0, 0.0, 0])
