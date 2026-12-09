class_name RivalNames
extends RefCounted
## Yapay zekâ rakip ve takım arkadaşlarının oyuncu adları. Oyunda henüz gerçek
## oyuncu yokken kapışmalar, düellolar ve oda botları yapay zekâ ile dolar;
## bunlar hiçbir yerde "bot" diye yazılmaz, gerçek oyuncu gibi ad, seviye ve
## kahraman taşır. Saf fonksiyonlardır.
##
## Adlar oyuncuların seçebileceği takma adların kurallarına uyar (bkz.
## ProfileRules.clean_name): kısa, harf, rakam ve alt çizgi.

const NAMES: Array[String] = [
	"AyazKurt", "zeynep07", "KaraPençe", "Mert_TR", "GölgeAvcı", "deniz.k", "Alpay", "Zehir",
	"Kuzgun34", "EfeBey", "ceren_", "Barış61", "YıldızOk", "Tilki", "emirhan", "KorAlev",
	"Ece.06", "BoraX", "melis", "Şahin_", "OzanPro", "Rüzgar", "kaan_35", "Toprak",
	"SisliKurt", "elifnaz", "Pars", "Arda_10", "Bulut", "Yağız", "nehir.", "DemirYumruk",
	"Selin_K", "Atlas", "Kartal42", "mavi_ay", "Doruk", "Berkay", "Aslan_", "İrem",
]


## `count` adet farklı ad; `seed` aynıysa aynı adlar (sunucu bir kez seçer,
## istemciye ad olarak gider). `taken` içindeki adlar seçilmez.
static func pick(count: int, seed: int, taken: Array[String] = []) -> Array[String]:
	var pool: Array[String] = []
	for name in NAMES:
		if not taken.has(name):
			pool.append(name)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	var result: Array[String] = []
	for i in mini(count, pool.size()):
		result.append(pool[i])
	return result


## Rakibin seviyesi: oyuncunun seviyesinin çevresinde (biraz altı, biraz üstü).
static func level_near(player_level: int, rng: RandomNumberGenerator) -> int:
	var spread := rng.randi_range(-2, 3)
	return clampi(player_level + spread, 1, ProgressionRules.max_level())
