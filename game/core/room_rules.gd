class_name RoomRules
extends RefCounted
## Bekleme odası kuralları (oyundan önce arkadaş toplama). Saf fonksiyonlardır.
##
## Oda sahibi "Oda oluştur" deyince oda açılır ama oyun başlamaz: kod ekranda
## görünür, arkadaşlar katılır. Oda sahibi "Başla" ya da "Botlarla başla"
## deyince oyun başlar. Botlar yalnızca "Botlarla başla" ile gelir.


## Odadaki kişi sayısı (gerçek oyuncular) bu modla başlamaya yetiyor mu?
## Av tek başına da başlar; düello için iki takımda da birer oyuncu gerekir
## (yuvalar sırayla iki takıma dağıldığı için iki kişi yeter).
static func can_start(duel: bool, humans: int) -> bool:
	if duel:
		return humans >= 2
	return humans >= 1


## "Botlarla başla"da kaç bot gelir. Düelloda iki takım `team_size` kişiye
## tamamlanır; avda takım tek başına oyunun takım boyuna (oyuncu + yoldaş)
## tamamlanır, iki ve daha çok oyuncu varsa bot gelmez.
static func bot_count(duel: bool, team_size: int, humans: int, free_slots: int) -> int:
	var seats := DuelRules.seats(team_size) if duel else 1 + Balance.SOLO_COMPANIONS
	return clampi(seats - humans, 0, maxi(free_slots, 0))


## Bekleme odasında gösterilecek yuva sayısı.
static func seat_count(duel: bool, team_size: int) -> int:
	return DuelRules.seats(team_size) if duel else Session.MAX_PLAYERS


## "Botlarla başla" bir şey değiştirir mi (boş yer var ve bot gelecek mi)?
static func bots_would_join(duel: bool, team_size: int, humans: int, free_slots: int) -> bool:
	return bot_count(duel, team_size, humans, free_slots) > 0
