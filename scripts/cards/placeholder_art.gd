class_name PlaceholderArt
extends Control
## Procedural stand-in for card art until the ComfyUI pipeline delivers real
## images. Seeded by art id, so a card always gets the same picture. In mask
## mode it draws the subject in white on black: the subject mask the foil
## shaders use for full-art pop-out (real art gets this from segmentation).

var art_id := ""
var game_id := ""
var mask_mode := false
var show_label := true


func setup(p_art_id: String, p_game_id: String, p_mask_mode := false) -> void:
	art_id = p_art_id
	game_id = p_game_id
	mask_mode = p_mask_mode
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(art_id)
	var w := size.x
	var h := size.y
	var hue := rng.randf()
	if mask_mode:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	else:
		var top := Color.from_hsv(hue, 0.35, 0.95)
		var bottom := Color.from_hsv(fmod(hue + 0.12, 1.0), 0.6, 0.5)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
				PackedColorArray([top, top, bottom, bottom]))
		_draw_motif(rng, hue, w, h)
	_draw_subject(rng, hue, w, h)
	if show_label and not mask_mode:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(8, h - 10), "placeholder · " + art_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.55))


func _c(color: Color) -> Color:
	return Color.WHITE if mask_mode else color


func _ellipse(center: Vector2, radii: Vector2, color: Color, rot := 0.0) -> void:
	draw_set_transform(center, rot, Vector2(1.0, radii.y / maxf(radii.x, 0.001)))
	draw_circle(Vector2.ZERO, radii.x, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_motif(rng: RandomNumberGenerator, hue: float, w: float, h: float) -> void:
	match game_id:
		"arcana":
			# Mountains and a dawn sun.
			draw_circle(Vector2(w * rng.randf_range(0.2, 0.8), h * 0.35), h * 0.16, Color(1, 0.85, 0.55, 0.8))
			for i in 4:
				var x := rng.randf_range(-0.1, 1.0) * w
				var pk := Vector2(x + w * 0.2, h * rng.randf_range(0.3, 0.55))
				draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.15, h), pk, Vector2(x + w * 0.55, h)]),
						Color.from_hsv(fmod(hue + 0.6, 1.0), 0.3, 0.35 + i * 0.08))
		"nogi":
			# Dojo mat squares and a rising-sun stripe.
			for i in 7:
				var x := i * w / 6.0
				draw_line(Vector2(x, h * 0.7), Vector2(x - w * 0.2, h), Color(0, 0, 0, 0.25), 3.0)
			draw_rect(Rect2(0, h * 0.7, w, h * 0.3), Color(0.15, 0.25, 0.55, 0.5))
			for i in 9:
				var a := TAU * i / 9.0
				draw_line(Vector2(w * 0.5, h * 0.4), Vector2(w * 0.5, h * 0.4) + Vector2(cos(a), sin(a)) * w, Color(1, 1, 1, 0.08), 18.0)
		"pocket":
			# Rolling hills and puffy clouds.
			for i in 3:
				draw_circle(Vector2(rng.randf() * w, h * 1.1), w * rng.randf_range(0.35, 0.6), Color.from_hsv(0.3, 0.45, 0.55 + i * 0.1))
			for i in 3:
				var c := Vector2(rng.randf() * w, rng.randf_range(0.1, 0.3) * h)
				for j in 3:
					draw_circle(c + Vector2(j * 18 - 18, sin(j) * 6), 20, Color(1, 1, 1, 0.75))
		"onepeace":
			# A calm sea, a sun and a distant sail.
			draw_circle(Vector2(w * 0.78, h * 0.22), h * 0.1, Color(1, 0.95, 0.7, 0.9))
			for i in 5:
				var y := h * (0.62 + i * 0.08)
				var pts := PackedVector2Array()
				for x in range(0, int(w) + 20, 20):
					pts.append(Vector2(x, y + sin(x * 0.05 + i) * 5))
				pts.append(Vector2(w, h))
				pts.append(Vector2(0, h))
				draw_colored_polygon(pts, Color(0.1, 0.35 + i * 0.08, 0.6 + i * 0.05, 0.6))
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.15, h * 0.6), Vector2(w * 0.15, h * 0.42), Vector2(w * 0.25, h * 0.6)]), Color(1, 1, 1, 0.8))
		"fleshbud":
			# A moonlit allotment: raised beds and thorny vines.
			draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0, 0, 0, 0.45))
			draw_circle(Vector2(w * 0.2, h * 0.2), h * 0.09, Color(0.95, 0.95, 0.85, 0.85))
			for i in 3:
				draw_rect(Rect2(w * (0.05 + i * 0.32), h * 0.78, w * 0.27, h * 0.1), Color(0.3, 0.18, 0.1, 0.9))
			for i in 6:
				var p := Vector2(rng.randf() * w, h)
				for j in 6:
					var q := p + Vector2(rng.randf_range(-30, 30), -rng.randf_range(20, 50))
					draw_line(p, q, Color(0.25, 0.4, 0.15, 0.8), 3.0)
					p = q
		_:
			pass


