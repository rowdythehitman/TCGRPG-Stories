class_name CardFaceView
extends Control
## Lays out one card face (frame, art, text) at full resolution. CardFaces
## renders it once into a texture; it is never shown live.

const ART_DIR := "res://art/%s/%s.png"


static func art_path(card: CardData) -> String:
	return ART_DIR % [card.game_id, card.art_id]


func setup(card: CardData) -> void:
	var game: GameInfo = CardDB.game(card.game_id)
	var set_info: SetInfo = CardDB.get_set(card.set_id)
	size = Vector2(CardLayout.FACE_SIZE)
	var full := card.is_full_art()

	# Outer border and frame.
	var frame := Panel.new()
	frame.size = size
	frame.add_theme_stylebox_override("panel", _box(game.color("frame"), game.color("border"), int(CardLayout.BORDER), 22))
	add_child(frame)

	# Art.
	var art_r := CardLayout.art_rect(card)
	var art := make_art(card, false)
	art.position = art_r.position
	art.size = art_r.size
	add_child(art)
	if not full:
		var art_edge := Panel.new()
		art_edge.position = art_r.position - Vector2(3, 3)
		art_edge.size = art_r.size + Vector2(6, 6)
		art_edge.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0), game.color("accent"), 3, 4))
		add_child(art_edge)

	var a := 0.72 if full else 1.0

	# Title bar: name on the left, headline stat on the right.
	var title_bg := game.color("title")
	title_bg.a = a
	var title := _panel(CardLayout.TITLE_RECT, title_bg, game.color("accent"), 2, 10)
	_label(title, card.name, Rect2(Vector2(12, 0), CardLayout.TITLE_RECT.size - Vector2(110, 0)), 28, game.color("text"), HORIZONTAL_ALIGNMENT_LEFT, true)
	var corner := _corner_stat(card, game)
	if corner != "":
		_label(title, corner, Rect2(Vector2(CardLayout.TITLE_RECT.size.x - 120, 0), Vector2(108, CardLayout.TITLE_RECT.size.y)), 24, game.color("accent").darkened(0.2), HORIZONTAL_ALIGNMENT_RIGHT)

	# Type line with rarity symbol.
	var type_rect := CardLayout.TYPE_RECT
	if full:
		type_rect.position.y = CardLayout.FULL_TEXT_RECT.position.y - 44
	var type_bg := game.color("title").darkened(0.05)
	type_bg.a = a
	var type_line := _panel(type_rect, type_bg, game.color("accent"), 2, 8)
	_label(type_line, card.card_type, Rect2(Vector2(10, 0), type_rect.size - Vector2(70, 0)), 19, game.color("text"), HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(type_line, card.rarity_symbol(), Rect2(Vector2(type_rect.size.x - 64, 0), Vector2(56, type_rect.size.y)), 20,
			CardLayout.rarity_color(card.rarity).darkened(0.35), HORIZONTAL_ALIGNMENT_RIGHT)

	# Rules and flavour text, shrunk to fit (Arcana's rules text is famously long).
	var text_rect := CardLayout.FULL_TEXT_RECT if full else CardLayout.TEXT_RECT
	var tb := game.color("text_box")
	tb.a = 0.8 if full else 1.0
	var box := _panel(text_rect, tb, game.color("accent"), 2, 8)
	var bottom_stat := _bottom_stat(card, game)
	_fit_text(box, card, text_rect.size - Vector2(24, 18 + (22 if bottom_stat != "" else 0)), game.color("text"))

	# Bottom stat bar (P/T, ATK/DEF, Power...) and footer.
	if bottom_stat != "":
		var sb := _panel(Rect2(text_rect.end.x - 150, text_rect.end.y - 22, 150, 36), game.color("title"), game.color("accent"), 2, 8)
		_label(sb, bottom_stat, Rect2(Vector2.ZERO, sb.size), 19, game.color("text"), HORIZONTAL_ALIGNMENT_CENTER, true)

	var footer_color := Color(1, 1, 1, 0.85) if game.color("border").get_luminance() < 0.5 else Color(0, 0, 0, 0.75)
	var footer := Control.new()
	footer.position = CardLayout.FOOTER_RECT.position
	footer.size = CardLayout.FOOTER_RECT.size
	add_child(footer)
	var num := "%s · %s" % [set_info.code if set_info else "???", card.display_number(set_info.printed_size() if set_info else 0)]
	_label(footer, num, Rect2(Vector2(4, 4), Vector2(200, 30)), 16, footer_color, HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(footer, "%s · Illus. placeholder" % game.short_name, Rect2(Vector2(210, 4), Vector2(238, 30)), 14, footer_color, HORIZONTAL_ALIGNMENT_RIGHT, true)


## Art for a card: the real image if res://art/<game>/<art_id>.png exists,
## otherwise procedural placeholder art.
static func make_art(card: CardData, mask_mode: bool) -> Control:
	var path := art_path(card)
	if ResourceLoader.exists(path):
		var mask_path := path.trim_suffix(".png") + "_mask.png"
		if mask_mode:
			var r := ColorRect.new()
			r.color = Color.BLACK
			if ResourceLoader.exists(mask_path):
				var mt := TextureRect.new()
				mt.texture = load(mask_path)
				mt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				mt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				mt.set_anchors_preset(Control.PRESET_FULL_RECT)
				r.add_child(mt)
			return r
		var t := TextureRect.new()
		t.texture = load(path)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.clip_contents = true
		return t
	var p := PlaceholderArt.new()
	p.setup(card.art_id, card.game_id, mask_mode)
	p.clip_contents = true
	return p


func _corner_stat(card: CardData, game: GameInfo) -> String:
	match game.stat_style:
		"arcana":
			return "(%d)" % card.cost
		"pocket":
			return card.stat
		"onepeace":
			return "Cost %d" % card.cost
		"fleshbud":
			return "Pitch %d" % card.cost
		"nogi":
			return "★".repeat(clampi(card.cost, 1, 12)) if card.cost <= 6 else "★×%d" % card.cost
	return ""


func _bottom_stat(card: CardData, game: GameInfo) -> String:
	match game.stat_style:
		"arcana":
			return "%d / %d" % [card.power, card.toughness] if card.card_type.begins_with("Creature") else ""
		"nogi":
			return "%d / %d" % [card.power, card.toughness]
		"onepeace":
			return "%d" % card.power if card.power > 0 else ""
		"fleshbud":
			return "⚔ %d  ⛨ %d" % [card.power, card.toughness]
	return ""


func _fit_text(box: Control, card: CardData, area: Vector2, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var rules := card.rules
	var flavour := card.flavour
	var fs := 22
	while fs > 11:
		var h1 := font.get_multiline_string_size(rules, HORIZONTAL_ALIGNMENT_LEFT, area.x, fs).y
		var h2 := font.get_multiline_string_size(flavour, HORIZONTAL_ALIGNMENT_LEFT, area.x, fs - 2).y if flavour != "" else 0.0
		if h1 + h2 + 10 <= area.y:
			break
		fs -= 1
	var vb := VBoxContainer.new()
	vb.position = Vector2(12, 8)
	vb.size = area
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	var l1 := _plain_label(rules, fs, color)
	l1.custom_minimum_size.x = area.x
	vb.add_child(l1)
	if flavour != "":
		var faded := color
		faded.a = 0.7
		var l2 := _plain_label(flavour, fs - 2, faded)
		l2.custom_minimum_size.x = area.x
		vb.add_child(l2)


func _plain_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ls := LabelSettings.new()
	ls.font_size = font_size
	ls.font_color = color
	ls.line_spacing = 0
	l.label_settings = ls
	return l


func _panel(rect: Rect2, bg: Color, border: Color, bw: int, radius: int) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _box(bg, border, bw, radius))
	add_child(p)
	return p


func _label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color, align: HorizontalAlignment, shrink := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	var fs := font_size
	if shrink:
		var font := ThemeDB.fallback_font
		while fs > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect.size.x:
			fs -= 1
	var ls := LabelSettings.new()
	ls.font_size = fs
	ls.font_color = color
	l.label_settings = ls
	parent.add_child(l)
	return l


static func _box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb
