class_name Customer
extends RefCounted
## A walk-in customer and the one thing they want today. Each visit is a short
## choice at the counter: deal, or turn them away. Never timed (cosy, not crunchy).

enum Type { KID, SET_COMPLETER, BULK_DUMPER, META_CHASER, INVESTOR, NOSTALGIC }
enum Request { BUY_PACKS, BUY_CARD, SELL_BULK, NOTHING }

const TYPE_NAMES := ["kid with pocket money", "set completer", "bulk dumper", "meta chaser", "investor type", "nostalgic adult"]
const WEIGHTS := [25, 20, 15, 15, 10, 15]
const FIRST_NAMES := ["Alfie", "Priya", "Mo", "Gwen", "Dev", "Nana Joan", "Kofi", "Hattie", "Big Steve", "Ines",
		"Tomasz", "Ruby", "Olu", "Fern", "Marcus", "Aisha", "Wilf", "Saoirse", "Jun", "Pip"]
## Retail markup on sealed packs over the distributor price.
const PACK_MARKUP := 1.3

var type: Type
var name := ""
var line := ""
var request := Request.NOTHING
var set_id := ""
var count := 0
## Collection key of the card wanted (BUY_CARD).
var card_key := ""
## Cards on offer (SELL_BULK): collection keys, may repeat.
var bulk_keys: Array[String] = []
var price := 0.0
## Pixel sprite colours and height.
var look := {}


static func type_name(t: Type) -> String:
	return TYPE_NAMES[t]


func title() -> String:
	return "%s · %s" % [name, TYPE_NAMES[type]]


func accept_label() -> String:
	match request:
		Request.BUY_PACKS:
			return "Sell %d for %s" % [count, Market.money(price)]
		Request.BUY_CARD:
			return "Sell for %s" % Market.money(price)
		Request.SELL_BULK:
			return "Buy the box for %s" % Market.money(price)
	return ""


## Whether the deal can go through with the player's current stock and money.
func can_accept() -> bool:
	match request:
		Request.BUY_PACKS:
			return GameState.pack_count(set_id) >= count
		Request.BUY_CARD:
			return GameState.owned(card_key) > 0
		Request.SELL_BULK:
			return GameState.money + 0.001 >= price
	return false


func cant_reason() -> String:
	match request:
		Request.BUY_PACKS:
			return "Not enough %s packs in stock." % CardDB.get_set(set_id).name
		Request.BUY_CARD:
			return "You don't have one. (They'll ask again another day.)"
		Request.SELL_BULK:
			return "Not enough in the till."
	return ""


# --------------------------------------------------------------------------
# Generation
# --------------------------------------------------------------------------

static func generate(rng: RandomNumberGenerator) -> Customer:
	var c := Customer.new()
	c.type = _weighted(rng) as Type
	c.name = FIRST_NAMES[rng.randi() % FIRST_NAMES.size()]
	c.look = _make_look(rng, c.type)
	match c.type:
		Type.KID:
			if rng.randf() < 0.6 and c._want_packs(rng, 1, 2, 1.0, ["pocket", "nogi"]):
				c.line = "Can I get %d pack%s of %s? I saved up!" % [c.count, "" if c.count == 1 else "s", CardDB.get_set(c.set_id).name]
			else:
				c._want_card(rng, func(k: String) -> bool: return _is_shiny(k), 0.8)
				c.line = "Have you got any shiny ones? I've only got pocket money though."
		Type.SET_COMPLETER:
			c._want_card(rng, func(k: String) -> bool: return CardDB.card_from_key(k).rarity >= CardData.Rarity.UNCOMMON, rng.randf_range(1.3, 1.7), true)
			c.line = "I'm one card off finishing my set. Please tell me you've got it."
		Type.BULK_DUMPER:
			c._offer_bulk(rng)
			c.line = "Clearing out the loft. Shoebox of %d cards, all yours for %s. Didn't check them." % [c.bulk_keys.size(), Market.money(c.price)]
		Type.META_CHASER:
			c._want_card(rng, func(k: String) -> bool:
				var cd := CardDB.card_from_key(k)
				return cd.game_id == "arcana" and cd.power >= 4, 1.0)
			c.line = "Need this for the regional meta. Market rate, cash, now."
		Type.INVESTOR:
			if c._want_packs(rng, 3, 6, 1.1, []):
				c.line = "I'll take %d sealed %s. It's an investment, you wouldn't understand." % [c.count, CardDB.get_set(c.set_id).name]
			else:
				c.line = "No sealed product? Shame. I'll be back."
		Type.NOSTALGIC:
			c._want_card(rng, func(k: String) -> bool: return _is_shiny(k), 1.4)
			c.line = "I had this one as a kid. My mum threw it out. I'll pay well."
	# Early on the shop owns few singles; some card hunters settle for packs instead.
	if c.request == Request.BUY_CARD and GameState.owned(c.card_key) <= 0 and rng.randf() < 0.5:
		var wanted := CardDB.card_from_key(c.card_key).name
		if c._want_packs(rng, 1, 3, 1.0, []):
			c.line = "Don't suppose you've got %s? No? I'll try my luck with %d pack%s of %s then." % [
				wanted, c.count, "" if c.count == 1 else "s", CardDB.get_set(c.set_id).name]
	return c


