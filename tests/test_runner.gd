extends Node
## Headless test runner. Run with:
##   godot --headless res://tests/test_runner.tscn
## Exits with code 0 when everything passes, 1 otherwise (used by CI).

const TEST_SLOT := 99
const SCENES := [
	"res://scenes/main_menu/main_menu.tscn",
	"res://scenes/shop/shop.tscn",
	"res://scenes/pack_opening/pack_opening.tscn",
	"res://scenes/binder/binder.tscn",
]

var _failures := 0
var _checks := 0


func _ready() -> void:
	await get_tree().process_frame
	test_scripts_compile()
	test_card_db()
	test_pack_structure()
	test_rare_slot_odds()
	test_pity()
	test_market()
	test_save_round_trip()
	test_customers()
	await test_scenes()
	print("\n%d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: ", what)


func test_scripts_compile() -> void:
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s: GDScript = load(d.path_join(f))
				check(s != null and s.can_instantiate() or (s != null and s.is_abstract()), "script compiles: " + f)


func test_card_db() -> void:
	var sets := CardDB.available_sets()
	check(sets.size() == 5, "five launch sets have data (got %d)" % sets.size())
	check(CardDB.games.size() == 5, "five games")
	var expected := {
		CardData.Rarity.COMMON: 80, CardData.Rarity.UNCOMMON: 40, CardData.Rarity.RARE: 20,
		CardData.Rarity.HOLO: 8, CardData.Rarity.ULTRA: 4, CardData.Rarity.SECRET: 2, CardData.Rarity.PROMO: 4,
	}
	for s in sets:
		check(s.cards.size() == 158, "%s has 158 cards" % s.id)
		for r in expected:
			check(s.pool(r).size() == expected[r], "%s rarity %d count" % [s.id, r])
		for c in s.cards:
			check(c.name != "" and c.art_id != "", "%s has a name and art id" % c.id)
	var full_arts := 0
	for s in sets:
		for c in s.pool(CardData.Rarity.ULTRA):
			if c.is_full_art():
				full_arts += 1
	check(full_arts == 20, "ultras use the full-art layout")


func test_pack_structure() -> void:
	var gen := PackGenerator.new(1234)
	var s: SetInfo = CardDB.get_set("pocket_base")
	for i in 200:
		var r := gen.generate(s, {}, 0)
		check(r.cards.size() == 10, "pack has 10 cards")
		var commons := 0
		var uncommons := 0
		var seen := {}
		for j in 9:
			var p: PulledCard = r.cards[j]
			if p.reverse_holo:
				continue
			if p.card.rarity == CardData.Rarity.COMMON:
				commons += 1
			elif p.card.rarity == CardData.Rarity.UNCOMMON:
				uncommons += 1
			check(not seen.has(p.card.id), "no duplicate commons/uncommons in one pack")
			seen[p.card.id] = true
		check(uncommons == 2 or r.god_pack, "two uncommons")
		check(commons >= 6 or r.god_pack, "six or seven commons")
		check(r.rare_slot().card.is_rare_slot(), "last card is from the rare slot")


func test_rare_slot_odds() -> void:
	var gen := PackGenerator.new(99)
	var s: SetInfo = CardDB.get_set("arcana_dawn")
	var n := 20000
	var tally := {}
	var rh := 0
	for i in n:
		var r := gen.generate(s, {}, 0)
		var t: int = r.rare_slot().card.rarity
		tally[t] = tally.get(t, 0) + 1
		for p in r.cards:
			if p.reverse_holo and not r.god_pack:
				rh += 1
				break
	var pct := func(r: int) -> float: return 100.0 * tally.get(r, 0) / n
	check(absf(pct.call(CardData.Rarity.RARE) - 70.0) < 2.0, "rare ~70%% (got %.1f)" % pct.call(CardData.Rarity.RARE))
	check(absf(pct.call(CardData.Rarity.HOLO) - 22.0) < 2.0, "holo ~22%% (got %.1f)" % pct.call(CardData.Rarity.HOLO))
	check(absf(pct.call(CardData.Rarity.ULTRA) - 6.5) < 1.0, "ultra ~6.5%% (got %.1f)" % pct.call(CardData.Rarity.ULTRA))
	check(absf(pct.call(CardData.Rarity.SECRET) - 1.5) < 0.5, "secret ~1.5%% (got %.1f)" % pct.call(CardData.Rarity.SECRET))
	check(absf(100.0 * rh / n - 25.0) < 2.0, "reverse holo in ~1 of 4 packs (got %.1f%%)" % (100.0 * rh / n))


