class_name GameInfo
extends Resource
## One parody TCG: its colours, signature foils and sets.

@export var id: String = ""
@export var name: String = ""
@export var short_name: String = ""
@export var riff: String = ""
@export var pack_price: float = 4.0
@export var colors: Dictionary = {}
@export var foils: Dictionary = {}
@export var stat_style: String = ""
## Set ids in release order (including sets with no data yet).
@export var set_ids: PackedStringArray = PackedStringArray()


func color(key: String, fallback: Color = Color.MAGENTA) -> Color:
	return colors.get(key, fallback)