static func _weighted(rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in WEIGHTS:
		total += w
	var r := rng.randi() % total
	for i in WEIGHTS.size():
		r -= WEIGHTS[i]
		if r < 0:
			return i
	return 0


static func _make_look(rng: RandomNumberGenerator, t: Type) -> Dictionary:
	var skins := [Color(0.98, 0.84, 0.7), Color(0.87, 0.66, 0.5), Color(0.66, 0.46, 0.32), Color(0.45, 0.3, 0.2)]
	return {
		"skin": skins[rng.randi() % skins.size()],
		"hair": Color.from_hsv(rng.randf_range(0.02, 0.12), rng.randf_range(0.3, 0.8), rng.randf_range(0.15, 0.9)),
		"shirt": Color.from_hsv(rng.randf(), 0.55, 0.8),
		"legs": Color.from_hsv(rng.randf_range(0.55, 0.7), 0.4, rng.randf_range(0.25, 0.5)),
		"height": 0.7 if t == Type.KID else rng.randf_range(0.92, 1.08),
	}


static func _is_shiny(k: String) -> bool:
	var c := CardDB.card_from_key(k)
	return CardDB.key_is_reverse(k) or c.rarity in [CardData.Rarity.HOLO, CardData.Rarity.ULTRA, CardData.Rarity.SECRET]


## Sets this customer up to buy sealed packs the shop has in stock.
func _want_packs(rng: RandomNumberGenerator, lo: int, hi: int, markup: float, games: Array) -> bool:
	var options: Array[SetInfo] = []
	for s in GameState.sets_with_packs():
		if games.is_empty() or s.game_id in games:
			options.append(s)
	if options.is_empty():
		request = Request.NOTHING
		return false
	var s: SetInfo = options[rng.randi() % options.size()]
	request = Request.BUY_PACKS
	set_id = s.id
	count = mini(rng.randi_range(lo, hi), GameState.pack_count(s.id))
	price = snappedf(Market.pack_price(s.id) * PACK_MARKUP * markup * count, 0.01)
	return true


## Picks a card matching `filter`, usually one the player owns (spares first).
func _want_card(rng: RandomNumberGenerator, filter: Callable, multiplier: float, prefer_spares := false) -> void:
	request = Request.BUY_CARD
	var owned_matches: Array[String] = []
	var spares: Array[String] = []
	for k: String in GameState.collection:
		if GameState.owned(k) > 0 and filter.call(k):
			owned_matches.append(k)
			if GameState.owned(k) > 1:
				spares.append(k)
	var pick := ""
	if prefer_spares and not spares.is_empty():
		pick = spares[rng.randi() % spares.size()]
	elif not owned_matches.is_empty() and rng.randf() < 0.8:
		pick = owned_matches[rng.randi() % owned_matches.size()]
	else:
		# Something the shop may not have: still worth knowing for the want list.
		var sets := CardDB.available_sets()
		for attempt in 40:
			var s: SetInfo = sets[rng.randi() % sets.size()]
			var c: CardData = s.cards[rng.randi() % s.cards.size()]
			var k := c.key(c.rarity <= CardData.Rarity.UNCOMMON and rng.randf() < 0.5)
			if c.rarity != CardData.Rarity.PROMO and filter.call(k):
				pick = k
				break
	if pick == "":
		request = Request.NOTHING
		return
	card_key = pick
	var cd := CardDB.card_from_key(pick)
	price = snappedf(maxf(0.05, Market.price(cd, CardDB.key_is_reverse(pick)) * multiplier), 0.01)


func _offer_bulk(rng: RandomNumberGenerator) -> void:
	request = Request.SELL_BULK
	var sets := CardDB.available_sets()
	var s: SetInfo = sets[rng.randi() % sets.size()]
	set_id = s.id
	var pool := s.pool(CardData.Rarity.COMMON) + s.pool(CardData.Rarity.UNCOMMON)
	var n := rng.randi_range(40, 120)
	for i in n:
		bulk_keys.append((pool[rng.randi() % pool.size()] as CardData).key())
	# The occasional hidden gem.
	if rng.randf() < 0.18:
		var gems := s.pool(CardData.Rarity.RARE) + s.pool(CardData.Rarity.HOLO)
		bulk_keys[rng.randi() % n] = (gems[rng.randi() % gems.size()] as CardData).key()
	price = snappedf(n * 0.04, 0.5)
