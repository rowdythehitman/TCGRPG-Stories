extends Node
## The player's save: money, day, stock, collection and settings.
## Autoloaded as `GameState`.
##
## Saving rules (from the design brief):
## - auto-save when the shop is locked up at the end of each day;
## - pack results are written the instant a pack is opened, so a crash never
##   costs a big pull and closing the app can't re-roll one;
## - three manual save slots, chosen from the main menu.

signal money_changed(value: float)
signal inventory_changed
signal collection_changed
signal day_changed(day: int)

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const START_MONEY := 60.0
const START_PACKS_PER_SET := 3
const RENT := 120.0
const RENT_EVERY_DAYS := 7
## Customers per day before the shop goes quiet; reputation brings more.
const BASE_VISITS := 6

## 0 is a scratch slot, used when a scene is run on its own from the editor.
var slot := 0
var day := 1
var money := START_MONEY
var reputation := 0
var rent_owed := 0.0
## Customers already served today.
var visits_today := 0
var shop_name := "Ron's Cards"
## set id -> sealed packs in the back room
var packs: Dictionary = {}
## collection key -> copies owned
var collection: Dictionary = {}
## collection key -> true once placed in its binder pocket
var slotted: Dictionary = {}
## set id -> packs in a row without a new rare-slot card (the hidden pity meter)
var pity: Dictionary = {}
var settings: Dictionary = {"haptics": true, "rip_speed": false, "music": true}
var stats: Dictionary = {"packs_opened": 0, "god_packs": 0, "best_pull": "", "best_pull_value": 0.0}

## The pack being opened right now (not saved; its cards already are).
var last_result: PackGenerator.PackResult
## Which set the binder should open on next (not saved).
var focus_set_id := ""
var loaded := false


func _ready() -> void:
	# Lets scenes be run on their own from the editor (F6) with sensible data.
	if not loaded:
		_reset()


# --------------------------------------------------------------------------
# Slots
# --------------------------------------------------------------------------

func slot_path(s: int) -> String:
	return "user://save_slot_%d.json" % s


func has_save(s: int) -> bool:
	return FileAccess.file_exists(slot_path(s))


## A short summary for the main menu, or {} if the slot is empty.
func slot_summary(s: int) -> Dictionary:
	if not has_save(s):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(s)))
	if typeof(data) != TYPE_DICTIONARY:
		return {"corrupt": true}
	var owned := 0
	for k in data.get("collection", {}):
		if not CardDB.key_is_reverse(k):
			owned += 1
	return {"day": int(data.get("day", 1)), "money": float(data.get("money", 0.0)), "unique": owned}


func new_game(s: int) -> void:
	slot = s
	_reset()
	loaded = true
	save()


func load_slot(s: int) -> bool:
	if not has_save(s):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(s)))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("GameState: save slot %d is unreadable" % s)
		return false
	slot = s
	_reset()
	_apply(_migrate(data))
	loaded = true
	_emit_all()
	return true


func delete_slot(s: int) -> void:
	if has_save(s):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(s)))


func save() -> void:
	var data := {
		"version": SAVE_VERSION,
		"day": day,
		"money": money,
		"reputation": reputation,
		"rent_owed": rent_owed,
		"visits_today": visits_today,
		"shop_name": shop_name,
		"packs": packs,
		"collection": collection,
		"slotted": slotted,
		"pity": pity,
		"settings": settings,
		"stats": stats,
		"saved_at": Time.get_datetime_string_from_system(),
	}
	# Write to a temp file, then swap it in, so a crash mid-write can't corrupt the slot.
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("GameState: cannot write %s" % tmp)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	dir.rename(tmp.get_file(), path.get_file())


func _reset() -> void:
	day = 1
	money = START_MONEY
	reputation = 0
	rent_owed = 0.0
	visits_today = 0
	shop_name = "Ron's Cards"
	packs = {}
	collection = {}
	slotted = {}
	pity = {}
	settings = {"haptics": true, "rip_speed": false, "music": true}
	stats = {"packs_opened": 0, "god_packs": 0, "best_pull": "", "best_pull_value": 0.0}
	# Uncle Ron left a few sealed packs of everything on the back shelf.
	for s in CardDB.available_sets():
		packs[s.id] = START_PACKS_PER_SET
	_apply_settings()


