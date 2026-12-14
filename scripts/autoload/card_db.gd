extends Node
## Loads every game, set and card from data/games.json and the set CSVs.
## Autoloaded as `CardDB`.

const GAMES_PATH := "res://data/games.json"

var games: Dictionary = {}   # game id -> GameInfo
var sets: Dictionary = {}    # set id -> SetInfo
var cards: Dictionary = {}   # card id -> CardData
var game_order: Array[String] = []


func _init() -> void:
	load_all()


func load_all() -> void:
	games.clear()
	sets.clear()
	cards.clear()
	game_order.clear()
	var text := FileAccess.get_file_as_string(GAMES_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("CardDB: could not parse %s" % GAMES_PATH)
		return
	for g: Dictionary in parsed.get("games", []):
		var game := GameInfo.new()
		game.id = g.get("id", "")
		game.name = g.get("name", "")
		game.short_name = g.get("short", game.name)
		game.riff = g.get("riff", "")
		game.pack_price = float(g.get("pack_price", 4.0))
		game.stat_style = g.get("stat_style", "")
		game.foils = g.get("foils", {})
		for k: String in g.get("colors", {}):
			game.colors[k] = Color.html(g["colors"][k])
		for s: Dictionary in g.get("sets", []):
			var set_info := SetInfo.new()
			set_info.id = s.get("id", "")
			set_info.code = s.get("code", "")
			set_info.name = s.get("name", "")
			set_info.game_id = game.id
			set_info.csv_path = s.get("csv", "")
			if set_info.csv_path != "":
				_load_csv(set_info)
			sets[set_info.id] = set_info
			game.set_ids.append(set_info.id)
		games[game.id] = game
		game_order.append(game.id)


func _load_csv(set_info: SetInfo) -> void:
	var f := FileAccess.open(set_info.csv_path, FileAccess.READ)
	if f == null:
		push_error("CardDB: missing set file %s" % set_info.csv_path)
		return
	var header := f.get_csv_line()
	var col := {}
	for i in header.size():
		col[header[i]] = i
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < header.size():
			continue
		var c := CardData.new()
		c.id = row[col["id"]]
		c.number = row[col["number"]]
		c.name = row[col["name"]]
		c.game_id = row[col["game"]]
		c.set_id = set_info.id
		c.rarity = CardData.rarity_from_key(row[col["rarity"]])
		c.variant = CardData.variant_from_key(row[col["variant"]])
		c.art_id = row[col["art_id"]]
		c.card_type = row[col["card_type"]]
		c.cost = int(row[col["cost"]])
		c.power = int(row[col["power"]])
		c.toughness = int(row[col["toughness"]])
		c.keywords = _split(row[col["keywords"]])
		c.stat = row[col["stat"]]
		c.rules = row[col["rules"]]
		c.flavour = row[col["flavour"]]
		c.desirability = float(row[col["desirability"]])
		c.tags = _split(row[col["tags"]])
		set_info.add_card(c)
		cards[c.id] = c


func _split(s: String) -> PackedStringArray:
	return s.split("|", false) if s != "" else PackedStringArray()


func card(id: String) -> CardData:
	return cards.get(id)


func game(id: String) -> GameInfo:
	return games.get(id)


func get_set(id: String) -> SetInfo:
	return sets.get(id)


## Sets that have card data, in game then release order.
func available_sets() -> Array[SetInfo]:
	var out: Array[SetInfo] = []
	for gid in game_order:
		for sid in games[gid].set_ids:
			var s: SetInfo = sets[sid]
			if s.is_available():
				out.append(s)
	return out


## Parse a collection key ("ABC-001" or "ABC-001#RH").
func card_from_key(k: String) -> CardData:
	return cards.get(k.trim_suffix("#RH"))


static func key_is_reverse(k: String) -> bool:
	return k.ends_with("#RH")
