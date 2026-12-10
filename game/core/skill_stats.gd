class_name SkillStats
extends RefCounted
## Kahramanın özel gücünün sayıları. Her kahramanın kendi gücü vardır:
##   Şövalye: Dönen darbe (çevresindeki herkese vurur).
##   Okçu: Buz yelpazesi (önüne yelpaze gibi açılan buz okları).
##   Büyücü: Meteor (uzaktaki hedefe büyük ateş patlaması).
##   Barbar: Öfke Sıçrayışı (nişan noktasına sıçrar, indiği yerin çevresine vurur).
##   Gölge: Gölge Atılışı (nişan yönüne atılır, yolundaki herkese vurur).
## Hasarın ve isabetin sahibi sunucudur (CombatServer.resolve_skill).
##
## PLACEHOLDER: Kahraman başına tek, sabit güç; bekleme süreleri aynı. Güç seçimi
## ve seviyeleri Faz 4'te gelecek.

enum Shape {
	NOVA,    ## Karakterin çevresinde daire.
	FAN,     ## Yelpaze gibi açılan oklar; her ok çizgideki ilk düşmana vurur.
	METEOR,  ## Nişan noktasında büyük alan.
	LEAP,    ## Karakter nişan noktasına sıçrar; indiği yerde daire.
	DASH,    ## Karakter nişan yönüne atılır; yolundaki şerit.
}

var id: String = ""
var name: String = ""
var shape: Shape = Shape.NOVA
var element: int = Element.Kind.PHYSICAL
var damage: int = 1
var cooldown_ticks: int = Balance.SKILL_COOLDOWN_TICKS
## NOVA ve METEOR: alanın yarıçapı. FAN: her okun yarı genişliği.
var radius: float = 1.0
## FAN ve METEOR: menzil.
var attack_range: float = 0.0
## FAN: ok sayısı ve yelpazenin yarım açısı (derece).
var projectiles: int = 1
var spread_half_angle_deg: float = 0.0
## METEOR ve LEAP: konide düşman yoksa önündeki bu uzaklığa düşer.
var fallback_distance: float = 0.0
## LEAP ve DASH: karakterin hareketi kaç tick sürer (bkz. SkillMotion).
var motion_ticks: int = 0


static func spin() -> SkillStats:
	var s := SkillStats.new()
	s.id = "spin"
	s.name = "Dönen darbe"
	s.shape = Shape.NOVA
	s.element = Element.Kind.PHYSICAL
	s.damage = Balance.SKILL_DAMAGE
	s.radius = Balance.SKILL_RADIUS
	return s


static func frost_fan() -> SkillStats:
	var s := SkillStats.new()
	s.id = "frost_fan"
	s.name = "Buz yelpazesi"
	s.shape = Shape.FAN
	s.element = Element.Kind.FROST
	s.damage = Balance.FAN_ARROW_DAMAGE
	s.radius = Balance.BOW_WIDTH
	s.attack_range = Balance.BOW_RANGE
	s.projectiles = Balance.FAN_ARROWS
	s.spread_half_angle_deg = Balance.FAN_SPREAD_HALF_ANGLE_DEG
	return s


static func meteor() -> SkillStats:
	var s := SkillStats.new()
	s.id = "meteor"
	s.name = "Meteor"
	s.shape = Shape.METEOR
	s.element = Element.Kind.FIRE
	s.damage = Balance.METEOR_DAMAGE
	s.radius = Balance.METEOR_RADIUS
	s.attack_range = Balance.METEOR_RANGE
	s.fallback_distance = Balance.METEOR_FALLBACK_DISTANCE
	return s


## LEAP: menzil en uzak sıçrayış, yarıçap iniş alanı.
static func leap() -> SkillStats:
	var s := SkillStats.new()
	s.id = "leap"
	s.name = "Öfke Sıçrayışı"
	s.shape = Shape.LEAP
	s.element = Element.Kind.PHYSICAL
	s.damage = Balance.LEAP_DAMAGE
	s.radius = Balance.LEAP_RADIUS
	s.attack_range = Balance.LEAP_RANGE
	s.fallback_distance = Balance.LEAP_FALLBACK_DISTANCE
	s.motion_ticks = Balance.LEAP_TICKS
	return s


## DASH: menzil atılışın uzunluğu, yarıçap şeridin yarı genişliği.
static func shadow_dash() -> SkillStats:
	var s := SkillStats.new()
	s.id = "shadow_dash"
	s.name = "Gölge Atılışı"
	s.shape = Shape.DASH
	s.element = Element.Kind.PHYSICAL
	s.damage = Balance.DASH_DAMAGE
	s.radius = Balance.DASH_HALF_WIDTH
	s.attack_range = Balance.DASH_RANGE
	s.cooldown_ticks = Balance.DASH_COOLDOWN_TICKS
	s.motion_ticks = Balance.DASH_TICKS
	return s


## Kahramanın gücü (HeroCatalog sırası). Bilinmeyen kahraman dönen darbeyi kullanır.
static func for_hero(hero: int) -> SkillStats:
	match hero:
		1:
			return _FAN
		2:
			return _METEOR
		3:
			return _LEAP
		4:
			return _DASH
	return _SPIN


## Karakter güçle birlikte yer değiştirir mi (sıçrayış, atılış)?
func moves() -> bool:
	return shape == Shape.LEAP or shape == Shape.DASH


## Yelpazedeki `index`. okun yönü: `center` yönünden eşit aralıklarla açılır.
static func fan_direction(center: Vector3, index: int, count: int, half_angle_deg: float) -> Vector3:
	var flat := Vector3(center.x, 0.0, center.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3(0.0, 0.0, -1.0)
	flat = flat.normalized()
	var t := 0.5 if count <= 1 else float(index) / float(count - 1)
	return flat.rotated(Vector3.UP, deg_to_rad(lerpf(-half_angle_deg, half_angle_deg, t)))


static var _SPIN: SkillStats = spin()
static var _FAN: SkillStats = frost_fan()
static var _METEOR: SkillStats = meteor()
static var _LEAP: SkillStats = leap()
static var _DASH: SkillStats = shadow_dash()
