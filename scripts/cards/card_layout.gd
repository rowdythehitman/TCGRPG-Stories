class_name CardLayout
extends RefCounted
## Card face geometry and foil choices, shared by the face renderer and shaders.

const FACE_SIZE := Vector2i(512, 716)
## Physical card size in 3D (metres, 63 x 88 mm scaled up x10).
const CARD_SIZE_3D := Vector2(0.63, 0.88)

const BORDER := 14.0
const TITLE_RECT := Rect2(30, 28, 452, 52)
const ART_RECT := Rect2(38, 86, 436, 318)
const TYPE_RECT := Rect2(30, 410, 452, 38)
const TEXT_RECT := Rect2(30, 454, 452, 196)
const FOOTER_RECT := Rect2(30, 654, 452, 36)

const FULL_ART_RECT := Rect2(BORDER, BORDER, 512 - BORDER * 2, 716 - BORDER * 2)
const FULL_TEXT_RECT := Rect2(30, 500, 452, 148)

const FOIL_TYPES := {
	"none": 0, "rainbow": 1, "cosmos": 2, "cracked_ice": 3, "etched": 4,
	"gold": 5, "prism": 6, "galaxy": 7, "sparkle": 8,
}
const AREA_ART := 0
const AREA_REVERSE := 1
const AREA_FULL := 2
const AREA_FRAME := 3
const AREA_BACKGROUND := 4


static func art_rect(card: CardData) -> Rect2:
	return FULL_ART_RECT if card.is_full_art() else ART_RECT


## The art window in UV space, for the foil shader's `art_rect` uniform.
static func art_rect_uv(card: CardData) -> Vector4:
	var r := art_rect(card)
	return Vector4(r.position.x / FACE_SIZE.x, r.position.y / FACE_SIZE.y, r.size.x / FACE_SIZE.x, r.size.y / FACE_SIZE.y)


## Foil settings for a card: {type, area, sparkle, parallax, strength}.
static func foil_for(card: CardData, reverse_holo: bool) -> Dictionary:
	var game: GameInfo = CardDB.game(card.game_id)
	var foils: Dictionary = game.foils if game else {}
	var out := {"type": 0, "area": AREA_ART, "sparkle": false, "parallax": false, "strength": 1.0}
	if reverse_holo:
		out.type = FOIL_TYPES.get(foils.get("reverse", "prism"), 6)
		out.area = AREA_REVERSE
		out.strength = 0.85
		return out
	match card.rarity:
		CardData.Rarity.HOLO, CardData.Rarity.PROMO:
			var t: String = foils.get("holo", "rainbow")
			out.type = FOIL_TYPES.get(t, 1)
			out.area = AREA_FRAME if t == "etched" else AREA_ART
		CardData.Rarity.ULTRA:
			out.type = FOIL_TYPES.get(foils.get("ultra", "rainbow"), 1)
			out.area = AREA_BACKGROUND
			out.parallax = true
		CardData.Rarity.SECRET:
			out.type = FOIL_TYPES.get(foils.get("secret", "gold"), 5)
			out.area = AREA_BACKGROUND
			out.parallax = true
			out.sparkle = true
	return out


## Applies a card's textures and foil to a ShaderMaterial using foil_common.
static func apply_to_material(mat: ShaderMaterial, card: CardData, reverse_holo: bool, textures: Dictionary) -> void:
	var f := foil_for(card, reverse_holo)
	mat.set_shader_parameter("face_tex", textures.get("face"))
	mat.set_shader_parameter("mask_tex", textures.get("mask"))
	mat.set_shader_parameter("foil_type", f.type)
	mat.set_shader_parameter("foil_area", f.area)
	mat.set_shader_parameter("sparkle_overlay", f.sparkle)
	mat.set_shader_parameter("parallax", f.parallax)
	mat.set_shader_parameter("foil_strength", f.strength)
	var r := art_rect_uv(card)
	mat.set_shader_parameter("art_rect", Vector4(r.x, r.y, r.z, r.w))


static func rarity_color(rarity: int) -> Color:
	match rarity:
		CardData.Rarity.UNCOMMON:
			return Color(0.55, 0.75, 0.85)
		CardData.Rarity.RARE:
			return Color(0.9, 0.9, 0.95)
		CardData.Rarity.HOLO:
			return Color(0.6, 0.9, 1.0)
		CardData.Rarity.ULTRA:
			return Color(1.0, 0.78, 0.25)
		CardData.Rarity.SECRET:
			return Color(1.0, 0.4, 0.9)
		CardData.Rarity.PROMO:
			return Color(0.5, 1.0, 0.6)
	return Color(0.75, 0.7, 0.65)