func _draw_subject(rng: RandomNumberGenerator, hue: float, w: float, h: float) -> void:
	var r := minf(w, h) * rng.randf_range(0.22, 0.3)
	var center := Vector2(w * (0.5 + rng.randf_range(-0.1, 0.1)), h * (0.4 if h > w * 1.2 else 0.6))
	var body := Color.from_hsv(fmod(hue + 0.5, 1.0), rng.randf_range(0.4, 0.7), 0.9)
	var dark := body.darkened(0.45)
	var squash := rng.randf_range(0.8, 1.15)

	# Ears, horns or spikes.
	var ear_kind := rng.randi() % 3
	for side in [-1.0, 1.0]:
		var base := center + Vector2(side * r * 0.5, -r * squash * 0.75)
		if ear_kind == 0:
			draw_colored_polygon(PackedVector2Array([base + Vector2(-r * 0.2, 0), base + Vector2(side * r * 0.25, -r * 0.6), base + Vector2(r * 0.2, 0)]), _c(dark))
		elif ear_kind == 1:
			_ellipse(base + Vector2(0, -r * 0.2), Vector2(r * 0.18, r * 0.35), _c(body.darkened(0.15)))
		else:
			draw_line(base, base + Vector2(side * r * 0.4, -r * 0.5), _c(Color(0.95, 0.9, 0.8)), r * 0.12)

	# Tail.
	if rng.randf() < 0.6:
		var t0 := center + Vector2(r * 0.8, r * 0.2)
		draw_line(t0, t0 + Vector2(r * 0.6, -r * 0.5), _c(dark), r * 0.16)

	# Body and belly.
	_ellipse(center, Vector2(r, r * squash), _c(body))
	_ellipse(center + Vector2(0, r * 0.35), Vector2(r * 0.6, r * 0.45 * squash), _c(body.lightened(0.35)))

	# Feet.
	for side in [-1.0, 1.0]:
		_ellipse(center + Vector2(side * r * 0.5, r * squash * 0.95), Vector2(r * 0.28, r * 0.15), _c(dark))

	# Face: everyone is mildly grumpy.
	var eye_y := center.y - r * 0.25
	var eye_dx := r * rng.randf_range(0.28, 0.4)
	for side in [-1.0, 1.0]:
		var e := Vector2(center.x + side * eye_dx, eye_y)
		draw_circle(e, r * 0.16, _c(Color.WHITE))
		if not mask_mode:
			draw_circle(e + Vector2(0, r * 0.04), r * 0.08, Color(0.08, 0.05, 0.05))
			draw_line(e + Vector2(-side * r * 0.2, -r * 0.28), e + Vector2(side * r * 0.15, -r * 0.18), Color(0.1, 0.05, 0.05), r * 0.06)
	if not mask_mode:
		var m := Vector2(center.x, center.y + r * 0.05)
		draw_arc(m + Vector2(0, r * 0.2), r * 0.2, PI * 1.15, PI * 1.85, 12, Color(0.15, 0.05, 0.05), r * 0.05)

	# Game-specific accessory.
	match game_id:
		"arcana":
			var top := center + Vector2(0, -r * squash - r * 0.9)
			draw_colored_polygon(PackedVector2Array([center + Vector2(-r * 0.55, -r * squash * 0.8), top, center + Vector2(r * 0.55, -r * squash * 0.8)]), _c(Color(0.3, 0.2, 0.6)))
			if not mask_mode:
				draw_circle(top + Vector2(0, r * 0.45), r * 0.07, Color(1, 0.85, 0.3))
		"nogi":
			draw_rect(Rect2(center + Vector2(-r * 0.95, r * 0.25), Vector2(r * 1.9, r * 0.16)), _c(Color(0.15, 0.3, 0.8)))
			draw_rect(Rect2(center + Vector2(r * 0.35, r * 0.25), Vector2(r * 0.25, r * 0.16)), _c(Color(0.05, 0.05, 0.05)))
		"onepeace":
			var cup := center + Vector2(r * 1.05, r * 0.2)
			draw_rect(Rect2(cup + Vector2(-r * 0.22, -r * 0.2), Vector2(r * 0.44, r * 0.34)), _c(Color(0.95, 0.95, 0.98)))
			draw_arc(cup + Vector2(r * 0.25, -r * 0.03), r * 0.1, -PI / 2, PI / 2, 8, _c(Color(0.95, 0.95, 0.98)), r * 0.05)
			if not mask_mode:
				for i in 3:
					draw_line(cup + Vector2(-r * 0.1 + i * r * 0.1, -r * 0.3), cup + Vector2(-r * 0.05 + i * r * 0.1, -r * 0.55), Color(1, 1, 1, 0.5), 3.0)
		"fleshbud":
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				var p := center + Vector2(cos(a), sin(a) * squash) * r * 0.95
				draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.08, 0), p + Vector2(cos(a), sin(a)) * r * 0.35, p + Vector2(r * 0.08, 0)]), _c(Color(0.3, 0.5, 0.2)))
			draw_line(center + Vector2(-r * 1.1, r * 0.6), center + Vector2(-r * 0.9, -r * 0.4), _c(Color(0.6, 0.6, 0.65)), r * 0.1)
		"pocket":
			if not mask_mode:
				for side in [-1.0, 1.0]:
					draw_circle(center + Vector2(side * r * 0.55, r * 0.05), r * 0.1, Color(1, 0.4, 0.4, 0.6))
