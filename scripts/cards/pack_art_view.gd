class_name PackArtView
extends Control
## Booster wrapper artwork for one set, drawn once into a texture.
## God packs get a black-and-gold wrapper so a lucky player notices them.

const SIZE := Vector2i(512, 840)

var set_info: SetInfo
var game: GameInfo
var god := false


func setup(p_set: SetInfo, p_god: bool) -> void:
	set_info = p_set
	game = CardDB.game(p_set.game_id)
	god = p_god
	size = Vector2(SIZE)
	var mascot := PlaceholderArt.new()
	mascot.show_label = false
	mascot.setup(set_info.code.to_lower() + "_mascot", game.id)
	mascot.position = Vector2(56, 250)
	mascot.size = Vector2(400, 340)
	mascot.clip_contents = true
	add_child(mascot)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var a := Color(0.06, 0.05, 0.04) if god else game.color("pack_a")
	var b := Color(1.0, 0.8, 0.3) if god else game.color("pack_b")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([a, a.lerp(b, 0.3), a.lerp(b, 0.6), a]))
	for i in 12:
		var x := -200.0 + i * 70.0
		draw_line(Vector2(x, h), Vector2(x + 400, 0), Color(b, 0.12), 22.0)
	# Logo banner.
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2(24, 96), Vector2(w - 48, 120)), Color(a.darkened(0.4), 0.9))
	draw_rect(Rect2(Vector2(24, 96), Vector2(w - 48, 120)), b, false, 5.0)
	_centered(font, game.short_name, 120.0 + 46.0, 56, b.lightened(0.4), w)
	_centered(font, set_info.name.to_upper(), 120.0 + 82.0, 26, Color.WHITE, w)
	# Mascot frame.
	draw_rect(Rect2(Vector2(50, 244), Vector2(412, 352)), b, false, 6.0)
	# Bottom text.
	_centered(font, "GOD PACK" if god else "BOOSTER PACK", 660.0, 40, b.lightened(0.3), w)
	_centered(font, "10 CARDS · 1 RARE OR BETTER", 700.0, 22, Color(1, 1, 1, 0.85), w)
	_centered(font, "A parody pack. Not a real TCG.", 760.0, 16, Color(1, 1, 1, 0.5), w)


func _centered(font: Font, text: String, y: float, fs: int, color: Color, w: float) -> void:
	var s := fs
	while s > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > w - 70:
		s -= 2
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string_outline(font, Vector2((w - tw) / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 5, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2((w - tw) / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, color)
