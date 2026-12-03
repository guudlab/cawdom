extends Node
## Arka plan müziğini çalar (autoload: `Music`). Kullanım: `Music.play(&"hunt")`.
##
## İki oynatıcı arasında yumuşak geçiş (crossfade) yapar; aynı parça tekrar
## istenirse hiçbir şey olmaz. Ayarlardan müzik kapatılırsa sesi kısılıp durur,
## açılınca istenen parça baştan başlar. Ekransız süreçte (sunucu, test botu)
## hiçbir şey çalmaz.

## Bir parça gerçekten çalmaya başladığında yayılır (test ve araçlar için).
signal started(track: StringName)

## Yeni parçanın sesinin açılma, eskisinin kısılma süresi (saniye).
const FADE_SECONDS: float = 1.2
## Tamamen kısık sayılan düzey.
const SILENT_DB: float = -60.0

var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
## Şu an önde (sesi açılan) oynatıcının sırası.
var _front: int = 0
## İstenen parça; müzik kapalıyken de hatırlanır.
var _wanted: StringName = MusicCatalog.NONE
## Önde çalan parça.
var _playing: StringName = MusicCatalog.NONE
var _enabled: bool = false
var _tweens: Array[Tween] = [null, null]


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_enabled = true
	# Oyun duraklatılsa da müzik sürsün.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for track in MusicCatalog.names():
		var stream := load(MusicCatalog.path(track)) as AudioStream
		if stream != null:
			_streams[track] = stream
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)


## İstenen parçayı çalar (zaten çalıyorsa dokunmaz). NONE müziği susturur.
func play(track: StringName) -> void:
	_wanted = track
	_apply()


## Şu an duyulan parça; müzik kapalıysa ya da susmuşsa NONE.
func current() -> StringName:
	return _playing


func _process(_delta: float) -> void:
	if not _enabled:
		return
	# Ayar menüden değiştirilince bir sonraki karede uygulanır.
	var want := _wanted if LocalProfile.music else MusicCatalog.NONE
	if want != _playing:
		_apply()


func _apply() -> void:
	if not _enabled:
		return
	var want := _wanted if LocalProfile.music else MusicCatalog.NONE
	if want == _playing:
		return
	var stream: AudioStream = _streams.get(want)
	if want != MusicCatalog.NONE and stream == null:
		return
	# Öndeki parça kısılarak susar.
	_fade(_front, SILENT_DB, true)
	_playing = want
	if want == MusicCatalog.NONE:
		return
	_front = 1 - _front
	var player := _players[_front]
	player.stream = stream
	player.volume_db = SILENT_DB
	player.play()
	_fade(_front, MusicCatalog.volume_db(want), false)
	started.emit(want)


func _fade(index: int, target_db: float, stop_after: bool) -> void:
	var player := _players[index]
	if _tweens[index] != null and _tweens[index].is_valid():
		_tweens[index].kill()
	if not player.playing:
		return
	var tween := create_tween()
	tween.tween_property(player, "volume_db", target_db, FADE_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if stop_after else Tween.EASE_IN)
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[index] = tween
