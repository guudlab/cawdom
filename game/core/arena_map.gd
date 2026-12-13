class_name ArenaMap
extends RefCounted
## Haritanın oyun kurallarını etkileyen kısmı: içinden geçilemeyen engeller.
## Saf veridir ve saf fonksiyonlardır; istemci tahmini ve sunucu aynı kodu
## çalıştırdığı için engellere çarpma iki tarafta birebir aynı sonucu verir.
## Görsel sahne (MapScenery) de aynı listeden kurulur; böylece gördüğün kaya ile
## çarptığın kaya hep aynı yerdedir.
##
## Yerleşimler: her av bölümünün haritası (LAYOUTS; bölüm verisindeki "map")
## ve düello için simetrik yerleşim (DUEL_OBSTACLES). Hangisinin geçerli olduğu
## oda moduna ve bölüme göre her süreçte ayarlanır (`use_duel`,
## `use_hunt_layout`); sunucu ve istemci aynı listeyi kullanır.
##
## PLACEHOLDER: Harita tanımları veri dosyalarına taşınacak.

## Yeni türler sona eklenir; mevcut sayısal değerler değişmesin.
enum Kind { ROCK, TREE, HUT, CHEST, PINE, THORN_TREE, STUMP, LOG, TENT, PILLAR, PILLAR_BROKEN, BARREL, CRATE,
	DEAD_TREE, DEAD_TREE_TALL, MARSH_ROCK, MARSH_ROCK_FLAT, FROST_PINE, FROST_PINE_TALL, ICE_ROCK, ICE_ROCK_BIG,
	BASALT_ROCK, BASALT_SPIRE, CHARRED_TREE, STATUE_HEAD, RUIN_WALL, CACTUS_PLANT, DESERT_ROCK, PALM,
	GIANT_MUSHROOM, TWISTED_TREE, GROVE_ROCK,
	OBELISK, CRYPT, GRAVESTONE, ALTAR, COFFIN, BRAZIER, BONE_ROCK,
	COVER_WALL, COVER_WALL_BROKEN, COVER_WALL_CRACKED, COVER_PILLAR, COVER_BARRIER, COVER_CRATES }

## Engeller: tür, merkez (x, z), çarpışma yarıçapı (metre), görselin dönüşü (derece).
const OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.ROCK, "x": -6.0, "z": -1.5, "radius": 1.1, "turn": 20.0},
	{"kind": Kind.ROCK, "x": 6.5, "z": 2.5, "radius": 0.9, "turn": 140.0},
	{"kind": Kind.TREE, "x": 5.5, "z": -12.0, "radius": 0.6, "turn": 0.0},
	{"kind": Kind.TREE, "x": -7.5, "z": 6.5, "radius": 0.6, "turn": 75.0},
	{"kind": Kind.TREE, "x": 10.0, "z": -4.0, "radius": 0.6, "turn": 200.0},
	{"kind": Kind.HUT, "x": -10.5, "z": -10.5, "radius": 2.3, "turn": 135.0},
	{"kind": Kind.CHEST, "x": -7.4, "z": -11.2, "radius": 0.55, "turn": 160.0},
	{"kind": Kind.PINE, "x": -11.5, "z": 1.0, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.PINE, "x": 11.0, "z": 9.0, "radius": 0.6, "turn": 110.0},
	{"kind": Kind.THORN_TREE, "x": 9.5, "z": -10.0, "radius": 0.5, "turn": 250.0},
	{"kind": Kind.STUMP, "x": -3.0, "z": 10.5, "radius": 0.6, "turn": 40.0},
	{"kind": Kind.LOG, "x": 11.5, "z": -2.5, "radius": 0.75, "turn": 15.0},
	# Kaşif kampı (sol alt köşe).
	{"kind": Kind.TENT, "x": -11.6, "z": 10.6, "radius": 1.1, "turn": 55.0},
	{"kind": Kind.BARREL, "x": -8.6, "z": 12.2, "radius": 0.4, "turn": 20.0},
	{"kind": Kind.CRATE, "x": -7.4, "z": 12.4, "radius": 0.45, "turn": 10.0},
	# Eski taş sütunlar (üst kenar).
	{"kind": Kind.PILLAR, "x": 4.0, "z": -12.8, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 6.4, "z": -12.6, "radius": 0.45, "turn": 30.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -3.2, "z": -12.9, "radius": 0.45, "turn": 200.0},
]

## Sisli Bataklık (bölüm 2): kuru ağaçlar, yosunlu kayalar, yıkık taş kalıntılar.
## Ortası (oyuncuların başladığı çamur alanı) ve boss'un doğduğu kuzey açık kalır.
const MARSH_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.DEAD_TREE, "x": -11.5, "z": -6.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.DEAD_TREE_TALL, "x": 7.5, "z": -9.5, "radius": 0.6, "turn": 200.0},
	{"kind": Kind.DEAD_TREE, "x": 9.5, "z": 6.5, "radius": 0.6, "turn": 120.0},
	{"kind": Kind.DEAD_TREE_TALL, "x": -11.0, "z": 8.5, "radius": 0.6, "turn": 300.0},
	{"kind": Kind.MARSH_ROCK, "x": -3.5, "z": -9.0, "radius": 1.0, "turn": 15.0},
	{"kind": Kind.MARSH_ROCK_FLAT, "x": 5.0, "z": -2.5, "radius": 0.9, "turn": 80.0},
	{"kind": Kind.MARSH_ROCK, "x": -9.5, "z": 1.5, "radius": 0.9, "turn": 160.0},
	{"kind": Kind.MARSH_ROCK_FLAT, "x": 11.5, "z": -1.0, "radius": 0.8, "turn": 250.0},
	{"kind": Kind.LOG, "x": -5.0, "z": 10.5, "radius": 0.75, "turn": 70.0},
	{"kind": Kind.LOG, "x": 4.0, "z": 11.5, "radius": 0.75, "turn": 160.0},
	{"kind": Kind.STUMP, "x": 12.0, "z": 11.0, "radius": 0.6, "turn": 20.0},
	{"kind": Kind.STUMP, "x": -12.5, "z": -11.5, "radius": 0.6, "turn": 200.0},
	# Bataklığa gömülmüş eski kalıntılar (kuzey kenarı ve batı).
	{"kind": Kind.PILLAR_BROKEN, "x": -0.5, "z": -12.8, "radius": 0.45, "turn": 40.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 2.2, "z": -12.5, "radius": 0.45, "turn": 190.0},
	{"kind": Kind.PILLAR, "x": -12.8, "z": -3.5, "radius": 0.45, "turn": 0.0},
]

