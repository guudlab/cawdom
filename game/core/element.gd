class_name Element
extends RefCounted
## Hasar elementleri ve durum etkileri. Saf veridir.
##
## - Fiziksel: ek etkisi yok.
## - Ateş: hedefi yakar (kısa süre aralıklarla ek hasar).
## - Buz: hedefi üşütür (yürüme hızı düşer).
## Düşmanların her elemente karşı çarpanı EnemyStats.element_multipliers içindedir:
## 1'den büyükse zayıflık, küçükse dirençtir.

enum Kind { PHYSICAL, FIRE, FROST }

## Düşmanın üstündeki durumların bit maskesi (istemcilere eşitlenir, yalnızca görsel).
const FLAG_BURNING: int = 1
const FLAG_CHILLED: int = 2


static func name_of(kind: int) -> String:
	match kind:
		Kind.FIRE:
			return "Ateş"
		Kind.FROST:
			return "Buz"
	return "Fiziksel"


## Bu elementin vuruşu hangi durumu başlatır? (0: hiçbiri)
static func status_flag(kind: int) -> int:
	match kind:
		Kind.FIRE:
			return FLAG_BURNING
		Kind.FROST:
			return FLAG_CHILLED
	return 0
