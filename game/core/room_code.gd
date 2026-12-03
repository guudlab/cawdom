class_name RoomCode
extends RefCounted
## Yerel ağ oda kodu: oda kuran cihazın Wi-Fi adresini kısa bir koda çevirir,
## katılan cihaz kodu yeniden adrese çevirir. Saf fonksiyonlardır.
##
## Kod bir sunucuya sorulmaz; adresin kendisidir. Bu yüzden yalnızca aynı
## ağda (aynı Wi-Fi ya da telefonun kişisel erişim noktası) çalışır. İnternet
## üzerinden oda kodu hosting ister (PLACEHOLDER, Faz 4C kapısı).
##
## Uzunluk adres türünü belirtir:
##   4 karakter: 192.168.x.y (ev modemlerinin çoğu)
##   5 karakter: 10.x.y.z ya da 172.16-31.x.y (iPhone erişim noktası 172.20.10.x)
##   7 karakter: diğer IPv4 adresleri

## Karışan harfler (I, O) ve rakamlar (0, 1) yok.
const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const _BITS_PER_CHAR: int = 5


## Adresi koda çevirir. Geçersiz adres için "".
static func encode(address: String) -> String:
	var octets := _octets(address)
	if octets.is_empty():
		return ""
	var a := octets[0]
	var b := octets[1]
	var low16 := (octets[2] << 8) | octets[3]
	if a == 192 and b == 168:
		return _to_chars(low16, 4)
	if a == 10:
		return _to_chars((b << 16) | low16, 5)
	if a == 172 and b >= 16 and b <= 31:
		# 25. bit 172'li adresi 10'lu adresten ayırır.
		return _to_chars((1 << 24) | ((b - 16) << 16) | low16, 5)
	return _to_chars((a << 24) | (b << 16) | low16, 7)


## Kodu adrese çevirir. Geçersiz kod için "". Boşluk, tire ve küçük harf
## kabul edilir.
static func decode(code: String) -> String:
	var clean := normalize(code)
	var value := _from_chars(clean)
	if value < 0:
		return ""
	match clean.length():
		4:
			if value >= (1 << 16):
				return ""
			return "192.168.%d.%d" % [(value >> 8) & 255, value & 255]
		5:
			var third := (value >> 8) & 255
			var fourth := value & 255
			if value & (1 << 24):
				var second := (value >> 16) & 255
				if second > 15:
					return ""
				return "172.%d.%d.%d" % [16 + second, third, fourth]
			return "10.%d.%d.%d" % [(value >> 16) & 255, third, fourth]
		7:
			if value >= (1 << 32):
				return ""
			return "%d.%d.%d.%d" % [(value >> 24) & 255, (value >> 16) & 255, (value >> 8) & 255, value & 255]
	return ""


## Kodu karşılaştırmaya hazırlar: büyük harf, boşluk ve tire yok.
static func normalize(code: String) -> String:
	return code.strip_edges().to_upper().replace(" ", "").replace("-", "")


## Katıl kutusuna yazılan metin: adres (nokta içerir) ya da oda kodu.
## Bağlanılacak adresi verir; anlaşılmazsa "".
static func resolve(text: String) -> String:
	var clean := text.strip_edges()
	if clean == "":
		return ""
	if clean.contains(".") or clean.contains(":"):
		return clean
	return decode(clean)


## Ekranda okunması kolay biçim: 7 karakterlik kod "ABC-DEFG" diye bölünür.
static func pretty(code: String) -> String:
	if code.length() == 7:
		return "%s-%s" % [code.substr(0, 3), code.substr(3)]
	return code


static func _octets(address: String) -> Array[int]:
	var parts := address.strip_edges().split(".")
	var result: Array[int] = []
	if parts.size() != 4:
		return result
	for part in parts:
		if part == "" or not part.is_valid_int():
			return [] as Array[int]
		var value := part.to_int()
		if value < 0 or value > 255:
			return [] as Array[int]
		result.append(value)
	return result


static func _to_chars(value: int, length: int) -> String:
	var text := ""
	for i in length:
		text = ALPHABET[value & 31] + text
		value >>= _BITS_PER_CHAR
	return text


static func _from_chars(code: String) -> int:
	if code.length() not in [4, 5, 7]:
		return -1
	var value := 0
	for ch in code:
		var index := ALPHABET.find(ch)
		if index < 0:
			return -1
		value = (value << _BITS_PER_CHAR) | index
	return value