## Donmuş Geçit (bölüm 3): karlı çamlar, buzlu kayalar, donmuş kuru ağaçlar.
## Ortadaki donmuş göl (oyuncuların başladığı yer) ve boss'un doğduğu kuzey açık kalır.
const FROST_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.FROST_PINE, "x": -11.5, "z": -8.0, "radius": 0.6, "turn": 20.0},
	{"kind": Kind.FROST_PINE, "x": 11.0, "z": -10.0, "radius": 0.6, "turn": 140.0},
	{"kind": Kind.FROST_PINE_TALL, "x": -12.0, "z": 6.0, "radius": 0.6, "turn": 80.0},
	{"kind": Kind.FROST_PINE_TALL, "x": 12.0, "z": 4.5, "radius": 0.6, "turn": 260.0},
	{"kind": Kind.FROST_PINE, "x": 8.5, "z": 11.5, "radius": 0.6, "turn": 310.0},
	{"kind": Kind.FROST_PINE, "x": -7.0, "z": 12.0, "radius": 0.6, "turn": 190.0},
	{"kind": Kind.ICE_ROCK, "x": -6.5, "z": 2.0, "radius": 1.0, "turn": 30.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": 6.8, "z": 1.0, "radius": 1.2, "turn": 120.0},
	{"kind": Kind.ICE_ROCK, "x": 11.0, "z": -3.0, "radius": 0.9, "turn": 210.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": -10.5, "z": -1.5, "radius": 1.1, "turn": 300.0},
	{"kind": Kind.DEAD_TREE, "x": -4.0, "z": -12.5, "radius": 0.6, "turn": 60.0},
	{"kind": Kind.LOG, "x": -3.5, "z": 9.8, "radius": 0.75, "turn": 100.0},
	{"kind": Kind.STUMP, "x": 3.5, "z": 10.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.STUMP, "x": -12.5, "z": 11.5, "radius": 0.6, "turn": 220.0},
	# Geçidin kuzey ağzındaki yıkık nöbet kulesi kalıntıları.
	{"kind": Kind.PILLAR_BROKEN, "x": 3.8, "z": -12.8, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.PILLAR, "x": 6.4, "z": -12.6, "radius": 0.45, "turn": 0.0},
]

## Kor Kanyonu (bölüm 4): uzun bir yol haritası. Oyuncular güneyde (z = +5)
## başlar, dalgalar ilerledikçe kuzeye yürür. Kanyonun duvarları sınırın
## dışındadır (yalnızca görsel); yoldaki engeller bazalt kayalar ve yanık ağaçlar.
## Lav nehirleri aşağıdaki CANYON_BLOCKS dikdörtgenleridir, köprüler aradaki boşluklar.
const CANYON_OBSTACLES: Array[Dictionary] = [
	# Başlangıç ve ilk dalga alanı.
	{"kind": Kind.BASALT_ROCK, "x": -8.8, "z": -1.5, "radius": 1.0, "turn": 20.0},
	{"kind": Kind.BASALT_SPIRE, "x": 7.5, "z": -8.5, "radius": 0.8, "turn": 140.0},
	{"kind": Kind.CHARRED_TREE, "x": -9.2, "z": 3.5, "radius": 0.5, "turn": 60.0},
	{"kind": Kind.BASALT_ROCK, "x": 8.8, "z": 6.5, "radius": 0.9, "turn": 300.0},
	{"kind": Kind.CHARRED_TREE, "x": -8.8, "z": -12.0, "radius": 0.5, "turn": 210.0},
	# Orta alan (dalga 2 ve 3).
	{"kind": Kind.BASALT_SPIRE, "x": -3.5, "z": -27.0, "radius": 0.8, "turn": 80.0},
	{"kind": Kind.BASALT_ROCK, "x": 5.0, "z": -33.5, "radius": 1.1, "turn": 200.0},
	{"kind": Kind.CHARRED_TREE, "x": 9.3, "z": -23.0, "radius": 0.5, "turn": 15.0},
	{"kind": Kind.BASALT_ROCK, "x": -8.5, "z": -33.5, "radius": 0.9, "turn": 110.0},
	# Boss platformu: yıkık sütun halkası.
	{"kind": Kind.PILLAR_BROKEN, "x": -7.0, "z": -50.0, "radius": 0.45, "turn": 30.0},
	{"kind": Kind.PILLAR, "x": 7.0, "z": -50.5, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -7.5, "z": -59.0, "radius": 0.45, "turn": 200.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 7.5, "z": -58.5, "radius": 0.45, "turn": 120.0},
	{"kind": Kind.CHARRED_TREE, "x": 9.0, "z": -45.5, "radius": 0.5, "turn": 250.0},
]

## Lav nehirleri: içinden geçilemeyen dikdörtgenler (x0, z0, x1, z1). Aradaki
## boşluklar köprüdür. İlk nehirde iki köprü (x = -5 ve x = +6), ikincide
## ortada tek köprü var.
## Kenardaki lav parçaları haritanın sınırından 3 m dışarı taşar: lavın
## içinde kalan biri hep nehrin kıyısına itilir, sınıra sıkışıp lavda kalmaz.
const CANYON_BLOCKS: Array[Rect2] = [
	Rect2(-14.0, -20.0, 7.2, 4.0),   # x: -14 .. -6.8 (sınır -11)
	Rect2(-3.2, -20.0, 7.4, 4.0),    # x: -3.2 .. 4.2
	Rect2(7.8, -20.0, 6.2, 4.0),     # x: 7.8 .. 14 (sınır 11)
	Rect2(-14.0, -42.0, 12.2, 4.0),  # x: -14 .. -1.8
	Rect2(1.8, -42.0, 12.2, 4.0),    # x: 1.8 .. 14
]

## Kum Harabeleri (bölüm 5): 44 x 44 m açık alan. Ortada yıkık sütun halkalı
## meydan, kuzeybatıda dev heykel başlı ikinci harabe, güneydoğuda vaha
## (iyileştirir, bkz. HEALS). Düşmanlar farklı yanlardan gelir.
const DESERT_OBSTACLES: Array[Dictionary] = [
	# Orta meydanın sütun halkası (kapılar açık).
	{"kind": Kind.PILLAR, "x": 2.3, "z": 7.1, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR, "x": 7.5, "z": 0.0, "radius": 0.45, "turn": 80.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 6.1, "z": -4.4, "radius": 0.45, "turn": 120.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -2.3, "z": -7.1, "radius": 0.45, "turn": 200.0},
	{"kind": Kind.PILLAR, "x": -6.1, "z": -4.4, "radius": 0.45, "turn": 240.0},
	{"kind": Kind.PILLAR, "x": -6.1, "z": 4.4, "radius": 0.45, "turn": 320.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -2.3, "z": 7.1, "radius": 0.45, "turn": 360.0},
	# Kuzeybatı harabesi: heykel başı ve sütunlar.
	{"kind": Kind.STATUE_HEAD, "x": -14.0, "z": -14.0, "radius": 1.40, "turn": 30.0},
	{"kind": Kind.PILLAR, "x": -12.0, "z": -10.5, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -10.0, "z": -14.0, "radius": 0.45, "turn": 55.0},
	{"kind": Kind.PILLAR, "x": -12.0, "z": -17.5, "radius": 0.45, "turn": 110.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -16.0, "z": -17.5, "radius": 0.45, "turn": 165.0},
	{"kind": Kind.PILLAR, "x": -18.0, "z": -14.0, "radius": 0.45, "turn": 220.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -16.0, "z": -10.5, "radius": 0.45, "turn": 275.0},
	# Yıkık duvar parçaları.
	{"kind": Kind.RUIN_WALL, "x": 14.0, "z": -12.0, "radius": 1.00, "turn": 0.0},
	{"kind": Kind.RUIN_WALL, "x": 16.5, "z": -8.5, "radius": 1.00, "turn": 90.0},
	{"kind": Kind.RUIN_WALL, "x": -16.0, "z": 10.0, "radius": 1.00, "turn": 30.0},
	{"kind": Kind.RUIN_WALL, "x": -11.5, "z": 15.5, "radius": 1.00, "turn": 120.0},
	{"kind": Kind.RUIN_WALL, "x": 4.0, "z": -19.0, "radius": 1.00, "turn": 0.0},
	{"kind": Kind.RUIN_WALL, "x": -19.5, "z": -2.0, "radius": 1.00, "turn": 90.0},
	# Kaktüsler ve kayalar.
	{"kind": Kind.CACTUS_PLANT, "x": -6.0, "z": -15.0, "radius": 0.40, "turn": 333.0},
	{"kind": Kind.CACTUS_PLANT, "x": 8.0, "z": -16.0, "radius": 0.40, "turn": 120.0},
	{"kind": Kind.CACTUS_PLANT, "x": 19.0, "z": 6.0, "radius": 0.40, "turn": 49.0},
	{"kind": Kind.CACTUS_PLANT, "x": -20.0, "z": -9.0, "radius": 0.40, "turn": 241.0},
	{"kind": Kind.CACTUS_PLANT, "x": -6.0, "z": 17.0, "radius": 0.40, "turn": 325.0},
	{"kind": Kind.CACTUS_PLANT, "x": 17.0, "z": -18.0, "radius": 0.40, "turn": 71.0},
	{"kind": Kind.CACTUS_PLANT, "x": 3.0, "z": 13.0, "radius": 0.40, "turn": 254.0},
	{"kind": Kind.CACTUS_PLANT, "x": -18.0, "z": 18.0, "radius": 0.40, "turn": 252.0},
	{"kind": Kind.DESERT_ROCK, "x": 9.5, "z": -11.5, "radius": 0.90, "turn": 244.5},
	{"kind": Kind.DESERT_ROCK, "x": -9.5, "z": -6.0, "radius": 0.90, "turn": 174.5},
	{"kind": Kind.DESERT_ROCK, "x": 20.0, "z": -14.0, "radius": 0.90, "turn": 242.0},
	{"kind": Kind.DESERT_ROCK, "x": -12.0, "z": 4.0, "radius": 0.90, "turn": 112.0},
	{"kind": Kind.DESERT_ROCK, "x": -3.0, "z": -19.5, "radius": 0.90, "turn": 64.5},
	{"kind": Kind.DESERT_ROCK, "x": 19.5, "z": 16.0, "radius": 0.90, "turn": 65.5},
	{"kind": Kind.DESERT_ROCK, "x": -20.5, "z": 14.0, "radius": 0.90, "turn": 91.5},
	# Vahanın palmiyeleri.
	{"kind": Kind.PALM, "x": 12.5, "z": 15.2, "radius": 0.40, "turn": 0.0},
	{"kind": Kind.PALM, "x": 15.9, "z": 12.0, "radius": 0.40, "turn": 61.0},
	{"kind": Kind.PALM, "x": 14.4, "z": 7.8, "radius": 0.40, "turn": 122.0},
	{"kind": Kind.PALM, "x": 9.5, "z": 6.8, "radius": 0.40, "turn": 183.0},
	{"kind": Kind.PALM, "x": 6.1, "z": 10.0, "radius": 0.40, "turn": 244.0},
	{"kind": Kind.PALM, "x": 7.6, "z": 14.2, "radius": 0.40, "turn": 305.0},
]

## Çürük Koru (bölüm 6): ortada merkez, batıda ve doğuda iki oda, kuzeyde boss
## odası. Odalar mantar ve çürük ağaç duvarlarıyla ayrılır (GROVE_BLOCKS);
## aradaki kapılardan geçilir.
const GROVE_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.GIANT_MUSHROOM, "x": -5.0, "z": 6.5, "radius": 0.80, "turn": 239.5},
	{"kind": Kind.GIANT_MUSHROOM, "x": 5.5, "z": -8.5, "radius": 0.80, "turn": 115.0},
	{"kind": Kind.TWISTED_TREE, "x": 6.0, "z": 7.0, "radius": 0.60, "turn": 337.0},
	{"kind": Kind.GIANT_MUSHROOM, "x": -20.0, "z": -14.0, "radius": 0.80, "turn": 78.0},
	{"kind": Kind.TWISTED_TREE, "x": -15.0, "z": -22.0, "radius": 0.60, "turn": 179.0},
	{"kind": Kind.GROVE_ROCK, "x": -21.0, "z": 4.0, "radius": 0.80, "turn": 271.0},
	{"kind": Kind.GIANT_MUSHROOM, "x": -14.0, "z": 7.0, "radius": 0.80, "turn": 237.0},
	{"kind": Kind.GIANT_MUSHROOM, "x": 20.0, "z": -14.0, "radius": 0.80, "turn": 278.0},
	{"kind": Kind.TWISTED_TREE, "x": 15.0, "z": -22.0, "radius": 0.60, "turn": 329.0},
	{"kind": Kind.GROVE_ROCK, "x": 21.0, "z": 4.0, "radius": 0.80, "turn": 193.0},
	{"kind": Kind.GIANT_MUSHROOM, "x": 14.0, "z": 7.0, "radius": 0.80, "turn": 305.0},
	{"kind": Kind.TWISTED_TREE, "x": -5.5, "z": -18.0, "radius": 0.60, "turn": 260.5},
	{"kind": Kind.TWISTED_TREE, "x": 5.5, "z": -18.0, "radius": 0.60, "turn": 351.5},
	{"kind": Kind.GIANT_MUSHROOM, "x": -6.0, "z": -31.0, "radius": 0.80, "turn": 71.0},
	{"kind": Kind.GIANT_MUSHROOM, "x": 6.0, "z": -31.0, "radius": 0.80, "turn": 203.0},
]

