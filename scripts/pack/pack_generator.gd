class_name PackGenerator
extends RefCounted
## Rolls the contents of one 10-card booster.
## 7 commons, 2 uncommons, 1 rare slot. About 1 pack in 4 swaps the last common
## for a reverse-holo common or uncommon. A hidden pity meter guarantees a
## missing rare-slot card after a run of packs with nothing new.

const RARE_SLOT_ODDS := [
	[CardData.Rarity.RARE, 70.0],
	[CardData.Rarity.HOLO, 22.0],
	[CardData.Rarity.ULTRA, 6.5],
	[CardData.Rarity.SECRET, 1.5],
]
const COMMONS_PER_PACK := 7
const UNCOMMONS_PER_PACK := 2
const REVERSE_HOLO_CHANCE := 0.25
const GOD_PACK_CHANCE := 1.0 / 300.0
## Packs in a row with no new rare-slot card before the pity kicks in.
const PITY_THRESHOLD := 8


class PackResult:
	extends RefCounted
	var set_id: String = ""
	var cards: Array[PulledCard] = []
	var god_pack: bool = false
	var pity_triggered: bool = false

	func best_tier() -> int:
		var best := 0
		for p in cards:
			best = maxi(best, p.tier())
		return best

	func rare_slot() -> PulledCard:
		return cards[cards.size() - 1] if not cards.is_empty() else null

	func total_value() -> float:
		var v := 0.0
		for p in cards:
			v += p.value
		return v


var rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()


## `owned` maps collection keys to counts; it is only read, never changed.
func generate(set_info: SetInfo, owned: Dictionary, pity_count: int, force_god: bool = false) -> PackResult:
	var result := PackResult.new()
	result.set_id = set_info.id
	result.god_pack = force_god or rng.randf() < GOD_PACK_CHANCE

	var commons := _pick_distinct(set_info.pool(CardData.Rarity.COMMON), COMMONS_PER_PACK)
	var uncommons := _pick_distinct(set_info.pool(CardData.Rarity.UNCOMMON), UNCOMMONS_PER_PACK)

	for c in commons:
		result.cards.append(PulledCard.new(c, result.god_pack))
	for c in uncommons:
		result.cards.append(PulledCard.new(c, result.god_pack))

	if not result.god_pack and rng.randf() < REVERSE_HOLO_CHANCE and not result.cards.is_empty():
		var pool := set_info.pool(CardData.Rarity.COMMON) + set_info.pool(CardData.Rarity.UNCOMMON)
		# The reverse holo sits in the last common slot, just before the uncommons.
		result.cards[COMMONS_PER_PACK - 1] = PulledCard.new(pool[rng.randi() % pool.size()], true)

	var tier := roll_rare_tier()
	if result.god_pack:
		tier = maxi(tier, CardData.Rarity.HOLO) as CardData.Rarity
	var rare: CardData = null
	if pity_count >= PITY_THRESHOLD:
		rare = _pick_missing_rare(set_info, owned, tier)
		result.pity_triggered = rare != null
	if rare == null:
		var pool := set_info.pool(tier)
		if pool.is_empty():
			pool = set_info.pool(CardData.Rarity.RARE)
		rare = pool[rng.randi() % pool.size()]
	result.cards.append(PulledCard.new(rare, false))

	_mark_new(result, owned)
	return result


func roll_rare_tier() -> CardData.Rarity:
	var total := 0.0
	for entry in RARE_SLOT_ODDS:
		total += entry[1]
	var r := rng.randf() * total
	for entry in RARE_SLOT_ODDS:
		r -= entry[1]
		if r < 0.0:
			return entry[0]
	return CardData.Rarity.RARE


func _pick_distinct(pool: Array, count: int) -> Array:
	var copy := pool.duplicate()
	var out := []
	for i in mini(count, copy.size()):
		var j := rng.randi_range(i, copy.size() - 1)
		var tmp = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
		out.append(copy[i])
	return out


## A rare-slot card the player is missing: the rolled tier first, then the
## lower tiers, then the higher ones.
func _pick_missing_rare(set_info: SetInfo, owned: Dictionary, tier: int) -> CardData:
	var order := [tier]
	for t in range(tier - 1, CardData.Rarity.RARE - 1, -1):
		order.append(t)
	for t in range(tier + 1, CardData.Rarity.SECRET + 1):
		order.append(t)
	for t in order:
		var missing := []
		for c: CardData in set_info.pool(t):
			if owned.get(c.key(), 0) <= 0:
				missing.append(c)
		if not missing.is_empty():
			return missing[rng.randi() % missing.size()]
	return null


func _mark_new(result: PackResult, owned: Dictionary) -> void:
	var seen := {}
	for p in result.cards:
		var k := p.key()
		p.is_new = owned.get(k, 0) <= 0 and not seen.has(k)
		seen[k] = true