func _migrate(data: Dictionary) -> Dictionary:
	# Future save versions convert old data here, one version at a time.
	return data


func _apply(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	money = float(data.get("money", START_MONEY))
	reputation = int(data.get("reputation", 0))
	rent_owed = float(data.get("rent_owed", 0.0))
	visits_today = int(data.get("visits_today", 0))
	shop_name = str(data.get("shop_name", shop_name))
	packs = _int_dict(data.get("packs", {}))
	collection = _int_dict(data.get("collection", {}))
	slotted = data.get("slotted", {})
	pity = _int_dict(data.get("pity", {}))
	settings.merge(data.get("settings", {}), true)
	stats.merge(data.get("stats", {}), true)
	_apply_settings()


func _int_dict(d: Dictionary) -> Dictionary:
	# JSON numbers come back as floats.
	var out := {}
	for k in d:
		out[k] = int(d[k])
	return out


func _apply_settings() -> void:
	Haptics.enabled = settings.get("haptics", true)
	Sfx.set_music_enabled(settings.get("music", true))


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_apply_settings()
	save()


func _emit_all() -> void:
	money_changed.emit(money)
	inventory_changed.emit()
	collection_changed.emit()
	day_changed.emit(day)


# --------------------------------------------------------------------------
# Packs
# --------------------------------------------------------------------------

func pack_count(set_id: String) -> int:
	return packs.get(set_id, 0)


func total_packs() -> int:
	var n := 0
	for k in packs:
		n += packs[k]
	return n


## Sets with at least one sealed pack in the back room.
func sets_with_packs() -> Array[SetInfo]:
	var out: Array[SetInfo] = []
	for s in CardDB.available_sets():
		if pack_count(s.id) > 0:
			out.append(s)
	return out


func buy_packs(set_id: String, count: int) -> bool:
	var cost := Market.pack_price(set_id) * count
	if cost > money + 0.001:
		return false
	money -= cost
	packs[set_id] = pack_count(set_id) + count
	money_changed.emit(money)
	inventory_changed.emit()
	return true


## Rolls a pack and commits it to the save straight away.
func open_pack(set_id: String, generator: PackGenerator = null) -> PackGenerator.PackResult:
	var set_info: SetInfo = CardDB.get_set(set_id)
	if set_info == null or pack_count(set_id) <= 0:
		return null
	if generator == null:
		generator = PackGenerator.new()
	var result := generator.generate(set_info, collection, pity.get(set_id, 0))
	packs[set_id] = pack_count(set_id) - 1
	var got_new_rare := false
	for p in result.cards:
		p.value = Market.price(p.card, p.reverse_holo, day)
		collection[p.key()] = collection.get(p.key(), 0) + 1
		if p.card.is_rare_slot() and p.is_new:
			got_new_rare = true
		if p.value > float(stats.get("best_pull_value", 0.0)):
			stats["best_pull_value"] = p.value
			stats["best_pull"] = p.key()
	pity[set_id] = 0 if got_new_rare else int(pity.get(set_id, 0)) + 1
	stats["packs_opened"] = int(stats.get("packs_opened", 0)) + 1
	if result.god_pack:
		stats["god_packs"] = int(stats.get("god_packs", 0)) + 1
	last_result = result
	save()
	inventory_changed.emit()
	collection_changed.emit()
	return result


# --------------------------------------------------------------------------
# Collection and binders
# --------------------------------------------------------------------------

func owned(key: String) -> int:
	return collection.get(key, 0)


func is_slotted(key: String) -> bool:
	return slotted.get(key, false)


## Owned cards waiting to go into a binder pocket, optionally for one set.
func unslotted_keys(set_id: String = "") -> Array[String]:
	var out: Array[String] = []
	for k: String in collection:
		if collection[k] <= 0 or is_slotted(k):
			continue
		var c := CardDB.card_from_key(k)
		if c and (set_id == "" or c.set_id == set_id):
			out.append(k)
	out.sort_custom(func(a: String, b: String) -> bool: return _sort_key(a) < _sort_key(b))
	return out


func _sort_key(k: String) -> String:
	var c := CardDB.card_from_key(k)
	return "%s|%d|%s" % [c.set_id, 1 if CardDB.key_is_reverse(k) else 0, c.id]


func slot_card(key: String) -> void:
	if owned(key) > 0:
		slotted[key] = true
		collection_changed.emit()


## (unique cards owned, cards in set), counting base cards only.
func set_completion(set_id: String) -> Vector2i:
	var s: SetInfo = CardDB.get_set(set_id)
	if s == null:
		return Vector2i.ZERO
	var have := 0
	for c in s.cards:
		if owned(c.key()) > 0:
			have += 1
	return Vector2i(have, s.cards.size())


## Sells every spare common and uncommon (keeps one of each) to the bulk buyer.
func sell_duplicates() -> Dictionary:
	var sold := 0
	var earned := 0.0
	for k: String in collection.keys():
		var c := CardDB.card_from_key(k)
		if c == null or not c.rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON]:
			continue
		var spare: int = collection[k] - 1
		if spare <= 0:
			continue
		collection[k] = 1
		sold += spare
		earned += Market.bulk_price(c, CardDB.key_is_reverse(k)) * spare
	earned = snappedf(earned, 0.01)
	money += earned
	if sold > 0:
		money_changed.emit(money)
		collection_changed.emit()
		save()
	return {"sold": sold, "earned": earned}