## Çürük Koru'nun duvarları (mantar ve ağaç sırası; içinden geçilmez). Batı ve
## doğu duvarındaki kapı z = -4 .. 0, kuzey duvarındaki kapı x = -2 .. 2. Duvarlar
## haritanın dışına taşar; içinde kalan biri hep odaya doğru itilir.
const GROVE_BLOCKS: Array[Rect2] = [
	Rect2(-10.0, -37.0, 2.0, 33.0),  # batı duvarı, kapının kuzeyi
	Rect2(-10.0, 0.0, 2.0, 13.0),    # batı duvarı, kapının güneyi
	Rect2(8.0, -37.0, 2.0, 33.0),    # doğu duvarı, kapının kuzeyi
	Rect2(8.0, 0.0, 2.0, 13.0),      # doğu duvarı, kapının güneyi
	Rect2(-8.0, -14.0, 6.0, 2.0),    # kuzey duvarı, kapının batısı
	Rect2(2.0, -14.0, 6.0, 2.0),     # kuzey duvarı, kapının doğusu
]

## Göktaşı Krateri (bölüm 7): 46 x 46 m. Ortada içine girilemeyen erimiş göktaşı
## çukuru (CRATER_BLOCKS), çevresinde halka biçiminde bir yol; dalgalar halkanın
## farklı yanlarından gelir, boss kuzeyde. Halkada kristaller ve bazalt kayalar.
const CRATER_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.ICE_ROCK_BIG, "x": -8.5, "z": -4.0, "radius": 1.1, "turn": 20.0},
	{"kind": Kind.ICE_ROCK, "x": 8.0, "z": -3.0, "radius": 0.9, "turn": 140.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": 9.5, "z": -20.5, "radius": 1.1, "turn": 260.0},
	{"kind": Kind.ICE_ROCK, "x": -9.0, "z": -21.0, "radius": 0.9, "turn": 80.0},
	{"kind": Kind.BASALT_SPIRE, "x": -15.0, "z": -12.0, "radius": 0.8, "turn": 40.0},
	{"kind": Kind.BASALT_SPIRE, "x": 15.5, "z": -11.0, "radius": 0.8, "turn": 200.0},
	{"kind": Kind.BASALT_ROCK, "x": -17.0, "z": 3.0, "radius": 1.0, "turn": 110.0},
	{"kind": Kind.BASALT_ROCK, "x": 17.5, "z": 2.0, "radius": 1.0, "turn": 300.0},
	{"kind": Kind.BASALT_ROCK, "x": -16.5, "z": -27.0, "radius": 1.0, "turn": 15.0},
	{"kind": Kind.BASALT_ROCK, "x": 16.0, "z": -28.0, "radius": 1.0, "turn": 230.0},
	{"kind": Kind.ICE_ROCK, "x": -4.0, "z": 7.5, "radius": 0.8, "turn": 60.0},
	{"kind": Kind.ICE_ROCK, "x": 5.5, "z": 8.0, "radius": 0.8, "turn": 170.0},
	{"kind": Kind.BASALT_SPIRE, "x": -6.0, "z": -31.0, "radius": 0.8, "turn": 90.0},
	{"kind": Kind.BASALT_SPIRE, "x": 6.5, "z": -31.5, "radius": 0.8, "turn": 10.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": 20.0, "z": -20.0, "radius": 1.1, "turn": 330.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": -20.0, "z": -19.0, "radius": 1.1, "turn": 150.0},
]
## Krater çukuru: içinden geçilemez (x -5..5, z -17..-7).
const CRATER_BLOCKS: Array[Rect2] = [Rect2(-5.0, -17.0, 10.0, 10.0)]

## Buzul Zirvesi (bölüm 8): 24 x 84 m zikzak tırmanış. Buz duvarları (GLACIER_BLOCKS)
## yolu teraslara böler; her duvarın açıklığı bir öncekinin karşı yanındadır.
## Oyuncular güneyde başlar, boss en üst terasta.
const GLACIER_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.FROST_PINE, "x": -9.5, "z": 2.0, "radius": 0.6, "turn": 20.0},
	{"kind": Kind.ICE_ROCK, "x": 8.5, "z": -5.0, "radius": 0.9, "turn": 120.0},
	{"kind": Kind.FROST_PINE_TALL, "x": -9.0, "z": -9.0, "radius": 0.6, "turn": 200.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": 4.0, "z": -22.0, "radius": 1.1, "turn": 40.0},
	{"kind": Kind.FROST_PINE, "x": 9.5, "z": -27.5, "radius": 0.6, "turn": 300.0},
	{"kind": Kind.ICE_ROCK, "x": -8.0, "z": -24.0, "radius": 0.9, "turn": 80.0},
	{"kind": Kind.FROST_PINE_TALL, "x": -9.5, "z": -36.0, "radius": 0.6, "turn": 150.0},
	{"kind": Kind.ICE_ROCK_BIG, "x": -3.0, "z": -41.0, "radius": 1.1, "turn": 250.0},
	{"kind": Kind.FROST_PINE, "x": 9.0, "z": -44.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -7.0, "z": -58.0, "radius": 0.45, "turn": 30.0},
	{"kind": Kind.PILLAR, "x": 7.0, "z": -58.5, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -7.5, "z": -70.0, "radius": 0.45, "turn": 200.0},
	{"kind": Kind.PILLAR, "x": 7.5, "z": -70.5, "radius": 0.45, "turn": 120.0},
]
## Buz duvarları: açıklıklar sırayla sağda (x 5..12), solda (x -12..-5), sağda.
const GLACIER_BLOCKS: Array[Rect2] = [
	Rect2(-15.0, -14.0, 20.0, 2.0),
	Rect2(-5.0, -32.0, 20.0, 2.0),
	Rect2(-15.0, -50.0, 20.0, 2.0),
]

