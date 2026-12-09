class_name RewardBurst
extends Control
## Ödül açılınca bir kez oynayan ışık patlaması: ortada parlayan bir hale ve
## dışa doğru açılıp sönen bir halka. Parçacık değildir; tek bir _draw ile çizilir.
## Ortası kontrolün ortasıdır; boyutu yalnızca konum içindir.

const SECONDS: float = 0.55

var color: Color = Color(1.0, 0.9, 0.55)
var reach: float = 160.0
var _t: float = 1.0


func _init(burst_color: Color = Color(1.0, 0.9, 0.55), burst_reach: float = 160.0) -> void:
	color = burst_color
	reach = burst_reach
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Patlamayı baştan oynatır.
func play() -> void:
	if LocalProfile.reduce_effects:
		return
	_t = 0.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_t = minf(_t + delta / SECONDS, 1.0)
	queue_redraw()
	if _t >= 1.0:
		set_process(false)


func _draw() -> void:
	if _t >= 1.0:
		return
	var center := size * 0.5
	var ease_out := 1.0 - pow(1.0 - _t, 3.0)
	var fade := 1.0 - _t
	# Hale: önce büyür, sonra söner.
	var halo := reach * (0.35 + 0.45 * ease_out)
	for step in 5:
		var k := float(step + 1) / 5.0
		draw_circle(center, halo * (1.0 - k * 0.75), Color(color.lightened(0.35), 0.16 * fade))
	# Halka: dışa açılırken incelir.
	var ring := reach * (0.25 + 0.95 * ease_out)
	draw_arc(center, ring, 0.0, TAU, 64, Color(Color.WHITE, 0.85 * fade), maxf(10.0 * fade, 1.0), true)
	draw_arc(center, ring * 0.92, 0.0, TAU, 64, Color(color, 0.6 * fade), maxf(6.0 * fade, 1.0), true)
