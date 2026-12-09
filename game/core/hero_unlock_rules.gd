class_name HeroUnlockRules
extends RefCounted
## Kahraman kilidi (Kaan, 2026-12-10): Şövalye baştan açık, diğerleri Mavi Tüy
## ile açılır. Fiyat data/heroes.json "unlock_feathers" alanındadır
## (PLACEHOLDER: Okçu 50, Büyücü 120; Sezon Yolu'nun ücretsiz yolu bir sezonda
## 230 Mavi Tüy verir).
## Açılan kahramanlar kayıtta `heroes_unlocked` dizisinde durur. Bu özellikten
## önce oynanmış (XP'si olan) kahraman açık sayılır ki emek kaybolmasın.
## Saf fonksiyonlardır.


## Kahramanın Mavi Tüy fiyatı (0 = baştan açık).
static func price(hero: int) -> int:
	return maxi(0, int(HeroCatalog.entry(hero).get("unlock_feathers", 0)))


static func is_unlocked(progress: Dictionary, hero: int) -> bool:
	if not HeroCatalog.is_valid(hero):
		return false
	if price(hero) <= 0:
		return true
	# Kilit listesi olmayan kayıt (henüz gelmedi ya da Nakama sunucusu) her
	# kahramanı açık sayar; cihaz kaydı (TestSave) bu alanı hep yazar.
	if not progress.has("heroes_unlocked"):
		return true
	var hero_id := HeroCatalog.id_of(hero)
	var unlocked: Variant = progress["heroes_unlocked"]
	if unlocked is Array and (unlocked as Array).has(hero_id):
		return true
	return LootRules.hero_xp(progress, hero_id) > 0


## Açmaya engel varsa nedeni, yoksa "".
static func problem(progress: Dictionary, hero: int) -> String:
	if not HeroCatalog.is_valid(hero):
		return "Böyle bir kahraman yok"
	if is_unlocked(progress, hero):
		return "Bu kahraman zaten açık"
	if WalletRules.amount(progress, "feathers") < price(hero):
		return "Yeterli Mavi Tüy yok"
	return ""


## Seçili kahraman kilitliyse ilk açık kahramana döner.
static func usable(progress: Dictionary, hero: int) -> int:
	return hero if is_unlocked(progress, hero) else 0
