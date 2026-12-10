class_name WeaponStats
extends RefCounted
## Bir silahın sayıları. Silah, seçilen kahramana bağlıdır (Şövalye kılıç, Okçu
## yay, Büyücü ateş asası). Saldırının kuralları CombatRules'tadır; isabeti ve
## hasarı yalnızca sunucu hesaplar, istemci aynı sayılarla yalnızca efekti çizer.
##
## PLACEHOLDER: Kahraman başına tek, sabit silah. Ekipman ve silah seviyeleri
## oyun sistemleri fazında (Faz 4) gelecek.

enum Shape {
	ARC,    ## Önündeki yay (yakın dövüş).
	LINE,   ## Düz bir çizgide ilk düşmana isabet eden atış (ok).
	BLAST,  ## Hedefin bulunduğu noktada patlayan alan (büyü).
}

var id: String = ""
var name: String = ""
var shape: Shape = Shape.ARC
var element: int = Element.Kind.PHYSICAL
var damage: int = 1
var cooldown_ticks: int = 1
## ARC: menzil. LINE: atış uzunluğu. BLAST: nişan alınabilecek en uzak nokta.
var attack_range: float = 1.0
## ARC: yarım açı (derece).
var half_angle_deg: float = 45.0
## LINE: atışın yarı genişliği. BLAST: patlama yarıçapı.
var width: float = 0.3
## LINE ve BLAST: otomatik nişanın baktığın yöne göre yarım açısı (derece).
## Telefonda hassas nişan zor olduğu için koni içindeki en yakın düşmana nişan alınır.
var aim_half_angle_deg: float = 0.0
## BLAST: konide düşman yoksa büyü önündeki bu uzaklığa düşer.
var fallback_distance: float = 0.0


static func sword() -> WeaponStats:
	var w := WeaponStats.new()
	w.id = "sword"
	w.name = "Kılıç"
	w.shape = Shape.ARC
	w.element = Element.Kind.PHYSICAL
	w.damage = Balance.SWORD_DAMAGE
	w.cooldown_ticks = Balance.SWORD_COOLDOWN_TICKS
	w.attack_range = Balance.MELEE_RANGE
	w.half_angle_deg = Balance.MELEE_HALF_ANGLE_DEG
	return w


static func bow() -> WeaponStats:
	var w := WeaponStats.new()
	w.id = "bow"
	w.name = "Buz yayı"
	w.shape = Shape.LINE
	w.element = Element.Kind.FROST
	w.damage = Balance.BOW_DAMAGE
	w.cooldown_ticks = Balance.BOW_COOLDOWN_TICKS
	w.attack_range = Balance.BOW_RANGE
	w.width = Balance.BOW_WIDTH
	w.aim_half_angle_deg = Balance.RANGED_AIM_HALF_ANGLE_DEG
	return w


static func staff() -> WeaponStats:
	var w := WeaponStats.new()
	w.id = "staff"
	w.name = "Ateş asası"
	w.shape = Shape.BLAST
	w.element = Element.Kind.FIRE
	w.damage = Balance.STAFF_DAMAGE
	w.cooldown_ticks = Balance.STAFF_COOLDOWN_TICKS
	w.attack_range = Balance.STAFF_RANGE
	w.width = Balance.STAFF_BLAST_RADIUS
	w.aim_half_angle_deg = Balance.RANGED_AIM_HALF_ANGLE_DEG
	w.fallback_distance = Balance.STAFF_FALLBACK_DISTANCE
	return w


## Barbarın iki elli baltası: geniş yay, ağır ama yavaş vuruş.
static func axe() -> WeaponStats:
	var w := WeaponStats.new()
	w.id = "axe"
	w.name = "Savaş baltası"
	w.shape = Shape.ARC
	w.element = Element.Kind.PHYSICAL
	w.damage = Balance.AXE_DAMAGE
	w.cooldown_ticks = Balance.AXE_COOLDOWN_TICKS
	w.attack_range = Balance.AXE_RANGE
	w.half_angle_deg = Balance.AXE_HALF_ANGLE_DEG
	return w


## Gölgenin ikiz bıçakları: kısa menzil, çok hızlı ama hafif vuruş.
static func knives() -> WeaponStats:
	var w := WeaponStats.new()
	w.id = "knives"
	w.name = "İkiz bıçaklar"
	w.shape = Shape.ARC
	w.element = Element.Kind.PHYSICAL
	w.damage = Balance.KNIFE_DAMAGE
	w.cooldown_ticks = Balance.KNIFE_COOLDOWN_TICKS
	w.attack_range = Balance.KNIFE_RANGE
	w.half_angle_deg = Balance.KNIFE_HALF_ANGLE_DEG
	return w


## Kahramanın silahı (HeroCatalog sırası). Bilinmeyen kahraman kılıç kullanır.
static func for_hero(hero: int) -> WeaponStats:
	match hero:
		1:
			return _BOW
		2:
			return _STAFF
		3:
			return _AXE
		4:
			return _KNIVES
	return _SWORD


static var _SWORD: WeaponStats = sword()
static var _BOW: WeaponStats = bow()
static var _STAFF: WeaponStats = staff()
static var _AXE: WeaponStats = axe()
static var _KNIVES: WeaponStats = knives()
