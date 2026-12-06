class_name MusicCatalog
extends RefCounted
## Oyundaki müzik parçaları ve hangi ekranda hangisinin çalacağı. Saf veridir;
## müziği `Music` çalar.
##
## Parçalar ElevenLabs Music ile üretildi (istemler: docs/ses.md). Hepsi döngü
## olarak çalar; ses düzeyleri efektlerin altında kalacak şekilde kısıktır.

const DIR: String = "res://assets/audio/music/"

const LOBBY: StringName = &"lobby"
const HUNT: StringName = &"hunt"
const BOSS: StringName = &"boss"
const RESULTS: StringName = &"results"
## Hiçbir parça çalmasın.
const NONE: StringName = &""

## Ad -> ses düzeyi (dB). Dosyalar -16 LUFS'e eşitlenmiştir.
const TRACKS: Dictionary = {
	LOBBY: -9.0,
	HUNT: -11.0,
	BOSS: -10.0,
	RESULTS: -10.0,
	# Bölümlere özel av ve boss müzikleri (harita adına göre; orman yukarıdakileri çalar).
	&"hunt_marsh": -11.0,
	&"boss_marsh": -10.0,
	&"hunt_frost": -11.0,
	&"boss_frost": -10.0,
	&"hunt_canyon": -11.0,
	&"boss_canyon": -10.0,
	&"hunt_desert": -11.0,
	&"boss_desert": -10.0,
	&"hunt_grove": -11.0,
	&"boss_grove": -10.0,
	&"hunt_crater": -11.0,
	&"boss_crater": -10.0,
	&"hunt_glacier": -11.0,
}
## Kendi parçası henüz olmayan haritalar başka bir haritanın parçasını çalar
## (ElevenLabs kotası dolduğu için; parça gelince buradan silinir).
const BORROW: Dictionary = {
	&"boss_glacier": &"boss_frost",
	&"hunt_farm": &"hunt_grove",
	&"boss_farm": &"boss_grove",
	&"hunt_throne": &"hunt_canyon",
	&"boss_throne": &"boss_canyon",
	# Karga Kulesi (şeytani kule tepesi): kanyonun ateşli parçaları.
	&"hunt_abyss": &"hunt_canyon",
	&"boss_abyss": &"boss_canyon",
}


static func names() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: StringName in TRACKS:
		out.append(key)
	return out


static func has(track: StringName) -> bool:
	return TRACKS.has(track)


static func path(track: StringName) -> String:
	return "%s%s.ogg" % [DIR, track]


static func volume_db(track: StringName) -> float:
	return float(TRACKS.get(track, 0.0))


## O anki ekrana göre çalması gereken parça. `in_game` false ise lobidedir;
## `results` sonuç ekranının açık olduğunu söyler. Av bitince (zafer/yenilgi)
## sonuç müziği, boss dalgasında (ara dahil, uyarı sesinden sonra) boss müziği,
## geri kalan her an av müziği çalar.
##
## `map_name` bölümün haritasıdır (HuntChapters.map_name): her haritanın kendi
## av ve boss müziği varsa o çalar ("hunt_marsh" gibi), yoksa genel parça.
static func track_for(in_game: bool, phase: int, boss_wave: bool, results: bool,
		map_name: String = "forest") -> StringName:
	if not in_game:
		return LOBBY
	if results or phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT:
		return RESULTS
	if boss_wave and (phase == HuntRules.Phase.FIGHT or phase == HuntRules.Phase.INTERMISSION):
		return for_map(BOSS, map_name)
	return for_map(HUNT, map_name)


## Genel parçanın (HUNT ya da BOSS) bu haritaya özel sürümü; yoksa kendisi.
static func for_map(track: StringName, map_name: String) -> StringName:
	var themed := StringName("%s_%s" % [track, map_name])
	if TRACKS.has(themed):
		return themed
	return BORROW.get(themed, track)
