class_name RemoteSmoother
extends Node
## Başka oyuncuların (ve onların yapay zekâ arkadaşlarının) karakterini ekranda
## akıcı gösterir: anlık görüntü ara değerlemesi (snapshot interpolation).
##
## Sorun: bu cihaz başka bir oyuncunun karakterini simüle etmez; sunucudan
## gelen durumu gösterir. Paketler eşit aralıklarla gelmez (mobil ağda
## gecikme oynar): bazı karelerde iki tick birden gelir, bazılarında hiç
## gelmez. netfox'un TickInterpolator'ı yalnızca son iki tick arasında ara
## değer bulduğu için karakter bir an durup sonra sıçrar; kaçan ya da koşan
## rakip "takılıyor" gibi görünür.
##
## Çözüm: gelen her durum sunucu tick'iyle bir tampona yazılır ve karakter,
## yerel saatle düzgün ilerleyen bir "gösterim tick'inde" (en yeni durumun
## biraz gerisinde) iki durum arasında ara değerle çizilir. Gerideki pay,
## ölçülen ağ titremesine göre kendini ayarlar (genelde 1-3 tick, 33-100 ms).
##
## Yalnızca görseldir: konum her tick döngüsünden önce netfox tarafından gerçek
## değerine döndürülür (InterpolationServer hedef durumu); kurallar, isabet ve
## sunucu otoritesi değişmez. Yerel oyuncunun kendi karakteri (tahminli) ve
## sunucunun kendi ürettiği botlar bu düğümü kullanmaz.

## Tamponda tutulan en fazla durum.
const MAX_SAMPLES: int = 32
## Gösterimin en yeni durumun gerisinde kalacağı en az ve en çok pay (tick).
const MIN_DELAY: float = 1.2
const MAX_DELAY: float = 5.0
## Titreme payı çarpanı: pay = MIN_DELAY + JITTER_SCALE * ölçülen titreme.
const JITTER_SCALE: float = 2.0
## Gecikme ölçümünün yumuşatılması (her yeni durumda alınan oran).
const OFFSET_EASE: float = 0.06
## Tampon bittiyse en fazla bu kadar tick ileri tahmin edilir, sonra durur.
const MAX_EXTRAPOLATE: float = 2.0
## Bir tick'te bundan uzun yer değiştirme ışınlanmadır (doğuş): ara değer yok.
const TELEPORT_DISTANCE: float = 3.0

@export var player: Player

## `--no-remote-smooth`: karşılaştırma ölçümü için kapatır (tools/motion_probe.gd).
static var disabled: bool = OS.get_cmdline_user_args().has("--no-remote-smooth")

var _ticks: PackedInt32Array = []
var _positions: PackedVector3Array = []
var _offset: float = 0.0
var _jitter: float = 0.0
var _has_offset: bool = false
var _active: bool = false
var _spawn_serial: int = -1


func _ready() -> void:
	if player == null:
		player = get_parent() as Player
	if player == null or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	NetworkTime.after_tick_loop.connect(_record)


## Bu karakter bu cihazda yumuşatılmalı mı?
func _wanted() -> bool:
	if disabled or player.peer_id == 0 or player.is_local() or not InterpolationServer.is_server_enabled():
		return false
	var peer := multiplayer.multiplayer_peer
	if peer == null or peer is OfflineMultiplayerPeer:
		return false
	if multiplayer.is_server():
		# Sunucuda yalnızca başka cihazdaki gerçek oyuncu: girdisi ağdan geç ve
		# düzensiz gelir. Sunucunun kendi botlarının girdisi her tick hazırdır.
		return player.peer_id > 0
	return true


func _set_active(active: bool) -> void:
	if active == _active:
		return
	_active = active
	# Etkinken netfox'un iki tick'lik ara değeri kapalıdır (konumu bu düğüm
	# yazar). Kayıt sürer: gerçek konum her tick döngüsünden önce geri gelir.
	if InterpolationServer.has_subject(player):
		InterpolationServer.set_enabled(player, not active)
	_clear()


func _clear() -> void:
	_ticks.clear()
	_positions.clear()
	_has_offset = false
	_jitter = 0.0


func _record() -> void:
	_set_active(_wanted())
	if not _active:
		return
	if player.spawn_serial != _spawn_serial:
		_spawn_serial = player.spawn_serial
		_clear()
	var now := NetworkTime.tick
	var age := player.rollback_synchronizer.get_last_known_state()
	if age < 0:
		return
	var tick := now - age
	var position := player.position
	var count := _ticks.size()
	if count > 0:
		var last := _ticks[count - 1]
		if tick <= last:
			if tick == last:
				# Aynı tick için düzeltilmiş durum (ör. sunucuda geç gelen girdi).
				_positions[count - 1] = position
			return
		if _positions[count - 1].distance_to(position) > TELEPORT_DISTANCE * float(tick - last):
			_clear()
	_ticks.append(tick)
	_positions.append(position)
	if _ticks.size() > MAX_SAMPLES:
		_ticks.remove_at(0)
		_positions.remove_at(0)
	# Bu durum yerel saatin ne kadar gerisinde geldi? Ortalaması gösterim
	# saatini, sapması (titreme) gerideki payı belirler.
	var behind := float(now) + NetworkTime.tick_factor - float(tick)
	if not _has_offset:
		_has_offset = true
		_offset = behind
		_jitter = 0.5
	else:
		var error := behind - _offset
		# Geç gelen paket gerideki payı hemen büyütür, erken gelen yavaşça küçültür.
		_jitter = lerpf(_jitter, absf(error), 0.25 if absf(error) > _jitter else OFFSET_EASE)
		_offset += error * OFFSET_EASE


func _process(_delta: float) -> void:
	if not _active or _ticks.is_empty():
		return
	var delay := clampf(MIN_DELAY + JITTER_SCALE * _jitter, MIN_DELAY, MAX_DELAY)
	# Gösterim saati yerel saatle düzgün ilerler (ölçülen gecikme yavaş değişir).
	var render_tick := float(NetworkTime.tick) + NetworkTime.tick_factor - _offset - delay
	player.position = _sample(render_tick)


func _sample(at: float) -> Vector3:
	var count := _ticks.size()
	if count == 1 or at <= float(_ticks[0]):
		return _positions[0]
	var last := count - 1
	if at >= float(_ticks[last]):
		# Tampon bitti: son hızla kısa bir süre devam et, sonra dur.
		var ahead := minf(at - float(_ticks[last]), MAX_EXTRAPOLATE)
		var span := float(_ticks[last] - _ticks[last - 1])
		var velocity := (_positions[last] - _positions[last - 1]) / maxf(span, 1.0)
		return _positions[last] + velocity * ahead
	# İkili arama yerine sondan geri: gösterim hep en yeni durumlara yakındır.
	var i := last
	while i > 0 and float(_ticks[i - 1]) > at:
		i -= 1
	var a := float(_ticks[i - 1])
	var b := float(_ticks[i])
	var t := (at - a) / maxf(b - a, 0.0001)
	return _positions[i - 1].lerp(_positions[i], clampf(t, 0.0, 1.0))
