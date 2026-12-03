class_name CompanionRules
extends RefCounted
## Yapay zekâ takım arkadaşı (yoldaş) kuralları. Saf fonksiyonlardır.
##
## Yoldaşlar odayı kuran oyuncu tek başınayken boş yuvaları doldurur ve bir
## arkadaş katılınca odadan çıkar. Ağda gerçek oyuncu değildirler: peer
## kimlikleri negatiftir (-1, -2 ...) ve girdileri sunucuda üretilir.

const NAME: String = "Yoldaş"
## Kahraman seçme sırası: önce Okçu ve Büyücü, sonra Şövalye.
const HERO_ORDER: Array[int] = [1, 2, 0]


static func is_companion(peer_id: int) -> bool:
	return peer_id < 0


## Odada kaç yoldaş olmalı. Yalnızca oda sahibi oynuyorsa (tek başına ya da
## yerel ağ odası), ayar açıksa ve odada tek gerçek oyuncu varsa.
static func desired_count(host_plays: bool, enabled: bool, humans: int, free_slots: int) -> int:
	if not host_plays or not enabled or humans != 1:
		return 0
	return clampi(Balance.SOLO_COMPANIONS, 0, maxi(free_slots, 0))


## Odada henüz kimsenin kullanmadığı kahramanı seçer; hepsi alınmışsa sıradakini.
static func pick_hero(taken: Array[int], index: int = 0) -> int:
	for hero in HERO_ORDER:
		if not taken.has(hero):
			return hero
	return HERO_ORDER[index % HERO_ORDER.size()]


## Kullanılmayan en büyük negatif kimlik (-1, -2, ...).
static func next_id(used: Array[int]) -> int:
	var id := -1
	while used.has(id):
		id -= 1
	return id


## Düelloda yapay zekâ rakiptir ve öyle adlandırılır (bot olduğu açıkça yazılır).
const RIVAL_NAME: String = "Rakip Bot"


## Birden çok gerçek oyunculu düelloda botun tarafsız adı (takımı halka
## renginden ve "rakip" etiketinden anlaşılır).
const DUEL_BOT_NAME: String = "Bot"


static func display_name(index: int, duel: bool = false) -> String:
	var base := RIVAL_NAME if duel else NAME
	return _numbered(base, index)


## Düelloda kaç bot olmalı: iki takım `team_size` kişiye tamamlanır. Yalnızca
## oda sahibi oynuyorsa (tek başına ya da yerel ağ odası) bot gelir.
static func duel_count(host_plays: bool, team_size: int, humans: int, free_slots: int) -> int:
	if not host_plays:
		return 0
	return clampi(DuelRules.seats(team_size) - humans, 0, maxi(free_slots, 0))


## Düello botunun adı. Odada tek gerçek oyuncu varsa (yuva 0, takım 0) onun
## tarafındaki bot "Yoldaş", karşı taraftaki "Rakip Bot" olur; birden çok
## oyuncu varken herkes için doğru olsun diye tarafsız "Bot" denir.
## `index`: aynı adı taşıyan botlar arasındaki sırası.
static func duel_name(slot: int, solo_human: bool, index: int) -> String:
	if not solo_human:
		return _numbered(DUEL_BOT_NAME, index)
	return _numbered(NAME if DuelRules.team_of_slot(slot) == 0 else RIVAL_NAME, index)


static func _numbered(base: String, index: int) -> String:
	return base if index == 0 else "%s %d" % [base, index + 1]
