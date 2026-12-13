class_name WalletRules
extends RefCounted
## Altının yanındaki paralar (Kaan, 2026-12-09):
##   - "feathers" Mavi Tüy: yeni kahramanların kilidini açar.
##   - "gems" Mavi Elmas: değerli para (Kraliyet Yolu, kostüm, dükkân). Güç
##     satın almaz.
##   - "level_points" Seviye Puanı: tek havuz; kahraman seviyesi bununla ve
##     altınla yükseltilir (ayrı PR).
## Kayıtta `wallet` sözlüğünde durur: {"feathers": int, "gems": int, "level_points": int}.
## Altın eskisi gibi ayrı tutulur (Nakama cüzdanı / TestSave "gold").

const CURRENCIES: Array[String] = ["feathers", "gems", "level_points"]


static func is_currency(id: String) -> bool:
	return CURRENCIES.has(id)


static func amount(progress: Dictionary, id: String) -> int:
	var wallet: Variant = progress.get("wallet", {})
	if wallet is Dictionary:
		return maxi(0, int((wallet as Dictionary).get(id, 0)))
	return 0


static func display_name(id: String) -> String:
	match id:
		"feathers":
			return "Mavi Tüy"
		"gems":
			return "Mavi Elmas"
		"level_points":
			return "Seviye Puanı"
	return id


static func texture_path(id: String) -> String:
	match id:
		# Ödül kartlarıyla aynı Fluent Emoji 3D resimleri (MIT).
		"feathers":
			return "res://assets/ui/rewards/fluent/feather.png"
		"gems":
			return "res://assets/ui/rewards/fluent/gem_stone.png"
		"level_points":
			return "res://assets/ui/rewards/fluent/glowing_star.png"
	return "res://assets/ui/rewards/fluent/coin.png"