## Lanetli Çiftlik (bölüm 9): 52 x 52 m, çit ve sandık sıralarıyla dört tarlaya
## bölünmüş (FARM_BLOCKS). Güneyde iki ağıl (başlangıç), kuzeyde iki tarla; kapılar
## dar. Beş dalga sırayla dört tarlayı dolaşır, boss kuzeydoğu tarlasında.
const FARM_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.HUT, "x": -20.0, "z": 4.0, "radius": 2.3, "turn": 45.0},
	{"kind": Kind.TREE, "x": 20.5, "z": 5.0, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.STUMP, "x": -6.0, "z": -10.0, "radius": 0.6, "turn": 0.0},
	{"kind": Kind.BARREL, "x": 7.0, "z": -12.0, "radius": 0.4, "turn": 20.0},
	{"kind": Kind.CRATE, "x": 8.2, "z": -12.4, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.DEAD_TREE, "x": -20.0, "z": -26.0, "radius": 0.6, "turn": 100.0},
	{"kind": Kind.LOG, "x": -16.0, "z": -39.5, "radius": 0.75, "turn": 15.0},
	{"kind": Kind.THORN_TREE, "x": -21.0, "z": -38.0, "radius": 0.5, "turn": 240.0},
	{"kind": Kind.DEAD_TREE_TALL, "x": 22.0, "z": -38.0, "radius": 0.6, "turn": 300.0},
	{"kind": Kind.TENT, "x": 21.0, "z": -24.0, "radius": 1.1, "turn": 200.0},
	{"kind": Kind.STUMP, "x": 5.0, "z": -24.0, "radius": 0.6, "turn": 120.0},
	{"kind": Kind.THORN_TREE, "x": 21.5, "z": -8.0, "radius": 0.5, "turn": 60.0},
]
## Çit sıraları: yatay duvarın kapıları x -14..-10 ve 10..14, kuzey dikey duvarın
## kapısı z -34..-30. Güneydeki dikey çit z -4'te biter (başlangıçtan iki ağıla geçilir).
const FARM_BLOCKS: Array[Rect2] = [
	Rect2(-29.0, -18.0, 15.0, 2.0),
	Rect2(-10.0, -18.0, 20.0, 2.0),
	Rect2(14.0, -18.0, 15.0, 2.0),
	Rect2(-1.0, -45.0, 2.0, 11.0),
	Rect2(-1.0, -30.0, 2.0, 12.0),
	Rect2(-1.0, -16.0, 2.0, 12.0),
]

## Ejder Tahtı (bölüm 10): 30 x 110 m, üç aşama. İki lav nehri (THRONE_BLOCKS)
## aşamaları ayırır: ilkinde iki köprü, ikincisinde ortada tek köprü. Taht
## salonu en kuzeyde; beş dalga.
const THRONE_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.PILLAR, "x": -9.0, "z": -4.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR, "x": 9.0, "z": -4.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -9.0, "z": -16.0, "radius": 0.45, "turn": 60.0},
	{"kind": Kind.PILLAR, "x": 9.0, "z": -16.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.STATUE_HEAD, "x": -10.5, "z": -40.0, "radius": 1.4, "turn": 60.0},
	{"kind": Kind.STATUE_HEAD, "x": 10.5, "z": -52.0, "radius": 1.4, "turn": 300.0},
	{"kind": Kind.BASALT_SPIRE, "x": 4.0, "z": -46.0, "radius": 0.8, "turn": 30.0},
	{"kind": Kind.BASALT_ROCK, "x": -11.0, "z": -58.0, "radius": 0.9, "turn": 120.0},
	{"kind": Kind.PILLAR, "x": -8.0, "z": -74.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR, "x": 8.0, "z": -74.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR, "x": -8.0, "z": -86.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR, "x": 8.0, "z": -86.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": -11.0, "z": -96.0, "radius": 0.45, "turn": 200.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 11.0, "z": -96.0, "radius": 0.45, "turn": 100.0},
]
## Lav nehirleri: z -30..-26 (köprüler x -9..-6 ve 6..9), z -66..-62 (köprü x -2..2).
const THRONE_BLOCKS: Array[Rect2] = [
	Rect2(-18.0, -30.0, 9.0, 4.0),
	Rect2(-6.0, -30.0, 12.0, 4.0),
	Rect2(9.0, -30.0, 9.0, 4.0),
	Rect2(-18.0, -66.0, 16.0, 4.0),
	Rect2(2.0, -66.0, 16.0, 4.0),
]

## Karga Kulesi'nin tepesi ("abyss", kule haritası): 28 x 28 m taş meydan,
## ortada kızıl çağırma çemberi. Kenarlarda mezar taşları, mahzenler, dikilitaşlar
## ve ateş sepetleri; kuzeyde boss sunağı. Oyuncuların doğduğu yay (merkezin
## 5-8 m kuzeyi) ve orta açık kalır.
const ABYSS_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.ALTAR, "x": 0.0, "z": -12.4, "radius": 1.1, "turn": 0.0},
	{"kind": Kind.BRAZIER, "x": -3.6, "z": -12.2, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.BRAZIER, "x": 3.6, "z": -12.2, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.OBELISK, "x": -10.5, "z": -10.5, "radius": 0.55, "turn": 15.0},
	{"kind": Kind.OBELISK, "x": 10.5, "z": -10.5, "radius": 0.55, "turn": 75.0},
	{"kind": Kind.OBELISK, "x": -10.5, "z": 9.5, "radius": 0.55, "turn": 40.0},
	{"kind": Kind.OBELISK, "x": 10.5, "z": 9.5, "radius": 0.55, "turn": 10.0},
	{"kind": Kind.CRYPT, "x": -11.6, "z": 1.0, "radius": 1.4, "turn": 90.0},
	{"kind": Kind.CRYPT, "x": 11.6, "z": -2.0, "radius": 1.4, "turn": 270.0},
	{"kind": Kind.COFFIN, "x": -7.8, "z": -12.6, "radius": 0.6, "turn": 80.0},
	{"kind": Kind.COFFIN, "x": 8.2, "z": -12.8, "radius": 0.6, "turn": 100.0},
	{"kind": Kind.GRAVESTONE, "x": -6.5, "z": 10.8, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.GRAVESTONE, "x": -4.6, "z": 11.9, "radius": 0.45, "turn": 350.0},
	{"kind": Kind.GRAVESTONE, "x": 5.4, "z": 11.4, "radius": 0.45, "turn": 15.0},
	{"kind": Kind.GRAVESTONE, "x": 12.2, "z": 5.0, "radius": 0.45, "turn": 280.0},
	{"kind": Kind.GRAVESTONE, "x": -12.3, "z": -5.5, "radius": 0.45, "turn": 95.0},
	{"kind": Kind.BRAZIER, "x": -12.4, "z": 12.2, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.BRAZIER, "x": 12.4, "z": 12.2, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.BONE_ROCK, "x": 6.8, "z": 3.8, "radius": 0.8, "turn": 120.0},
	{"kind": Kind.BONE_ROCK, "x": -6.2, "z": 4.6, "radius": 0.8, "turn": 300.0},
]

## Haritaların iyileştiren alanları (vaha): içinde duran ayaktaki oyuncu yavaşça
## iyileşir (bkz. HuntDirector). x, z ve yarıçap (metre).
const HEALS: Dictionary = {"desert": [{"x": 11.0, "z": 11.0, "radius": 3.4}]}

## Av haritaları, bölüm verisindeki "map" adıyla.
const LAYOUTS: Dictionary = {"forest": OBSTACLES, "marsh": MARSH_OBSTACLES, "frost": FROST_OBSTACLES,
	"canyon": CANYON_OBSTACLES, "desert": DESERT_OBSTACLES, "grove": GROVE_OBSTACLES,
	"crater": CRATER_OBSTACLES, "glacier": GLACIER_OBSTACLES, "farm": FARM_OBSTACLES, "throne": THRONE_OBSTACLES,
	"abyss": ABYSS_OBSTACLES, "showdown": SHOWDOWN_OBSTACLES}
## Haritaların yürünebilir alanı (x, z köşesi ve boyu, metre). Listede olmayan
## harita (ve düello) merkezde kare arenadır.
const DEFAULT_BOUNDS: Rect2 = Rect2(-Balance.ARENA_HALF_EXTENT, -Balance.ARENA_HALF_EXTENT,
	Balance.ARENA_HALF_EXTENT * 2.0, Balance.ARENA_HALF_EXTENT * 2.0)
const BOUNDS: Dictionary = {"canyon": Rect2(-11.0, -62.0, 22.0, 72.0), "desert": Rect2(-22.0, -22.0, 44.0, 44.0),
	"grove": Rect2(-24.0, -34.0, 48.0, 44.0), "crater": Rect2(-23.0, -35.0, 46.0, 46.0),
	"glacier": Rect2(-12.0, -76.0, 24.0, 84.0), "farm": Rect2(-26.0, -42.0, 52.0, 52.0),
	"throne": Rect2(-15.0, -100.0, 30.0, 110.0), "showdown": Rect2(-30.0, -30.0, 60.0, 60.0)}
