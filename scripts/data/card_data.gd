class_name CardData
extends Resource
## One collectible card, loaded from a set CSV. Card faces are assembled at
## runtime from layers (art, frame, text, foil), so this holds data only.

enum Rarity { COMMON, UNCOMMON, RARE, HOLO, ULTRA, SECRET, PROMO }
enum Variant { NORMAL, FULL_ART, ALT_ART, PROMO }

const RARITY_KEYS := ["common", "uncommon", "rare", "holo", "ultra", "secret", "promo"]
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Holo Rare", "Ultra Rare", "Secret Rare", "Promo"]
const RARITY_SYMBOLS := ["●", "◆", "★", "★H", "★★", "★★★", "P"]
const VARIANT_KEYS := ["normal", "full_art", "alt_art", "promo"]

@export var id: String = ""
@export var number: String = ""
@export var name: String = ""
@export var game_id: String = ""
@export var set_id: String = ""
@export var rarity: Rarity = Rarity.COMMON
@export var variant: Variant = Variant.NORMAL
@export var art_id: String = ""
@export var card_type: String = ""
@export var cost: int = 0
@export var power: int = 0
@export var toughness: int = 0
@export var keywords: PackedStringArray = PackedStringArray()
@export var stat: String = ""
@export_multiline var rules: String = ""
@export_multiline var flavour: String = ""
@export var desirability: float = 1.0
@export var tags: PackedStringArray = PackedStringArray()


static func rarity_from_key(key: String) -> Rarity:
	var i := RARITY_KEYS.find(key.strip_edges().to_lower())
	return (i if i >= 0 else Rarity.COMMON) as Rarity


static func variant_from_key(key: String) -> Variant:
	var i := VARIANT_KEYS.find(key.strip_edges().to_lower())
	return (i if i >= 0 else Variant.NORMAL) as Variant


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func rarity_symbol() -> String:
	return RARITY_SYMBOLS[rarity]


## True for anything that can come out of the pack's rare slot.
func is_rare_slot() -> bool:
	return rarity in [Rarity.RARE, Rarity.HOLO, Rarity.ULTRA, Rarity.SECRET]


## Full-art and alt-art cards use the art-fills-the-card frame layout.
func is_full_art() -> bool:
	return variant == Variant.FULL_ART or variant == Variant.ALT_ART


## Collection key for this card, optionally the reverse-holo variant.
func key(reverse_holo: bool = false) -> String:
	return id + ("#RH" if reverse_holo else "")


func display_number(set_size: int) -> String:
	if variant == Variant.PROMO:
		return number
	return "%s/%d" % [number.pad_zeros(3), set_size]
