class_name PackSummary
extends PanelContainer
## All of a pack's pulls laid out in a grid, with values, NEW badges and a
## one-tap "send to binder".

signal binder_pressed
signal again_pressed
signal shop_pressed

const COLUMNS := 4
const THUMB := Vector2(150, 210)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 16
	offset_right = -16
	offset_top = 130
	offset_bottom = -30


func show_result(result: PackGenerator.PackResult) -> void:
	var set_info: SetInfo = CardDB.get_set(result.set_id)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var title := Label.new()
	title.text = ("GOD PACK! " if result.god_pack else "") + "Your pulls · " + set_info.name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	root.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)

	var new_count := 0
	for i in result.cards.size():
		var p: PulledCard = result.cards[i]
		if p.is_new:
			new_count += 1
		grid.add_child(_cell(p, i))

	var total := Label.new()
	total.text = "Pack value %s · %d new for the binder" % [Market.money(result.total_value()), new_count]
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_font_size_override("font_size", 24)
	root.add_child(total)
	if result.pity_triggered:
		var pity := Label.new()
		pity.text = "Collector's instinct: you had a feeling about that rare."
		pity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pity.add_theme_font_size_override("font_size", 20)
		pity.modulate = Color(1.0, 0.85, 0.5)
		root.add_child(pity)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	root.add_child(buttons)
	var to_binder := Button.new()
	to_binder.text = "Send to binder"
	to_binder.pressed.connect(func() -> void: binder_pressed.emit())
	buttons.add_child(to_binder)
	var again := Button.new()
	again.text = "Rip another (%d)" % GameState.total_packs()
	again.disabled = GameState.total_packs() <= 0
	again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(again)
	var shop := Button.new()
	shop.text = "Shop"
	shop.pressed.connect(func() -> void: shop_pressed.emit())
	buttons.add_child(shop)

	# Pop the cards in one after another.
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)


func _cell(p: PulledCard, index: int) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var thumb := CardThumb.new()
	thumb.custom_minimum_size = THUMB
	thumb.show_card(p.card, p.reverse_holo)
	box.add_child(thumb)
	if p.is_new:
		var badge := Label.new()
		badge.text = "NEW"
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color(0.1, 0.05, 0.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.82, 0.25)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		badge.add_theme_stylebox_override("normal", sb)
		badge.position = Vector2(6, 6)
		thumb.add_child(badge)
	var label := Label.new()
	var rh := " RH" if p.reverse_holo else ""
	label.text = "%s%s · %s" % [p.card.rarity_symbol(), rh, Market.money(p.value)]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", CardLayout.rarity_color(p.card.rarity))
	box.add_child(label)
	box.scale = Vector2(0.6, 0.6)
	box.modulate.a = 0.0
	var tw := box.create_tween().set_parallel()
	tw.tween_property(box, "modulate:a", 1.0, 0.2).set_delay(0.05 * index)
	tw.tween_property(box, "scale", Vector2.ONE, 0.3).set_delay(0.05 * index).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return box