func test_pity() -> void:
	var s: SetInfo = CardDB.get_set("nogi_blue")
	var owned := {}
	var missing: CardData = s.pool(CardData.Rarity.RARE)[5]
	for t in [CardData.Rarity.RARE, CardData.Rarity.HOLO, CardData.Rarity.ULTRA, CardData.Rarity.SECRET]:
		for c: CardData in s.pool(t):
			if c != missing:
				owned[c.key()] = 1
	var gen := PackGenerator.new(7)
	for i in 50:
		var r := gen.generate(s, owned, PackGenerator.PITY_THRESHOLD)
		check(r.rare_slot().card == missing, "full pity meter gives the one missing rare-slot card")
		check(r.rare_slot().is_new, "pity card is marked NEW")
	var r2 := gen.generate(s, owned, 0)
	check(not r2.pity_triggered, "no pity below the threshold")


func test_market() -> void:
	var s: SetInfo = CardDB.get_set("onepeace_calm")
	for c in s.cards:
		var base := Market.base_value(c)
		for day in [1, 5, 30, 200]:
			var p := Market.price(c, false, day)
			check(p >= base * 0.69 - 0.01 and p <= base * 1.31 + 0.01, "price of %s stays within +/-30%%" % c.id)


func test_save_round_trip() -> void:
	var old_slot := GameState.slot
	GameState.new_game(TEST_SLOT)
	var before := GameState.pack_count("fleshbud_thorns")
	var r := GameState.open_pack("fleshbud_thorns", PackGenerator.new(5))
	check(r != null, "open_pack returns a result")
	check(GameState.pack_count("fleshbud_thorns") == before - 1, "opening a pack uses one from stock")
	var total := 0
	for k in GameState.collection:
		total += GameState.collection[k]
	check(total == 10, "ten cards added to the collection")
	var snapshot := GameState.collection.duplicate()
	var money := GameState.money
	check(GameState.load_slot(TEST_SLOT), "slot reloads")
	check(GameState.collection == snapshot, "collection survives a save/load")
	check(is_equal_approx(GameState.money, money), "money survives a save/load")
	# Bulk selling keeps one of each card.
	GameState.collection[r.cards[0].key()] = 4
	var sold := GameState.sell_duplicates()
	check(sold.sold >= 3, "bulk buyer takes spares")
	check(GameState.owned(r.cards[0].key()) == 1, "one copy kept after bulk sale")
	# Rent day never fails the game.
	GameState.money = 0.0
	for i in GameState.RENT_EVERY_DAYS:
		GameState.end_day()
	check(GameState.rent_owed > 0.0, "unpaid rent carries over instead of a game over")
	GameState.delete_slot(TEST_SLOT)
	check(not GameState.has_save(TEST_SLOT), "slot deletes")
	GameState.slot = old_slot


func test_scenes() -> void:
	for path in SCENES:
		var packed: PackedScene = load(path)
		check(packed != null, "scene loads: " + path)
		if packed == null:
			continue
		var inst := packed.instantiate()
		add_child(inst)
		for i in 20:
			await get_tree().process_frame
		check(is_instance_valid(inst), "scene runs: " + path)
		check(inst.get_script() != null and inst.get_script().can_instantiate(), "scene script compiles: " + path)
		inst.queue_free()
		await get_tree().process_frame


func test_customers() -> void:
	GameState.new_game(TEST_SLOT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for i in 300:
		var c := Customer.generate(rng)
		seen[c.type] = true
		check(c.line != "", "customer has a line")
		if c.request == Customer.Request.BUY_PACKS:
			check(c.count > 0 and c.count <= GameState.pack_count(c.set_id), "pack request fits the stock")
		if c.request == Customer.Request.SELL_BULK:
			check(c.bulk_keys.size() >= 40 and c.price > 0.0, "bulk box has cards and a price")
	check(seen.size() == Customer.Type.size(), "every customer type turns up")
	# Selling packs.
	var c := Customer.new()
	c.request = Customer.Request.BUY_PACKS
	c.set_id = "pocket_base"
	c.count = 2
	c.price = 10.0
	var money := GameState.money
	GameState.settle_customer(c, true)
	check(GameState.pack_count("pocket_base") == GameState.START_PACKS_PER_SET - 2, "sold packs leave the stock")
	check(is_equal_approx(GameState.money, money + 10.0), "sold packs pay")
	check(GameState.visits_today == 1, "a visit is counted")
	# Selling the only copy of a slotted card takes it out of the binder.
	GameState.collection["BMN-001"] = 1
	GameState.slot_card("BMN-001")
	var b := Customer.new()
	b.request = Customer.Request.BUY_CARD
	b.card_key = "BMN-001"
	b.price = 1.0
	GameState.settle_customer(b, true)
	check(GameState.owned("BMN-001") == 0 and not GameState.is_slotted("BMN-001"), "sold card leaves the binder")
	# A bulk box can't be bought without the money.
	var d := Customer.new()
	d.request = Customer.Request.SELL_BULK
	d.bulk_keys = ["BMN-002"]
	d.price = 9999.0
	GameState.settle_customer(d, true)
	check(GameState.owned("BMN-002") == 0, "can't buy a bulk box you can't afford")
	GameState.end_day()
	check(GameState.visits_today == 0, "visits reset at day end")
	GameState.delete_slot(TEST_SLOT)
