extends Control
## Title screen with three save slots.

const BG := Color(0.105, 0.078, 0.063)

var _slots_box: VBoxContainer
var _fan: Control


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_fan = Control.new()
	_fan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fan)
	_build_fan()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	margin.add_theme_constant_override("margin_top", 110)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margin.add_child(col)

	var title := Label.new()
	title.text = "TCGRPG Stories"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Save Uncle Ron's card shop.\nRip packs. Fill binders. Be cosy."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 26)
	sub.modulate = Color(1, 1, 1, 0.8)
	col.add_child(sub)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 14)
	col.add_child(_slots_box)
	_refresh_slots()

	var foot := Label.new()
	foot.text = "v%s · prototype · placeholder art and sound" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 18)
	foot.modulate = Color(1, 1, 1, 0.45)
	col.add_child(foot)
	Sfx.start_music()


## A slowly drifting fan of shiny cards behind the title.
func _build_fan() -> void:
	var picks: Array[CardData] = []
	for s in CardDB.available_sets():
		for c in s.pool(CardData.Rarity.ULTRA):
			picks.append(c)
			break
	picks.shuffle()
	var vp := get_viewport_rect().size
	for i in mini(3, picks.size()):
		var t := CardThumb.new()
		t.size = Vector2(300, 420)
		t.pivot_offset = t.size * 0.5
		t.position = Vector2(vp.x * 0.5 - 150 + (i - 1) * 170, vp.y * 0.47 - 210 + absf(i - 1) * 30)
		t.rotation = deg_to_rad((i - 1) * 12.0)
		t.modulate = Color(1, 1, 1, 0.55)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fan.add_child(t)
		t.show_card(picks[i])
		var tw := t.create_tween().set_loops()
		tw.tween_property(t, "position:y", t.position.y - 16, 2.4 + i * 0.3).set_trans(Tween.TRANS_SINE)
		tw.tween_property(t, "position:y", t.position.y, 2.4 + i * 0.3).set_trans(Tween.TRANS_SINE)


func _refresh_slots() -> void:
	for c in _slots_box.get_children():
		c.queue_free()
	for s in range(1, GameState.SLOT_COUNT + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_slots_box.add_child(row)
		var info := GameState.slot_summary(s)
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 96
		if info.is_empty():
			b.text = "Slot %d · New game" % s
			b.pressed.connect(_new_game.bind(s))
		elif info.get("corrupt", false):
			b.text = "Slot %d · unreadable save" % s
			b.disabled = true
		else:
			b.text = "Slot %d · Day %d · %s · %d cards" % [s, info.day, Market.money(info.money), info.unique]
			b.pressed.connect(_continue.bind(s))
		row.add_child(b)
		if not info.is_empty():
			var del := Button.new()
			del.text = "✕"
			del.custom_minimum_size = Vector2(96, 96)
			del.tooltip_text = "Delete this save"
			del.pressed.connect(_confirm_delete.bind(s))
			row.add_child(del)


func _new_game(s: int) -> void:
	Sfx.play("bell")
	GameState.new_game(s)
	Scenes.go(get_tree(), Scenes.SHOP)


func _continue(s: int) -> void:
	Sfx.play("bell")
	if GameState.load_slot(s):
		Scenes.go(get_tree(), Scenes.SHOP)


func _confirm_delete(s: int) -> void:
	var d := ConfirmationDialog.new()
	d.dialog_text = "Delete save slot %d? This can't be undone." % s
	d.ok_button_text = "Delete"
	add_child(d)
	d.confirmed.connect(func() -> void:
		GameState.delete_slot(s)
		_refresh_slots())
	d.popup_centered()
