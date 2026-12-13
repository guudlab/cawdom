extends Node
## Ses efektlerini çalar (autoload: `Sfx`). Kullanım: `Sfx.play(&"ui_tap")`.
##
## Sesler SfxCatalog'da tanımlıdır. Birden çok çeşidi olan seste (ör. düşman
## sesleri) her çalışta başka bir çeşit rastgele seçilir; aynısı art arda gelmez. Küçük bir oynatıcı havuzu kullanır; aynı ses
## art arda çok sık istenirse fazlası atlanır (bkz. SfxLimiter). Ayarlardan ses
## kapatıldıysa ve ekransız süreçte (sunucu, test botu) hiçbir şey çalmaz.
##
## iOS'ta oyunun sesi telefonun sessiz anahtarına uyar: anahtar sessizdeyse
## efektler duyulmaz.

## Bir ses gerçekten çalmaya başladığında yayılır (test ve araçlar için).
signal played(sound: StringName)

const POOL_SIZE: int = 14

## Ad -> o sesin çeşitleri (AudioStream dizisi).
var _streams: Dictionary[StringName, Array] = {}
## Ad -> son çalınan çeşidin sırası.
var _last: Dictionary[StringName, int] = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _limiter: SfxLimiter = SfxLimiter.new()
var _enabled: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_enabled = true
	for sound in SfxCatalog.names():
		var variants: Array[AudioStream] = []
		for i in SfxCatalog.variant_count(sound):
			var stream := load(SfxCatalog.variant_path(sound, i)) as AudioStream
			if stream != null:
				variants.append(stream)
		if not variants.is_empty():
			_streams[sound] = variants
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## Sesi çalar. `gain_db` o çalışa özel ek düzeydir (ör. uzaktaki bir olay için
## eksi değer). Bilinmeyen ad sessizce yok sayılır.
func play(sound: StringName, gain_db: float = 0.0) -> void:
	if not _enabled or not LocalProfile.sound:
		return
	var variants: Array = _streams.get(sound, [])
	if variants.is_empty():
		return
	if not _limiter.allow(sound, Time.get_ticks_msec(), SfxCatalog.min_gap_ms(sound)):
		return
	var index := SfxCatalog.pick_variant(variants.size(), _last.get(sound, -1), randf())
	_last[sound] = index
	var player := _free_player()
	player.stream = variants[index]
	player.volume_db = SfxCatalog.volume_db(sound) + gain_db
	var jitter := SfxCatalog.pitch_jitter(sound)
	player.pitch_scale = 1.0 + randf_range(-jitter, jitter)
	player.play()
	played.emit(sound)


## Boştaki ilk oynatıcı; hepsi doluysa sıradaki (en eski) yeniden kullanılır.
func _free_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	_next = (_next + 1) % _players.size()
	return _players[_next]
