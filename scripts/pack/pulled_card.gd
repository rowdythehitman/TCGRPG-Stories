class_name PulledCard
extends RefCounted
## One card out of a pack, with the per-pull facts the reveal needs.

enum Tier { NONE, RARE, HOLO, ULTRA, SECRET }

var card: CardData
var reverse_holo: bool = false
var is_new: bool = false
var value: float = 0.0


func _init(c: CardData = null, rh: bool = false) -> void:
	card = c
	reverse_holo = rh


func key() -> String:
	return card.key(reverse_holo)


func is_foil() -> bool:
	return reverse_holo or card.rarity in [CardData.Rarity.HOLO, CardData.Rarity.ULTRA, CardData.Rarity.SECRET, CardData.Rarity.PROMO]


## How big a moment this card's reveal should be.
func tier() -> Tier:
	match card.rarity:
		CardData.Rarity.RARE:
			return Tier.RARE
		CardData.Rarity.HOLO:
			return Tier.HOLO
		CardData.Rarity.ULTRA:
			return Tier.ULTRA
		CardData.Rarity.SECRET:
			return Tier.SECRET
		CardData.Rarity.PROMO:
			return Tier.HOLO
	return Tier.NONE
