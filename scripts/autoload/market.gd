extends Node
## Pseudo-live card prices. Prices change once per in-game day, never in real
## time, and every swing is capped so the market stays cosy, not crunchy.
## Autoloaded as `Market`.

## Base value of a card by rarity, before desirability and drift (in pounds).
const BASE_VALUE := {
	CardData.Rarity.COMMON: 0.10,
	CardData.Rarity.UNCOMMON: 0.30,
	CardData.Rarity.RARE: 1.50,
	CardData.Rarity.HOLO: 6.00,
	CardData.Rarity.ULTRA: 20.0,
	CardData.Rarity.SECRET: 60.0,
	CardData.Rarity.PROMO: 10.0,
}
const REVERSE_HOLO_MULTIPLIER := 3.0
## Prices never move more than this far from base.
const MAX_SWING := 0.30
## The bulk buyer pays this share of market value for commons and uncommons.
const BULK_RATE := 0.5

## Headline events for the morning news board (filled in Milestone 6).
var headlines: Array[Dictionary] = []


func base_value(card: CardData, reverse_holo: bool = false) -> float:
	var v: float = BASE_VALUE.get(card.rarity, 0.1) * card.desirability
	if reverse_holo:
		v *= REVERSE_HOLO_MULTIPLIER
	return v


## Today's price for a card.
func price(card: CardData, reverse_holo: bool = false, day: int = -1) -> float:
	if day < 0:
		day = GameState.day if GameState else 1
	return snappedf(base_value(card, reverse_holo) * drift(card.id, day), 0.01)


## Smoothed daily drift: a few percent a day, capped at +/- MAX_SWING.
func drift(card_id: String, day: int) -> float:
	var h := float(absi(hash(card_id)) % 10000) / 10000.0
	var slow := sin(day * 0.45 + h * TAU) * 0.08
	var fast := sin(day * 1.3 + h * 17.0) * 0.03
	return 1.0 + clampf(slow + fast, -MAX_SWING, MAX_SWING)


## -1, 0 or 1: the arrow the price guide shows.
func trend(card_id: String, day: int = -1) -> int:
	if day < 0:
		day = GameState.day if GameState else 1
	var d := drift(card_id, day) - drift(card_id, day - 1)
	if absf(d) < 0.01:
		return 0
	return 1 if d > 0.0 else -1


func bulk_price(card: CardData, reverse_holo: bool = false) -> float:
	return maxf(0.02, price(card, reverse_holo) * BULK_RATE)


func pack_price(set_id: String) -> float:
	var s: SetInfo = CardDB.get_set(set_id)
	if s == null:
		return 4.0
	return CardDB.game(s.game_id).pack_price


static func money(v: float) -> String:
	return "£%.2f" % v
