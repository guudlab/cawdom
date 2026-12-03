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
static func track_for(in_game: bool, phase: int, boss_wave: bool, results: bool) -> StringName:
	if not in_game:
		return LOBBY
	if results or phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT:
		return RESULTS
	if boss_wave and (phase == HuntRules.Phase.FIGHT or phase == HuntRules.Phase.INTERMISSION):
		return BOSS
	return HUNT