## Haritaların geçilemez dikdörtgenleri (lav gibi).
const BLOCKS: Dictionary = {"canyon": CANYON_BLOCKS, "grove": GROVE_BLOCKS, "crater": CRATER_BLOCKS,
	"glacier": GLACIER_BLOCKS, "farm": FARM_BLOCKS, "throne": THRONE_BLOCKS}
## MovementRules.step'e verilir: kare kırpma yapılmaz, haritanın sınırı (bounds) geçerlidir.
const NO_SQUARE_CLAMP: float = INF

## Düello yerleşimi: merkeze göre nokta simetrik ((x, z) -> (-x, -z)), iki
## takım da aynı siperleri görür. Takımlar z = +6 ve z = -6'da doğar.
const DUEL_OBSTACLES: Array[Dictionary] = [
	# Orta kaya: doğrudan nişanı keser.
	{"kind": Kind.ROCK, "x": 0.0, "z": 0.0, "radius": 1.1, "turn": 0.0},
	# Yan şeritlerdeki kayalar.
	{"kind": Kind.ROCK, "x": -5.5, "z": 1.2, "radius": 0.9, "turn": 60.0},
	{"kind": Kind.ROCK, "x": 5.5, "z": -1.2, "radius": 0.9, "turn": 240.0},
	# Üslerin önündeki siperler.
	{"kind": Kind.CRATE, "x": -3.2, "z": 3.4, "radius": 0.45, "turn": 10.0},
	{"kind": Kind.CRATE, "x": 3.2, "z": -3.4, "radius": 0.45, "turn": 190.0},
	{"kind": Kind.BARREL, "x": 3.4, "z": 3.2, "radius": 0.4, "turn": 0.0},
	{"kind": Kind.BARREL, "x": -3.4, "z": -3.2, "radius": 0.4, "turn": 180.0},
	# Kanatlar.
	{"kind": Kind.LOG, "x": -8.5, "z": 4.5, "radius": 0.75, "turn": 30.0},
	{"kind": Kind.LOG, "x": 8.5, "z": -4.5, "radius": 0.75, "turn": 210.0},
	{"kind": Kind.STUMP, "x": 8.5, "z": 4.0, "radius": 0.6, "turn": 40.0},
	{"kind": Kind.STUMP, "x": -8.5, "z": -4.0, "radius": 0.6, "turn": 220.0},
	# Kenardaki sütunlar ve köşe ağaçları.
	{"kind": Kind.PILLAR, "x": -11.0, "z": 0.0, "radius": 0.45, "turn": 0.0},
	{"kind": Kind.PILLAR_BROKEN, "x": 11.0, "z": 0.0, "radius": 0.45, "turn": 180.0},
	{"kind": Kind.PINE, "x": -11.5, "z": -11.5, "radius": 0.6, "turn": 30.0},
	{"kind": Kind.PINE, "x": 11.5, "z": 11.5, "radius": 0.6, "turn": 210.0},
	{"kind": Kind.TREE, "x": 11.5, "z": -11.5, "radius": 0.6, "turn": 120.0},
	{"kind": Kind.TREE, "x": -11.5, "z": 11.5, "radius": 0.6, "turn": 300.0},
]

