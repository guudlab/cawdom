class_name HuntScore
extends RefCounted
## Av sonu değerlendirmesi: yıldız sayısı ve en çok katkı yapan oyuncu (MVP).
## Saf fonksiyonlardır; yıldızı sunucu hesaplar, istemci yalnızca gösterir.
##
## PLACEHOLDER: Yıldız kuralı geçicidir (yalnızca yere düşme sayısına bakar).
## Süre, zorluk ve görev hedefleri ekonomi fazında eklenecek.

const MAX_STARS: int = 3


## Avın yıldızı. Yenilgi 0 yıldızdır. Zaferde: kimse yere düşmediyse 3; yere
## düşme sayısı oyuncu sayısını aşmadıysa 2; aksi halde 1.
static func stars(victory: bool, total_downs: int, player_count: int) -> int:
	if not victory:
		return 0
	if total_downs <= 0:
		return MAX_STARS
	if total_downs <= maxi(player_count, 1):
		return 2
	return 1


## En çok hasar veren oyuncunun `damages` içindeki sırası; kimse hasar
## vermediyse -1. Eşitlikte listede önce gelen kazanır.
static func mvp_index(damages: Array[int]) -> int:
	var best := -1
	var best_damage := 0
	for i in damages.size():
		if damages[i] > best_damage:
			best_damage = damages[i]
			best = i
	return best
