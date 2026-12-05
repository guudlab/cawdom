class_name HazardMarker
extends Node3D
## Yerdeki tehlike ve yardım alanlarını çizer: çürük mantarın bıraktığı zehir
## bulutları (HuntDirector.clouds) ve vahanın iyileştiren halkası
## (ArenaMap.HEALS). Yalnızca görseldir; hasarı ve iyileşmeyi sunucu verir.

const CLOUD_COLOR: Color = Color(0.55, 0.95, 0.35, 0.34)
const CLOUD_RIM: Color = Color(0.4, 0.85, 0.25, 0.75)
const HEAL_COLOR: Color = Color(0.45, 1.0, 0.75, 0.55)
## Bulut son bu kadar tick'te solar.
const FADE_TICKS: float = 30.0

var _clouds: Array[MeshInstance3D] = []
var _heal: Node3D
var _heal_map: String = ""
var _time: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var fill := GroundFx.disc(Balance.MUSHROOM_BURST_RADIUS, CLOUD_COLOR, 1)
	var rim := GroundFx.ring(Balance.MUSHROOM_BURST_RADIUS - 0.18, Balance.MUSHROOM_BURST_RADIUS, CLOUD_RIM, 0.0, 360.0, 1)
	for i in Balance.POISON_CLOUD_MAX:
		var cloud := GroundFx.node(fill, 0.05)
		cloud.add_child(GroundFx.node(rim, 0.005))
		cloud.visible = false
		add_child(cloud)
		_clouds.append(cloud)


func _process(delta: float) -> void:
	_time += delta
	var hunt := HuntDirector.current
	var on := hunt != null and not DuelDirector.is_on()
	var list: PackedVector3Array = hunt.clouds if on else PackedVector3Array()
	var tick := NetworkTime.tick
	for i in _clouds.size():
		var cloud := _clouds[i]
		var live := i < list.size() and int(list[i].y) > tick
		cloud.visible = live
		if not live:
			continue
		var left := float(int(list[i].y) - tick)
		var puff := 1.0 + 0.06 * sin(_time * 3.0 + float(i))
		var grow := clampf(1.0 - (left - (Balance.POISON_CLOUD_TICKS - 8)) / 8.0, 0.3, 1.0)
		cloud.position = Vector3(list[i].x, 0.05, list[i].z)
		cloud.scale = Vector3.ONE * puff * grow
		cloud.transparency = 1.0 - clampf(left / FADE_TICKS, 0.0, 1.0)
	_update_heal(hunt if on else null)


## Vahanın halkası: bölümün haritası değişince kurulur, hafifçe nabız atar.
func _update_heal(hunt: HuntDirector) -> void:
	var map := HuntChapters.map_name(hunt.chapter) if hunt != null else ""
	if map != _heal_map:
		_heal_map = map
		if _heal != null:
			_heal.queue_free()
			_heal = null
		var zones := ArenaMap.heal_zones(map)
		if not zones.is_empty():
			_heal = Node3D.new()
			add_child(_heal)
			for zone: Dictionary in zones:
				var r: float = zone["radius"]
				var ring := GroundFx.node(GroundFx.ring(r - 0.22, r, HEAL_COLOR, 0.0, 360.0, 1), 0.07)
				ring.position = Vector3(zone["x"], 0.07, zone["z"])
				_heal.add_child(ring)
	if _heal != null:
		var pulse := 1.0 + 0.03 * sin(_time * 2.4)
		for ring in _heal.get_children():
			(ring as Node3D).scale = Vector3(pulse, 1.0, pulse)
