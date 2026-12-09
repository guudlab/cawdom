class_name NicknameRules
extends RefCounted
## Takma ad kuralları (GUUDLAB ID). Sunucudaki claim_nickname ile aynı sınırlar:
## 3-12 karakter; harf, rakam, boşluk, alt çizgi, tire ve nokta. "#" etikete
## ayrılmıştır. Ad benzersiz değildir; benzersizliği gizli etiket sağlar
## (Kaan#3447). Küfür süzgeci sunucudadır. Saf fonksiyonlardır.

const MIN_LENGTH: int = 3
const MAX_LENGTH: int = ProfileRules.NAME_MAX_LENGTH

## Zar düğmesinin rastgele ad parçaları (birleşince en çok 12 harf).
const FIRST: Array[String] = ["Cesur", "Kara", "Hızlı", "Gizli", "Neşeli", "Yaman", "Deli", "Bilge", "Altın", "Gece"]
const SECOND: Array[String] = ["Karga", "Kuzgun", "Pençe", "Tüy", "Kanat", "Gaga", "Varis", "Avcı", "Şövalye"]


## Boşlukları sadeleştirir, denetim karakterlerini atar.
static func clean(raw: String) -> String:
	var spaced := RegEx.create_from_string("\\s+").sub(raw, " ", true)
	return ProfileRules.clean_name(spaced)


## Sorun yoksa boş, varsa sunucuyla aynı hata kodu.
static func problem(name: String) -> String:
	if name.length() < MIN_LENGTH or name.length() > MAX_LENGTH:
		return "bad_length"
	for i in name.length():
		var c := name[i]
		var code := name.unicode_at(i)
		if c in [" ", "_", "-", "."]:
			continue
		# Harf ya da rakam (Türkçe harfler dahil); simgeler ve emoji değil.
		if c.to_upper() != c.to_lower() or (code >= 48 and code <= 57):
			continue
		return "bad_chars"
	return ""


## Hata kodunun oyuncuya gösterilen açıklaması.
static func message(code: String, fallback: String = "") -> String:
	match code:
		"bad_length":
			return "Ad %d ile %d harf arasında olmalı" % [MIN_LENGTH, MAX_LENGTH]
		"bad_chars":
			return "Yalnızca harf, rakam, boşluk ve - _ . kullanılabilir"
		"blocked":
			return "Bu ad kullanılamaz, başka bir ad dene"
		"name_change_used":
			return "Ücretsiz ad değişikliğini kullandın"
		"no_free_tag":
			return "Bu ad çok kalabalık, biraz değiştir"
		"offline":
			return "İnternete bağlanılamadı"
	return fallback if fallback != "" else "Ad kaydedilemedi"


static func random_name(rng: RandomNumberGenerator = null) -> String:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for attempt in 20:
		var made: String = FIRST[rng.randi() % FIRST.size()] + SECOND[rng.randi() % SECOND.size()]
		if made.length() <= MAX_LENGTH:
			return made
	return "KaraKarga"