## Kuzgun Kapışı yerleşimi: 60x60 metrelik çöl harabesi (bkz. ShowdownRules).
## Ortada heykel ve yıkık duvar halkası, dört köşede L biçimli taş duvarlar,
## kenar ortalarında kaya kümeleri; 10 oyuncu kenara yakın bir halkada doğar.
## Duvar parçaları kapsüldür ("half"); atışları keser (bkz. cover_distance).
const SHOWDOWN_OBSTACLES: Array[Dictionary] = [
	{"kind": Kind.STATUE_HEAD, "x": 0.0, "z": 0.0, "radius": 1.40, "turn": 20.0},
	# Siperler (CC0 KayKit taş duvarları, kum rengi): her çeyrekte köşede L duvar,
	# merkez çevresinde iki parçalı yıkık duvar, yan yolda alçak bariyer ve
	# sandık yığını. Yerleşim 90 derece döndürmeye göre simetrik.
	{"kind": Kind.COVER_WALL_CRACKED, "x": 13.00, "z": 17.00, "radius": 0.32, "half": 0.72, "turn": 0.0},
	{"kind": Kind.COVER_WALL, "x": 15.00, "z": 17.00, "radius": 0.30, "half": 0.72, "turn": 0.0},
	{"kind": Kind.COVER_WALL, "x": 17.00, "z": 15.00, "radius": 0.30, "half": 0.72, "turn": 90.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": 17.00, "z": 13.00, "radius": 0.30, "half": 0.72, "turn": 90.0},
	{"kind": Kind.COVER_PILLAR, "x": 17.00, "z": 17.00, "radius": 0.40, "turn": 0.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": 5.91, "z": 4.49, "radius": 0.30, "half": 0.72, "turn": 45.0},
	{"kind": Kind.COVER_WALL, "x": 4.49, "z": 5.91, "radius": 0.30, "half": 0.72, "turn": 45.0},
	{"kind": Kind.COVER_BARRIER, "x": 9.50, "z": 12.60, "radius": 0.20, "half": 0.80, "turn": 90.0},
	{"kind": Kind.COVER_CRATES, "x": 7.60, "z": 11.60, "radius": 0.62, "turn": 20.0},
	{"kind": Kind.COVER_WALL_CRACKED, "x": -17.00, "z": 13.00, "radius": 0.32, "half": 0.72, "turn": 270.0},
	{"kind": Kind.COVER_WALL, "x": -17.00, "z": 15.00, "radius": 0.30, "half": 0.72, "turn": 270.0},
	{"kind": Kind.COVER_WALL, "x": -15.00, "z": 17.00, "radius": 0.30, "half": 0.72, "turn": 0.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": -13.00, "z": 17.00, "radius": 0.30, "half": 0.72, "turn": 0.0},
	{"kind": Kind.COVER_PILLAR, "x": -17.00, "z": 17.00, "radius": 0.40, "turn": 270.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": -4.49, "z": 5.91, "radius": 0.30, "half": 0.72, "turn": 315.0},
	{"kind": Kind.COVER_WALL, "x": -5.91, "z": 4.49, "radius": 0.30, "half": 0.72, "turn": 315.0},
	{"kind": Kind.COVER_BARRIER, "x": -12.60, "z": 9.50, "radius": 0.20, "half": 0.80, "turn": 0.0},
	{"kind": Kind.COVER_CRATES, "x": -11.60, "z": 7.60, "radius": 0.62, "turn": 290.0},
	{"kind": Kind.COVER_WALL_CRACKED, "x": -13.00, "z": -17.00, "radius": 0.32, "half": 0.72, "turn": 180.0},
	{"kind": Kind.COVER_WALL, "x": -15.00, "z": -17.00, "radius": 0.30, "half": 0.72, "turn": 180.0},
	{"kind": Kind.COVER_WALL, "x": -17.00, "z": -15.00, "radius": 0.30, "half": 0.72, "turn": 270.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": -17.00, "z": -13.00, "radius": 0.30, "half": 0.72, "turn": 270.0},
	{"kind": Kind.COVER_PILLAR, "x": -17.00, "z": -17.00, "radius": 0.40, "turn": 180.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": -5.91, "z": -4.49, "radius": 0.30, "half": 0.72, "turn": 225.0},
	{"kind": Kind.COVER_WALL, "x": -4.49, "z": -5.91, "radius": 0.30, "half": 0.72, "turn": 225.0},
	{"kind": Kind.COVER_BARRIER, "x": -9.50, "z": -12.60, "radius": 0.20, "half": 0.80, "turn": 270.0},
	{"kind": Kind.COVER_CRATES, "x": -7.60, "z": -11.60, "radius": 0.62, "turn": 200.0},
	{"kind": Kind.COVER_WALL_CRACKED, "x": 17.00, "z": -13.00, "radius": 0.32, "half": 0.72, "turn": 90.0},
	{"kind": Kind.COVER_WALL, "x": 17.00, "z": -15.00, "radius": 0.30, "half": 0.72, "turn": 90.0},
	{"kind": Kind.COVER_WALL, "x": 15.00, "z": -17.00, "radius": 0.30, "half": 0.72, "turn": 180.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": 13.00, "z": -17.00, "radius": 0.30, "half": 0.72, "turn": 180.0},
	{"kind": Kind.COVER_PILLAR, "x": 17.00, "z": -17.00, "radius": 0.40, "turn": 90.0},
	{"kind": Kind.COVER_WALL_BROKEN, "x": 4.49, "z": -5.91, "radius": 0.30, "half": 0.72, "turn": 135.0},
	{"kind": Kind.COVER_WALL, "x": 5.91, "z": -4.49, "radius": 0.30, "half": 0.72, "turn": 135.0},
	{"kind": Kind.COVER_BARRIER, "x": 12.60, "z": -9.50, "radius": 0.20, "half": 0.80, "turn": 180.0},
	{"kind": Kind.COVER_CRATES, "x": 11.60, "z": -7.60, "radius": 0.62, "turn": 110.0},
	{"kind": Kind.DESERT_ROCK, "x": 1.2, "z": 21.0, "radius": 0.90, "turn": 162.9},
	{"kind": Kind.DESERT_ROCK, "x": -1.0, "z": 21.8, "radius": 0.90, "turn": 201.5},
	{"kind": Kind.DESERT_ROCK, "x": 1.2, "z": -21.0, "radius": 0.90, "turn": 332.7},
	{"kind": Kind.DESERT_ROCK, "x": -1.0, "z": -20.2, "radius": 0.90, "turn": 167.6},
	{"kind": Kind.DESERT_ROCK, "x": 18.6, "z": 1.4, "radius": 0.90, "turn": 182.8},
	{"kind": Kind.DESERT_ROCK, "x": 20.0, "z": -1.1, "radius": 0.90, "turn": 211.5},
	{"kind": Kind.DESERT_ROCK, "x": -19.8, "z": 0.0, "radius": 0.90, "turn": 66.5},
	{"kind": Kind.DESERT_ROCK, "x": -22.0, "z": -1.1, "radius": 0.90, "turn": 184.3},
	{"kind": Kind.PALM, "x": -24.3, "z": -25.5, "radius": 0.40, "turn": 0.0},
	{"kind": Kind.PALM, "x": -27.3, "z": -24.7, "radius": 0.40, "turn": 61.0},
	{"kind": Kind.PALM, "x": -26.5, "z": -27.7, "radius": 0.40, "turn": 122.0},
	{"kind": Kind.PALM, "x": 27.7, "z": 26.5, "radius": 0.40, "turn": 0.0},
	{"kind": Kind.PALM, "x": 24.7, "z": 27.3, "radius": 0.40, "turn": 61.0},
	{"kind": Kind.PALM, "x": 25.5, "z": 24.3, "radius": 0.40, "turn": 122.0},
	{"kind": Kind.CACTUS_PLANT, "x": -24.0, "z": -10.0, "radius": 0.40, "turn": 226.8},
	{"kind": Kind.DESERT_ROCK, "x": 24.0, "z": 10.0, "radius": 0.90, "turn": 285.5},
	{"kind": Kind.CACTUS_PLANT, "x": -5.0, "z": -26.0, "radius": 0.40, "turn": 33.9},
	{"kind": Kind.DESERT_ROCK, "x": 5.0, "z": 26.0, "radius": 0.90, "turn": 109.2},
	{"kind": Kind.CACTUS_PLANT, "x": -26.0, "z": 18.0, "radius": 0.40, "turn": 32.6},
	{"kind": Kind.DESERT_ROCK, "x": 26.0, "z": -18.0, "radius": 0.90, "turn": 291.5},
	{"kind": Kind.CACTUS_PLANT, "x": -12.0, "z": -4.0, "radius": 0.40, "turn": 249.6},
	{"kind": Kind.DESERT_ROCK, "x": 12.0, "z": 4.0, "radius": 0.90, "turn": 15.1},
	{"kind": Kind.CACTUS_PLANT, "x": -4.0, "z": 12.0, "radius": 0.40, "turn": 353.6},
	{"kind": Kind.DESERT_ROCK, "x": 4.0, "z": -12.0, "radius": 0.90, "turn": 347.3},
	{"kind": Kind.CACTUS_PLANT, "x": -20.0, "z": -24.0, "radius": 0.40, "turn": 235.4},
	{"kind": Kind.DESERT_ROCK, "x": 20.0, "z": 24.0, "radius": 0.90, "turn": 221.6},
	{"kind": Kind.CACTUS_PLANT, "x": 23.0, "z": -25.0, "radius": 0.40, "turn": 56.7},
	{"kind": Kind.DESERT_ROCK, "x": -23.0, "z": 25.0, "radius": 0.90, "turn": 5.4},
	{"kind": Kind.CACTUS_PLANT, "x": -17.0, "z": -1.0, "radius": 0.40, "turn": 190.2},
	{"kind": Kind.DESERT_ROCK, "x": 17.0, "z": 1.0, "radius": 0.90, "turn": 21.4},
]

## Bu süreçte geçerli engeller (av ya da düello).
static var current: Array[Dictionary] = OBSTACLES
## Geçerli yürünebilir alan ve geçilemez dikdörtgenler (av ya da düello).
static var bounds: Rect2 = DEFAULT_BOUNDS
static var blocks: Array[Rect2] = []
## Düello kapalıyken kullanılacak av haritası (oynanan bölümün haritası).
static var hunt_layout: Array[Dictionary] = OBSTACLES
static var hunt_name: String = "forest"
## `current` her değiştiğinde artar; görsel sahne buna bakıp yeniden kurulur.
static var revision: int = 0


## Düello yerleşimine geçer (false: av haritası). `showdown`: düello yerine
## Kuzgun Kapışı haritası. Değiştiyse true döner.
static func use_duel(on: bool, showdown: bool = false) -> bool:
	var wanted := (SHOWDOWN_OBSTACLES if showdown else DUEL_OBSTACLES) if on else hunt_layout
	if current == wanted:
		return false
	current = wanted
	_apply_area(("showdown" if showdown else "") if on else hunt_name)
	revision += 1
	return true


## Av haritasını seçer ("forest", "marsh", "frost"; bilinmeyen ad: orman). Düello
## açıksa yalnızca kaydedilir, düello bitince geçerli olur. Değiştiyse true.
static func use_hunt_layout(layout_name: String) -> bool:
	if not LAYOUTS.has(layout_name):
		layout_name = "forest"
	var wanted: Array[Dictionary] = LAYOUTS[layout_name]
	hunt_layout = wanted
	hunt_name = layout_name
	if is_duel() or current == wanted:
		return false
	current = wanted
	_apply_area(layout_name)
	revision += 1
	return true


## Haritanın sınırını ve geçilemez dikdörtgenlerini geçerli yapar ("": düello).
static func _apply_area(layout_name: String) -> void:
	bounds = BOUNDS.get(layout_name, DEFAULT_BOUNDS)
	blocks.assign(BLOCKS.get(layout_name, []))


## Haritanın yürünebilir alanı (av için; düello kare arenadır).
static func bounds_of(layout_name: String) -> Rect2:
	return BOUNDS.get(layout_name, DEFAULT_BOUNDS)


static func blocks_of(layout_name: String) -> Array[Rect2]:
	var result: Array[Rect2] = []
	result.assign(BLOCKS.get(layout_name, []))
	return result


## Haritanın iyileştiren alanları (yoksa boş).
static func heal_zones(layout_name: String) -> Array:
	return HEALS.get(layout_name, [])


## Nokta, alanlardan birinin içinde mi?
static func in_zone(position: Vector3, zones: Array) -> bool:
	for zone: Dictionary in zones:
		var dx: float = position.x - (zone["x"] as float)
		var dz: float = position.z - (zone["z"] as float)
		var r: float = zone["radius"]
		if dx * dx + dz * dz <= r * r:
			return true
	return false


static func is_duel() -> bool:
	return current == DUEL_OBSTACLES or current == SHOWDOWN_OBSTACLES


static func is_showdown() -> bool:
	return current == SHOWDOWN_OBSTACLES


## Engelin çevresinden dolanmaya bu mesafeden başlanır (metre).
const STEER_LOOKAHEAD: float = 1.6


## `radius` yarıçaplı bir karakteri engellerin dışına ve arena sınırının içine
## iter. Aynı girdi her zaman aynı sonucu verir.
static func resolve(position: Vector3, radius: float, obstacles: Array[Dictionary] = [],
		area: Rect2 = Rect2(), rects: Array[Rect2] = []) -> Vector3:
	var custom := not obstacles.is_empty()
	if obstacles.is_empty():
		obstacles = current
	if area.size == Vector2.ZERO:
		area = DEFAULT_BOUNDS if custom else bounds
	if rects.is_empty() and not custom:
		rects = blocks
	var p := Vector3(position.x, 0.0, position.z)
	for obstacle in obstacles:
		var core := core_point(obstacle, Vector2(p.x, p.z))
		var cx: float = core.x
		var cz: float = core.y
		var reach: float = (obstacle["radius"] as float) + radius
		var dx := p.x - cx
		var dz := p.z - cz
		var distance_squared := dx * dx + dz * dz
		if distance_squared >= reach * reach:
			continue
		var distance := sqrt(distance_squared)
		if distance < 0.0001:
			# Tam merkezde: belirli (deterministik) bir yöne it.
			p.x = cx + reach
			p.z = cz
		else:
			p.x = cx + dx / distance * reach
			p.z = cz + dz / distance * reach
	for rect in rects:
		p = _push_out_of_rect(p, rect.grow(radius))
	p.x = clampf(p.x, area.position.x, area.end.x)
	p.z = clampf(p.z, area.position.y, area.end.y)
	return p


## Dikdörtgenin içindeki noktayı en yakın kenarına iter (kenarın dışı değişmez).
static func _push_out_of_rect(p: Vector3, rect: Rect2) -> Vector3:
	if p.x <= rect.position.x or p.x >= rect.end.x or p.z <= rect.position.y or p.z >= rect.end.y:
		return p
	var to_left := p.x - rect.position.x
	var to_right := rect.end.x - p.x
	var to_top := p.z - rect.position.y
	var to_bottom := rect.end.y - p.z
	var least := minf(minf(to_left, to_right), minf(to_top, to_bottom))
	if least == to_bottom:
		p.z = rect.end.y
	elif least == to_top:
		p.z = rect.position.y
	elif least == to_left:
		p.x = rect.position.x
	else:
		p.x = rect.end.x
	return p


## Verilen nokta bir engelin içinde mi (ya da `radius` kadar yakınında mı)?
static func is_blocked(position: Vector3, radius: float, obstacles: Array[Dictionary] = [],
		rects: Array[Rect2] = []) -> bool:
	if obstacles.is_empty():
		obstacles = current
		if rects.is_empty():
			rects = blocks
	for rect in rects:
		if rect.grow(radius).has_point(Vector2(position.x, position.z)):
			return true
	for obstacle in obstacles:
		var reach: float = (obstacle["radius"] as float) + radius
		var core := core_point(obstacle, Vector2(position.x, position.z))
		var dx: float = position.x - core.x
		var dz: float = position.z - core.y
		if dx * dx + dz * dz < reach * reach - 0.0001:
			return true
	return false


## Yapay zekâ için basit dolanma: `direction` yönünde yürüyen karakterin önünde
## engel varsa, yönü engelin çevresinden dolanacak şekilde büker. Yol bulma
## değildir; tek tek duran yuvarlak engeller için yeterlidir.
static func steer(
	position: Vector3,
	direction: Vector3,
	radius: float,
	obstacles: Array[Dictionary] = []
) -> Vector3:
	var uses_current := obstacles.is_empty()
	if obstacles.is_empty():
		obstacles = current
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return Vector3.ZERO
	flat = flat.normalized()
	if uses_current and not blocks.is_empty():
		var around := _steer_around_rects(position, flat, radius, position + Vector3(direction.x, 0.0, direction.z))
		if around != Vector3.ZERO:
			return around
	var best_weight := 0.0
	var best_tangent := Vector3.ZERO
	for obstacle in obstacles:
		var reach: float = (obstacle["radius"] as float) + radius + 0.1
		# Duvar parçası: önündeki en yakın noktasından dolanılır.
		var core := core_point(obstacle, Vector2(position.x + flat.x * STEER_LOOKAHEAD,
			position.z + flat.z * STEER_LOOKAHEAD))
		var to_center := Vector3(core.x - position.x, 0.0, core.y - position.z)
		var along := to_center.dot(flat)
		var distance := to_center.length()
		if along <= 0.0 or distance > reach + STEER_LOOKAHEAD:
			continue
		# Yürüyüş çizgisinin engel merkezine yan uzaklığı.
		var side := flat.x * to_center.z - flat.z * to_center.x
		if absf(side) >= reach:
			continue
		# Merkez soldaysa sağdan, sağdaysa soldan dolan. Tam karşıdaysa hep aynı yandan.
		var tangent := Vector3(-to_center.z, 0.0, to_center.x) / maxf(distance, 0.0001)
		if side > 0.0:
			tangent = -tangent
		var weight := clampf(1.0 - (distance - reach) / STEER_LOOKAHEAD, 0.0, 1.0)
		if weight > best_weight:
			best_weight = weight
			best_tangent = tangent
	if best_weight <= 0.0:
		return flat
	var steered := flat.lerp(best_tangent, best_weight)
	if steered.length_squared() < 0.0001:
		return best_tangent
	return steered.normalized()


## Kareye yakın engel (krater çukuru): köprü yoktur, köşelerinden dolanılır.
## Nehir mantığı (uca git, karşıya geç) hedef engelin yanındayken ileri geri
## salınıp botu kilitliyordu.
const SQUARE_BLOCK_RATIO: float = 1.3


## Engelin dışındaki dört köşe ve hedeften küçük bir görünürlük ağı kurar,
## hedefe en kısa yolun ilk adımına yürür. Köşeler büyütülmüş dikdörtgenin
## biraz dışındadır; iki nokta arasındaki doğru engele girmiyorsa görünür sayılır.
static func _steer_around_square(position: Vector3, grown: Rect2, target: Vector3) -> Vector3:
	var out := 0.3
	var start := Vector2(position.x, position.z)
	var goal := Vector2(target.x, target.z)
	var nodes: Array[Vector2] = [start,
		Vector2(grown.position.x - out, grown.position.y - out), Vector2(grown.end.x + out, grown.position.y - out),
		Vector2(grown.end.x + out, grown.end.y + out), Vector2(grown.position.x - out, grown.end.y + out),
		goal]
	var solid := grown.grow(-0.02)
	var dist: Array[float] = []
	var first: Array[int] = []
	var done: Array[bool] = []
	for n in nodes.size():
		dist.append(INF)
		first.append(-1)
		done.append(false)
	dist[0] = 0.0
	for _step in nodes.size():
		var u := -1
		for n in nodes.size():
			if not done[n] and dist[n] < INF and (u < 0 or dist[n] < dist[u]):
				u = n
		if u < 0 or u == nodes.size() - 1:
			break
		done[u] = true
		for v in nodes.size():
			if done[v] or nodes[u].distance_to(nodes[v]) < 0.2 or _segment_hits_rect(nodes[u], nodes[v], solid):
				continue
			var d := dist[u] + nodes[u].distance_to(nodes[v])
			if d < dist[v]:
				dist[v] = d
				first[v] = v if u == 0 else first[u]
	var hop := first[nodes.size() - 1]
	if hop < 0:
		return Vector3.ZERO
	var to_hop := nodes[hop] - start
	return Vector3(to_hop.x, 0.0, to_hop.y).normalized()


## a-b doğru parçası dikdörtgenin içinden geçiyor mu (Liang-Barsky).
static func _segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var checks: Array[Vector2] = [Vector2(-d.x, a.x - rect.position.x), Vector2(d.x, rect.end.x - a.x),
		Vector2(-d.y, a.y - rect.position.y), Vector2(d.y, rect.end.y - a.y)]
	for c in checks:
		if absf(c.x) < 0.000001:
			if c.y < 0.0:
				return false
			continue
		var t := c.y / c.x
		if c.x < 0.0:
			t0 = maxf(t0, t)
		else:
			t1 = minf(t1, t)
		if t0 > t1:
			return false
	return true


## Önünde geçilemez bir dikdörtgen (lav) varsa onun açık ucuna (köprü ya da
## boşluk) doğru yön döner; yoksa Vector3.ZERO. Uzun kenarı boyunca dolanılır;
## sınıra (kanyon duvarına) dayanan uç kapalı sayılır.
static func _steer_around_rects(position: Vector3, flat: Vector3, radius: float, target: Vector3) -> Vector3:
	var ahead := position + flat * (radius + STEER_LOOKAHEAD)
	for rect in blocks:
		var grown := rect.grow(radius + 0.05)
		if not grown.has_point(Vector2(ahead.x, ahead.z)) or grown.has_point(Vector2(position.x, position.z)):
			continue
		if maxf(rect.size.x, rect.size.y) < minf(rect.size.x, rect.size.y) * SQUARE_BLOCK_RATIO:
			return _steer_around_square(position, grown, target)
		var along_x := rect.size.x >= rect.size.y
		var exits: Array[Vector3] = []
		var margin := radius + 0.35
		if along_x:
			var cz := rect.get_center().y
			if rect.position.x - bounds.position.x > margin * 2.0:
				exits.append(Vector3(rect.position.x - margin, 0.0, cz))
			if bounds.end.x - rect.end.x > margin * 2.0:
				exits.append(Vector3(rect.end.x + margin, 0.0, cz))
		else:
			var cx := rect.get_center().x
			if rect.position.y - bounds.position.y > margin * 2.0:
				exits.append(Vector3(cx, 0.0, rect.position.y - margin))
			if bounds.end.y - rect.end.y > margin * 2.0:
				exits.append(Vector3(cx, 0.0, rect.end.y + margin))
		# Başka bir duvarın içine düşen uç çıkış değildir (duvarların birleştiği köşe).
		for e in range(exits.size() - 1, -1, -1):
			for other in blocks:
				if other != rect and other.grow(radius).has_point(Vector2(exits[e].x, exits[e].z)):
					exits.remove_at(e)
					break
		if exits.is_empty():
			continue
		var best := exits[0]
		for exit in exits:
			if exit.distance_squared_to(position) < best.distance_squared_to(position):
				best = exit
		var to_exit := Vector3(best.x - position.x, 0.0, best.z - position.z)
		# Nehrin kıyısında, ucuna doğru yürür (nehre girmeden). Uca varınca
		# açıklıktan (köprüden) karşıya, gitmek istediği yöne geçer.
		if along_x:
			if absf(to_exit.x) > 0.3:
				to_exit.z = 0.0
			else:
				to_exit = Vector3(to_exit.x, 0.0, signf(flat.z) if flat.z != 0.0 else 1.0)
		else:
			if absf(to_exit.z) > 0.3:
				to_exit.x = 0.0
			else:
				to_exit = Vector3(signf(flat.x) if flat.x != 0.0 else 1.0, 0.0, to_exit.z)
		return to_exit.normalized()
	return Vector3.ZERO


# --- Siper (Kapışma ve Düello) ---
# Düz atışlar (ok, yelpaze okları, atılış) ve yakın dövüş ilk engelde kesilir;
# havadan düşen alan saldırıları (büyü, meteor, sıçrayış inişi) duvarı aşar.
# Sunucu isabeti, nişan göstergesi ve ok görseli aynı fonksiyonları kullanır.
# Engel "half" alanı taşıyorsa dairenin değil kapsülün (duvar parçası)
# yarıçapıdır: "turn" yönünde ±half uzanan bir doğru parçasının çevresi.

## Atışı kesmeyen ince engeller (palmiye gövdesi, kaktüs).
const SEE_THROUGH: Array[int] = [Kind.PALM, Kind.CACTUS_PLANT]
## Çalılıktaki oyuncu bu mesafeden (m) yakındaki rakibe görünür.
const BUSH_REVEAL_DISTANCE: float = 3.0
## Saldıran ya da hasar alan çalıdaki oyuncu bu kadar tick görünür kalır (1 sn).
const BUSH_REVEAL_TICKS: int = 30


## Siper kuralı bu haritada geçerli mi (yalnızca Kapışma ve Düello).
static func cover_active() -> bool:
	return is_duel()


## Engelin bu noktaya en yakın merkez noktası (daire: merkezi; duvar: ekseni
## üzerindeki en yakın nokta).
static func core_point(obstacle: Dictionary, p: Vector2) -> Vector2:
	var center := Vector2(obstacle["x"] as float, obstacle["z"] as float)
	var half: float = obstacle.get("half", 0.0)
	if half <= 0.0:
		return center
	var axis := wall_axis(obstacle)
	return center + axis * clampf((p - center).dot(axis), -half, half)


## Duvarın uzandığı yön (x, z). Görselin "turn" dönüşüyle aynı: modelin +X ekseni.
static func wall_axis(obstacle: Dictionary) -> Vector2:
	var t := deg_to_rad(obstacle.get("turn", 0.0) as float)
	return Vector2(cos(t), -sin(t))


## `from`dan `direction` yönünde `length` metre giden atış ilk siperde kaç metre
## sonra kesilir (kesilmiyorsa `length`). Siper kuralı kapalıysa hep `length`.
static func cover_distance(from: Vector3, direction: Vector3, length: float,
		obstacles: Array[Dictionary] = []) -> float:
	if obstacles.is_empty():
		if not cover_active():
			return length
		obstacles = current
	var dir := Vector2(direction.x, direction.z)
	if dir.length_squared() < 0.000001 or length <= 0.0:
		return length
	dir = dir.normalized()
	var a := Vector2(from.x, from.z)
	var best := length
	for obstacle in obstacles:
		if SEE_THROUGH.has(obstacle["kind"]):
			continue
		var hit := _ray_enters(a, dir, best, obstacle)
		if hit < best:
			best = hit
	return best


## İki nokta arasında siper var mı (siper kuralı kapalıysa hep false).
static func shot_blocked(from: Vector3, to: Vector3, obstacles: Array[Dictionary] = []) -> bool:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 0.001:
		return false
	return cover_distance(from, flat, length, obstacles) < length - 0.001


## Işın (a + dir * t, 0 <= t <= limit) engele hangi t'de girer; girmiyorsa INF.
## Atan engelin içindeyse (duvara yapışık) o engel sayılmaz.
static func _ray_enters(a: Vector2, dir: Vector2, limit: float, obstacle: Dictionary) -> float:
	var r: float = obstacle["radius"]
	var half: float = obstacle.get("half", 0.0)
	var center := Vector2(obstacle["x"] as float, obstacle["z"] as float)
	# Hızlı eleme: kapsülü saran daire ışının erişiminde değilse geç.
	var reach := r + half
	var to_center := center - a
	var along := clampf(to_center.dot(dir), 0.0, limit)
	if (a + dir * along).distance_squared_to(center) > reach * reach:
		return INF
	if half <= 0.0:
		return _ray_circle(a, dir, limit, center, r)
	if a.distance_squared_to(core_point(obstacle, a)) < r * r:
		return INF
	var axis := wall_axis(obstacle)
	var p := center - axis * half
	var q := center + axis * half
	var best := minf(_ray_circle(a, dir, limit, p, r), _ray_circle(a, dir, limit, q, r))
	# Kapsülün iki yan kenarı (eksene paralel, r uzakta).
	var normal := Vector2(-axis.y, axis.x)
	for side: float in [1.0, -1.0]:
		var t := _ray_segment(a, dir, p + normal * r * side, q + normal * r * side)
		if t <= limit:
			best = minf(best, t)
	return best


static func _ray_circle(a: Vector2, dir: Vector2, limit: float, c: Vector2, r: float) -> float:
	var m := a - c
	var b := m.dot(dir)
	var cc := m.length_squared() - r * r
	if cc <= 0.0:
		return INF
	var disc := b * b - cc
	if disc < 0.0:
		return INF
	var t := -b - sqrt(disc)
	if t < 0.0 or t > limit:
		return INF
	return t


static func _ray_segment(a: Vector2, dir: Vector2, p: Vector2, q: Vector2) -> float:
	var e := q - p
	var denom := dir.cross(e)
	if absf(denom) < 0.000001:
		return INF
	var w := p - a
	var t := w.cross(e) / denom
	var u := w.cross(dir) / denom
	if t < 0.0 or u < 0.0 or u > 1.0:
		return INF
	return t


## Kuzgun Kapışı'nın çalılıkları: (x, z, yarıçap). Yürümeyi engellemez.
const SHOWDOWN_BUSHES: Array[Vector3] = [
	Vector3(21.0, 6.0, 1.8),
	Vector3(9.0, -10.0, 1.5),
	Vector3(-6.0, 21.0, 1.8),
	Vector3(10.0, 9.0, 1.5),
	Vector3(-21.0, -6.0, 1.8),
	Vector3(-9.0, 10.0, 1.5),
	Vector3(6.0, -21.0, 1.8),
	Vector3(-10.0, -9.0, 1.5),
]


## Bu haritadaki çalılıklar (yalnızca Kapışma).
static func bushes() -> Array[Vector3]:
	if is_showdown():
		return SHOWDOWN_BUSHES
	return []


static func in_bush(position: Vector3, list: Array[Vector3] = []) -> bool:
	if list.is_empty():
		list = bushes()
	for bush in list:
		var dx := position.x - bush.x
		var dz := position.z - bush.y
		if dx * dx + dz * dz <= bush.z * bush.z:
			return true
	return false


## Çalıdaki oyuncu `viewer`dan gizli mi: çalının içinde, bakan uzakta ve son
## saldırısı (ya da hasar alması) BUSH_REVEAL_TICKS'ten eski.
static func hidden_in_bush(position: Vector3, viewer: Vector3, last_action_tick: int, tick: int,
		list: Array[Vector3] = []) -> bool:
	if not in_bush(position, list):
		return false
	if tick - last_action_tick < BUSH_REVEAL_TICKS:
		return false
	var dx := position.x - viewer.x
	var dz := position.z - viewer.z
	return dx * dx + dz * dz > BUSH_REVEAL_DISTANCE * BUSH_REVEAL_DISTANCE
