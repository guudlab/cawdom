class_name VisualSmooth
extends RefCounted
## Görsel yumuşatma yardımcıları. Oyun durumu tick'lerle (saniyede 30) değişir;
## ekran ise saniyede 60-120 kare çizer. Durumu doğrudan ekrana yazmak dönüşte
## ani sıçrama, koşu/bekleme animasyonunda titreme olarak görünür. Bunlar
## yalnızca görünüşü yumuşatır; sunucu otoriter kurallar etkilenmez.

## Dönüşün hedefe yaklaşma hızı (1/sn). 18: ~0,13 sn'de yolun %90'ı.
const TURN_RATE: float = 18.0


## `current` açısını `target` açısına kare süresinden bağımsız biçimde yaklaştırır.
static func turn(current: float, target: float, delta: float, rate: float = TURN_RATE) -> float:
	if delta <= 0.0:
		return current
	return lerp_angle(current, target, 1.0 - exp(-rate * delta))


## Hız ölçümünü yumuşatır (kare kare konum farkı tick sınırlarında zıplar).
static func ease_value(current: float, target: float, delta: float, rate: float) -> float:
	if delta <= 0.0:
		return current
	return lerpf(current, target, 1.0 - exp(-rate * delta))
