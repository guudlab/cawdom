class_name Enemy
extends Node3D
## Tüm düşmanların ortak tabanı. Can ve etkinlik sunucuya aittir ve
## StateSynchronizer ile istemcilere eşitlenir; istemcide hasar kodu çalışmaz.

signal damaged(amount: int, health_left: int)

## Eşitlenen durum.
var health: int = 0
## Etkin olmayan düşman sahnede durur ama görünmez ve hedef alınamaz.
## Düşmanlar çalışma anında oluşturulmaz; hazır havuzdan etkinleştirilir.
var active: bool = false:
	set(value):
		active = value
		if value:
			_inactive_ticks = 0
			if has_meta(SYNC_PAUSED):
				remove_meta(SYNC_PAUSED)

## Sunucuda bu kadar tick boyunca etkin olmayan düşman durum eşitlemesinden
## çıkar (bkz. NetworkHistoryServer._record_sync_state). Havuzdaki onlarca pasif
## düşmanı her tick kaydedip göndermek sunucu süresinin üçte birini yiyordu.
## Bekleme, istemcilerin "active = false" değerini birkaç tam durumla
## (her 24 tick) kesin almasını sağlar; düşman yeniden doğunca hemen geri döner
## ve tüm özellikleri gönderilir.
const SYNC_PAUSE_TICKS := 90
const SYNC_PAUSED := &"netfox_sync_paused"
var _inactive_ticks: int = 0

## Eşitlenen durum etkileri (Element.FLAG_*). Yalnızca görsel içindir; etkinin
## kendisini sunucu yürütür.
var status_flags: int = 0

## Sunucuda toplam alınan hasar (doğrulama testleri için).
var total_damage_taken: int = 0

# Yalnızca sunucu: durum etkilerinin bittiği tick'ler ve yakan oyuncu.
var burn_start: int = -100000
var burn_until: int = -100000
var burn_by: int = 0
var chill_until: int = -100000


func _ready() -> void:
	add_to_group(&"enemies")
	NetworkTime.on_tick.connect(_update_sync_pause)
	if DisplayServer.get_name() != "headless":
		var fx := StatusFx.new()
		fx.enemy = self
		add_child(fx)


func _update_sync_pause(_delta: float, _tick: int) -> void:
	if active or not multiplayer.is_server() or has_meta(SYNC_PAUSED):
		return
	_inactive_ticks += 1
	if _inactive_ticks >= SYNC_PAUSE_TICKS:
		set_meta(SYNC_PAUSED, true)


func max_health() -> int:
	return 1


func radius() -> float:
	return 0.5


## Bu elementin hasar çarpanı (zayıflık > 1, direnç < 1).
func element_multiplier(_element: int) -> float:
	return 1.0


## Üşüdüğündeki hız çarpanı.
func chill_factor() -> float:
	return Balance.CHILL_SPEED_FACTOR


## Yalnızca sunucu: elementin durum etkisini başlatır ya da süresini yeniler.
func apply_element(element: int, tick: int, by_peer: int) -> void:
	if not multiplayer.is_server() or not is_targetable():
		return
	match element:
		Element.Kind.FIRE:
			if not StatusRules.is_active(burn_until, tick):
				burn_start = tick
			burn_until = StatusRules.refresh(burn_until, tick, Balance.BURN_TICKS)
			burn_by = by_peer
		Element.Kind.FROST:
			chill_until = StatusRules.refresh(chill_until, tick, Balance.CHILL_TICKS)
	status_flags = StatusRules.flags(burn_until, chill_until, tick)


## Yalnızca sunucu: durum etkilerini temizler (doğma, ölme, havuza dönme).
func clear_status() -> void:
	burn_start = -100000
	burn_until = -100000
	burn_by = 0
	chill_until = -100000
	status_flags = 0


## Yalnızca sunucu: canın inebileceği en düşük değer (0: ölebilir). Eğitim
## Avı'nın öğretici canavarı öğretici sürerken ölmesin diye.
var min_health: int = 0


func is_targetable() -> bool:
	return active and health > 0


## Yalnızca sunucu çağırır.
func take_damage(amount: int) -> void:
	if not multiplayer.is_server() or not is_targetable() or amount <= 0:
		return
	amount = maxi(1, roundi(float(amount) * damage_taken_scale()))
	health = maxi(min_health, health - amount)
	total_damage_taken += amount
	damaged.emit(amount, health)
	_on_damaged()


## Alınan hasarın çarpanı (Kalkanlı elit: < 1).
func damage_taken_scale() -> float:
	return 1.0


func _on_damaged() -> void:
	pass
