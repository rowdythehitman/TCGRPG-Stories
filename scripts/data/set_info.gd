class_name SetInfo
extends Resource
## One expansion set: its cards grouped by rarity for pack generation.

@export var id: String = ""
@export var code: String = ""
@export var name: String = ""
@export var game_id: String = ""
@export var csv_path: String = ""
var cards: Array[CardData] = []
## Rarity (int) -> Array[CardData]
var by_rarity: Dictionary = {}


func is_available() -> bool:
	return not cards.is_empty()


## Printed set size: everything except secrets and promos.
func printed_size() -> int:
	var n := 0
	for c in cards:
		if c.rarity != CardData.Rarity.SECRET and c.rarity != CardData.Rarity.PROMO:
			n += 1
	return n


func pool(rarity: int) -> Array:
	return by_rarity.get(rarity, [])


func add_card(card: CardData) -> void:
	cards.append(card)
	if not by_rarity.has(card.rarity):
		by_rarity[card.rarity] = []
	by_rarity[card.rarity].append(card)
