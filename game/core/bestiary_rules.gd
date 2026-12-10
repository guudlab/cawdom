class_name BestiaryRules
extends RefCounted
## Canavar Defteri (`res://data/bestiary.json`): avlarda yenilen 30 canavarın
## (20 sıradan, 10 boss) sayacı ve eşik ödülleri. Takımın yendiği her canavar,
## odadaki her gerçek oyuncunun defterine sayılır (botun kestiği de takımındır).
## Saf fonksiyonlardır.
##
## Kayıt (TestSave "bestiary"): {"kills": {tür: sayı}, "claimed": {tür: [eşik sırası, ...]}}.
##
## PLACEHOLDER: kayıt şimdilik cihazda (TestSave); sunucu gelince sayaçlar
## av ödülüyle birlikte sunucuya yazılacak.


static func table() -> Dictionary:
	return GameData.table("bestiary")


static func monsters() -> Array:
	return table().get("monsters", [])


static func count() -> int:
	return monsters().size()


static func entry(kind: String) -> Dictionary:
	for monster: Variant in monsters():
		if monster is Dictionary and str(monster.get("kind", "")) == kind:
			return monster
	return {}


static func has_kind(kind: String) -> bool:
	return not entry(kind).is_empty()


static func is_boss(kind: String) -> bool:
	return bool(entry(kind).get("boss", false))


static func _group(kind: String) -> String:
	return "boss" if is_boss(kind) else "regular"


## Eşikler (küçükten büyüğe).
static func tiers(kind: String) -> Array[int]:
	var result: Array[int] = []
	for value: Variant in table().get("tiers", {}).get(_group(kind), []):
		result.append(int(value))
	return result


static func reward(kind: String, tier: int) -> Dictionary:
	var list: Array = table().get("rewards", {}).get(_group(kind), [])
	if tier < 0 or tier >= list.size() or not (list[tier] is Dictionary):
		return {}
	return list[tier]


static func state_of(progress: Dictionary) -> Dictionary:
	var raw: Variant = progress.get("bestiary", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var kills: Dictionary = {}
	var raw_kills: Variant = saved.get("kills", {})
	if raw_kills is Dictionary:
		for kind: String in raw_kills:
			if has_kind(kind):
				kills[kind] = maxi(int(raw_kills[kind]), 0)
	var claimed: Dictionary = {}
	var raw_claimed: Variant = saved.get("claimed", {})
	if raw_claimed is Dictionary:
		for kind: String in raw_claimed:
			if has_kind(kind) and raw_claimed[kind] is Array:
				var list: Array = []
				for value: Variant in raw_claimed[kind]:
					list.append(int(value))
				claimed[kind] = list
	return {"kills": kills, "claimed": claimed}


static func kills_of(state: Dictionary, kind: String) -> int:
	return int((state.get("kills", {}) as Dictionary).get(kind, 0))


static func is_claimed(state: Dictionary, kind: String, tier: int) -> bool:
	return ((state.get("claimed", {}) as Dictionary).get(kind, []) as Array).has(tier)


## Ulaşılan eşik sayısı (0-3).
static func reached(state: Dictionary, kind: String) -> int:
	var kills := kills_of(state, kind)
	var result := 0
	for threshold in tiers(kind):
		if kills >= threshold:
			result += 1
	return result


static func can_claim(state: Dictionary, kind: String, tier: int) -> bool:
	return has_kind(kind) and tier >= 0 and tier < reached(state, kind) and not is_claimed(state, kind, tier)


## Alınabilecek ilk eşik (yoksa -1).
static func first_claimable(state: Dictionary, kind: String) -> int:
	for tier in tiers(kind).size():
		if can_claim(state, kind, tier):
			return tier
	return -1


## Sıradaki hedef eşik (hepsi geçildiyse -1).
static func next_threshold(state: Dictionary, kind: String) -> int:
	var kills := kills_of(state, kind)
	for threshold in tiers(kind):
		if kills < threshold:
			return threshold
	return -1


## Avda yenilenleri ekler (`kills`: {tür: sayı}; defterde olmayan türler atlanır).
static func add_kills(state: Dictionary, kills: Dictionary) -> Dictionary:
	var next := state.duplicate(true)
	var counts: Dictionary = next["kills"]
	for kind: String in kills:
		if has_kind(kind) and int(kills[kind]) > 0:
			counts[kind] = int(counts.get(kind, 0)) + int(kills[kind])
	return next


## Eşik ödülünü alır. Döner: {"state", "reward"} ya da alınamıyorsa boş sözlük.
static func claim(state: Dictionary, kind: String, tier: int) -> Dictionary:
	if not can_claim(state, kind, tier):
		return {}
	var next := state.duplicate(true)
	var claimed: Dictionary = next["claimed"]
	var list: Array = claimed.get(kind, [])
	list.append(tier)
	claimed[kind] = list
	return {"state": next, "reward": reward(kind, tier)}


## Görülen (en az bir kez yenilen) canavar sayısı.
static func seen_count(state: Dictionary) -> int:
	var result := 0
	for monster: Variant in monsters():
		if kills_of(state, str((monster as Dictionary).get("kind", ""))) > 0:
			result += 1
	return result


## Lobideki rozet: alınmayı bekleyen eşik ödülü sayısı.
static func claimable_count(progress: Dictionary) -> int:
	var state := state_of(progress)
	var result := 0
	for monster: Variant in monsters():
		var kind := str((monster as Dictionary).get("kind", ""))
		for tier in tiers(kind).size():
			if can_claim(state, kind, tier):
				result += 1
	return result
