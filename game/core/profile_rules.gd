class_name ProfileRules
extends RefCounted
## Oyuncunun görünüm bilgilerini (ad, kahraman) temizler. İstemciden gelen her
## şey gibi güvenilmez girdidir; sunucu bu fonksiyonlardan geçirmeden kullanmaz.
## Saf fonksiyonlardır.

const NAME_MAX_LENGTH: int = 12


## Adı gösterilebilir hale getirir: satır sonu ve denetim karakterleri atılır,
## baştaki ve sondaki boşluklar kırpılır, uzunluk sınırlanır. Boş kalabilir
## (o zaman arayüz kahramanın adını gösterir).
static func clean_name(raw: String) -> String:
	var out := ""
	for i in raw.length():
		var code := raw.unicode_at(i)
		# Denetim karakterleri ve yön değiştiren görünmez işaretler alınmaz.
		if code < 32 or code == 127 or (code >= 0x200B and code <= 0x202E) or code == 0xFEFF:
			continue
		out += raw[i]
	out = out.strip_edges()
	if out.length() > NAME_MAX_LENGTH:
		out = out.substr(0, NAME_MAX_LENGTH).strip_edges()
	return out


## Geçersiz kahraman kimliğini ilk kahramana çevirir.
static func clean_hero(hero: int) -> int:
	return hero if HeroCatalog.is_valid(hero) else 0
