class_name CardBackView
extends Control
## The card back for one parody TCG, drawn once into a texture.

var game: GameInfo


func setup(p_game: GameInfo) -> void:
	game = p_game
	size = Vector2(CardLayout.FACE_SIZE)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var a := game.color("back_a")
	var b := game.color("back_b")
	draw_rect(Rect2(Vector2.ZERO, size), a.darkened(0.3))
	draw_rect(Rect2(Vector2(18, 18), size - Vector2(36, 36)), a)
	# Concentric rings and rays, different per game via its colours.
	var c := Vector2(w / 2, h / 2)
	for i in 24:
		var ang := TAU * i / 24.0
		draw_line(c, c + Vector2(cos(ang), sin(ang)) * h, Color(b, 0.18), 10.0)
	for i in range(9, 0, -1):
		draw_circle(c, 26.0 * i, b.lerp(a, float(i % 2)).darkened(0.05 * i))
	draw_arc(c, 230, 0, TAU, 64, b, 6.0)
	draw_rect(Rect2(Vector2(30, 30), size - Vector2(60, 60)), b, false, 5.0)
	var font := ThemeDB.fallback_font
	var title := game.short_name
	var fs := 48
	while fs > 20 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 90:
		fs -= 2
	var ts := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_rect(Rect2(Vector2(36, c.y - ts.y * 0.8), Vector2(w - 72, ts.y * 1.4)), Color(a.darkened(0.5), 0.85))
	draw_string_outline(font, Vector2((w - ts.x) / 2, c.y + ts.y * 0.3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color.BLACK)
	draw_string(font, Vector2((w - ts.x) / 2, c.y + ts.y * 0.3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, b.lightened(0.5))