func duplicate_count() -> int:
	var n := 0
	for k: String in collection:
		var c := CardDB.card_from_key(k)
		if c and c.rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON]:
			n += maxi(0, collection[k] - 1)
	return n


# --------------------------------------------------------------------------
# Days
# --------------------------------------------------------------------------

func days_until_rent() -> int:
	return RENT_EVERY_DAYS - ((day - 1) % RENT_EVERY_DAYS)


## Lock up: advance the day, take rent on rent day, save. Never a fail state:
## if the till can't cover rent, the landlord grumbles and it carries over.
func end_day() -> Dictionary:
	var report := {"rent_due": false, "rent_paid": 0.0, "rent_owed": 0.0}
	day += 1
	visits_today = 0
	if (day - 1) % RENT_EVERY_DAYS == 0:
		report["rent_due"] = true
		var due := RENT + rent_owed
		var paid := minf(due, maxf(0.0, money))
		money -= paid
		rent_owed = snappedf(due - paid, 0.01)
		report["rent_paid"] = paid
		report["rent_owed"] = rent_owed
	save()
	money_changed.emit(money)
	day_changed.emit(day)
	return report


# --------------------------------------------------------------------------
# Customers
# --------------------------------------------------------------------------

func visits_per_day() -> int:
	return BASE_VISITS + mini(int(reputation / 10.0), 4)


func visits_left() -> int:
	return maxi(0, visits_per_day() - visits_today)


## Settles a customer's request. Returns a short result line for a toast.
func settle_customer(c: Customer, accepted: bool) -> String:
	visits_today += 1
	var msg := ""
	if accepted and c.can_accept():
		match c.request:
			Customer.Request.BUY_PACKS:
				packs[c.set_id] = pack_count(c.set_id) - c.count
				money += c.price
				msg = "Sold %d sealed pack%s for %s." % [c.count, "" if c.count == 1 else "s", Market.money(c.price)]
			Customer.Request.BUY_CARD:
				_remove_card(c.card_key)
				money += c.price
				msg = "Sold %s for %s." % [CardDB.card_from_key(c.card_key).name, Market.money(c.price)]
			Customer.Request.SELL_BULK:
				money -= c.price
				var gems: Array[String] = []
				for k in c.bulk_keys:
					collection[k] = owned(k) + 1
					if CardDB.card_from_key(k).is_rare_slot():
						gems.append(CardDB.card_from_key(k).name)
				msg = "Bought %d cards for %s." % [c.bulk_keys.size(), Market.money(c.price)]
				if not gems.is_empty():
					msg += " There's a %s in here!" % gems[0]
		reputation += 1
	elif accepted:
		msg = c.cant_reason()
	save()
	money_changed.emit(money)
	inventory_changed.emit()
	collection_changed.emit()
	return msg


func _remove_card(key: String) -> void:
	var n := owned(key) - 1
	if n <= 0:
		collection.erase(key)
		slotted.erase(key)
	else:
		collection[key] = n
