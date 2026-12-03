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
	&"wave_start": [-5.0, 0.0, 1000],
	&"boss_warning": [-3.0, 0.0, 1500],
	&"victory": [-3.0, 0.0, 2000],
	&"defeat": [-4.0, 0.0, 2000],
	&"coin": [-6.0, 0.0, 200],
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


static func names() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in SOUNDS:
		out.append(key)
	return out


static func has(sound: StringName) -> bool:
	return SOUNDS.has(sound)


static func path(sound: StringName) -> String:
	return "%s%s.wav" % [DIR, sound]


static func volume_db(sound: StringName) -> float:
	return float(_entry(sound)[VOLUME])


static func pitch_jitter(sound: StringName) -> float:
	return float(_entry(sound)[PITCH_JITTER])


static func min_gap_ms(sound: StringName) -> int:
	return int(_entry(sound)[MIN_GAP_MS])


static func _entry(sound: StringName) -> Array:
	return SOUNDS.get(sound, [0.0, 0.0, 0])
