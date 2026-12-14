extends Control
## Set binders: pages of nine in set order, then a reverse-holo section for
## the master set. Drag a new card from the tray into its pocket; it snaps in
## with a sleeve sound, and a finished page shimmers. Pillar 2: slot, snap, shimmer.

const PER_PAGE := 9
const SWIPE_PX := 120.0
const DRAG_START_PX := 22.0
## The tray shows this many waiting cards at once; "Slot all" handles the rest.
const TRAY_LIMIT := 24

var set_info: SetInfo
var pages: Array = []        # Array of Array[String] (collection keys, "" = blank)
var page_titles: Array[String] = []
var page := 0

var _set_picker: OptionButton
var _completion: Label
var _value: Label
var _page_label: Label
var _page_panel: PanelContainer
var _grid: GridContainer
var _pockets: Array[BinderPocket] = []
var _tray: HBoxContainer
var _tray_scroll: ScrollContainer
var _tray_label: Label
var _inspect: Control
var _sets: Array[SetInfo] = []

# Pointer tracking for swipes and custom drag-and-drop.
var _press := false
var _press_pos := Vector2.ZERO
var _press_tray_key := ""
var _press_pocket: BinderPocket
var _dragging := false
var _drag_key := ""
var _ghost: CardThumb


func _ready() -> void:
	var desk := ColorRect.new()
	desk.color = Color(0.3, 0.19, 0.11)
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desk)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_right = -12
	col.offset_top = 36
	col.offset_bottom = -20
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var back := Button.new()
	back.text = "‹ Shop"
	back.pressed.connect(func() -> void: Scenes.go(get_tree(), Scenes.SHOP))
	top.add_child(back)
	_set_picker = OptionButton.new()
	_set_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_picker.fit_to_longest_item = false
	_set_picker.clip_text = true
	_set_picker.custom_minimum_size.x = 200
	_set_picker.add_theme_font_size_override("font_size", 24)
	_set_picker.item_selected.connect(_on_set_selected)
	top.add_child(_set_picker)

	var info := HBoxContainer.new()
	col.add_child(info)
	_completion = Label.new()
	_completion.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_completion.add_theme_font_size_override("font_size", 22)
	info.add_child(_completion)
	_value = Label.new()
	_value.add_theme_font_size_override("font_size", 22)
	info.add_child(_value)

	# The binder page itself.
	_page_panel = PanelContainer.new()
	_page_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.12, 0.16)
	sb.border_color = Color(0.07, 0.06, 0.08)
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(14)
	_page_panel.add_theme_stylebox_override("panel", sb)
	col.add_child(_page_panel)
	var page_col := VBoxContainer.new()
	page_col.add_theme_constant_override("separation", 8)
	_page_panel.add_child(page_col)
	_page_label = Label.new()
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.add_theme_font_size_override("font_size", 20)
	_page_label.modulate = Color(1, 1, 1, 0.7)
	page_col.add_child(_page_label)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_col.add_child(center)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	center.add_child(_grid)
	for i in PER_PAGE:
		var p := BinderPocket.new()
		_grid.add_child(p)
		_pockets.append(p)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 12)
	col.add_child(nav)
	var prev := Button.new()
	prev.text = "‹ Page"
	prev.pressed.connect(func() -> void: _turn(-1))
	nav.add_child(prev)
	var auto := Button.new()
	auto.text = "Slot all"
	auto.pressed.connect(_slot_all)
	nav.add_child(auto)
	var next := Button.new()
	next.text = "Page ›"
	next.pressed.connect(func() -> void: _turn(1))
	nav.add_child(next)

	# Tray of new cards waiting to be slotted.
	_tray_label = Label.new()
	_tray_label.add_theme_font_size_override("font_size", 20)
	col.add_child(_tray_label)
	_tray_scroll = ScrollContainer.new()
	_tray_scroll.custom_minimum_size.y = 170
	_tray_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_tray_scroll)
	_tray = HBoxContainer.new()
	_tray.add_theme_constant_override("separation", 8)
	_tray_scroll.add_child(_tray)

	_sets = CardDB.available_sets()
	var start := 0
	for i in _sets.size():
		if _sets[i].id == GameState.focus_set_id:
			start = i
	_rebuild_picker()
	_set_picker.select(start)
	_on_set_selected(start)
	GameState.focus_set_id = ""


func _rebuild_picker() -> void:
	var sel := _set_picker.selected
	_set_picker.clear()
	for s in _sets:
		var comp := GameState.set_completion(s.id)
		_set_picker.add_item("%s · %s  (%d/%d)" % [CardDB.game(s.game_id).name, s.name, comp.x, comp.y])
	if sel >= 0:
		_set_picker.select(sel)


func _on_set_selected(i: int) -> void:
	set_info = _sets[i]
	_build_pages()
	# Open on the first page with something to slot, else the first page.
	page = 0
	var waiting := GameState.unslotted_keys(set_info.id)
	if not waiting.is_empty():
		page = _page_of(waiting[0])
	_show_page(false)
	_refresh_tray()
	_refresh_header()


func _build_pages() -> void:
	pages.clear()
	page_titles.clear()
	var main: Array[String] = []
	for c in set_info.cards:
		main.append(c.key())
	var rh: Array[String] = []
	for c in set_info.cards:
		if c.rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON]:
			rh.append(c.key(true))
	_append_section(main, "Main set")
	_append_section(rh, "Reverse holo · master set")


func _append_section(keys: Array[String], title: String) -> void:
	var count := ceili(keys.size() / float(PER_PAGE))
	for p in count:
		var slice: Array[String] = []
		for i in PER_PAGE:
			var idx := p * PER_PAGE + i
			slice.append(keys[idx] if idx < keys.size() else "")
		pages.append(slice)
		page_titles.append("%s · page %d of %d" % [title, p + 1, count])


func _page_of(key: String) -> int:
	for p in pages.size():
		if key in pages[p]:
			return p
	return 0


func _show_page(animate: bool, direction := 1) -> void:
	var keys: Array = pages[page]
	for i in PER_PAGE:
		_pockets[i].setup(keys[i])
	_page_label.text = "%s · %d / %d" % [page_titles[page], page + 1, pages.size()]
	if animate:
		_grid.modulate.a = 0.0
		_grid.position.x += 60 * direction
		var tw := create_tween().set_parallel()
		tw.tween_property(_grid, "modulate:a", 1.0, 0.18)
		tw.tween_property(_grid, "position:x", _grid.position.x - 60 * direction, 0.18).set_ease(Tween.EASE_OUT)


func _turn(d: int) -> void:
	var np := clampi(page + d, 0, pages.size() - 1)
	if np == page:
		return
	page = np
	Sfx.play("page", randf_range(0.95, 1.1), -4.0)
	_show_page(true, d)


func _refresh_header() -> void:
	var comp := GameState.set_completion(set_info.id)
	var pct := 100.0 * comp.x / maxf(comp.y, 1.0)
	_completion.text = "%d / %d collected · %d%%" % [comp.x, comp.y, roundi(pct)]
	_value.text = "Binder value %s" % Market.money(_binder_value())


## Binder value = card values x page-completion bonus x set-completion bonus.
func _binder_value() -> float:
	var total := 0.0
	var full_pages := 0
	for keys: Array in pages:
		var complete := true
		for k: String in keys:
			if k == "":
				continue
			if GameState.is_slotted(k):
				var c := CardDB.card_from_key(k)
				total += Market.price(c, CardDB.key_is_reverse(k))
			else:
				complete = false
		if complete:
			full_pages += 1
	var page_bonus := 1.0 + 0.5 * full_pages / maxf(pages.size(), 1.0)
	var comp := GameState.set_completion(set_info.id)
	var set_bonus := 1.5 if comp.x == comp.y else 1.0
	return total * page_bonus * set_bonus


func _refresh_tray() -> void:
	for c in _tray.get_children():
		c.queue_free()
	var keys := GameState.unslotted_keys(set_info.id)
	_tray_label.text = ("New cards: drag each into its pocket (%d)" % keys.size()) if not keys.is_empty() else "All cards slotted. Rip more packs to fill the gaps."
	for k in keys.slice(0, TRAY_LIMIT):
		var t := CardThumb.new()
		t.custom_minimum_size = Vector2(112, 157)
		t.set_meta("key", k)
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		_tray.add_child(t)
		t.show_card(CardDB.card_from_key(k), CardDB.key_is_reverse(k))
	if keys.size() > TRAY_LIMIT:
		var more := Label.new()
		more.text = "+%d more" % (keys.size() - TRAY_LIMIT)
		more.add_theme_font_size_override("font_size", 22)
		_tray.add_child(more)


func _slot(key: String, pocket: BinderPocket) -> void:
	GameState.slot_card(key)
	GameState.save()
	pocket.snap_in()
	Sfx.play("sleeve", randf_range(0.95, 1.1))
	Haptics.tick()
	if GameState.unslotted_keys(set_info.id).size() >= TRAY_LIMIT:
		_refresh_tray()  # pull the next waiting card into view
	else:
		for c in _tray.get_children():
			if c.get_meta("key", "") == key:
				c.queue_free()
		_tray_label.text = "New cards: drag each into its pocket (%d)" % GameState.unslotted_keys(set_info.id).size()
	_refresh_header()
	_check_page_complete()


func _check_page_complete() -> void:
	var keys: Array = pages[page]
	for k: String in keys:
		if k != "" and not GameState.is_slotted(k):
			return
	# The whole page is in: shimmer across all nine.
	await get_tree().create_timer(0.2).timeout
	Sfx.play("sparkle")
	Haptics.pulse()
	for i in PER_PAGE:
		var p := _pockets[i]
		if p.thumb:
			p.thumb.shimmer((i % 3 + i / 3) * 0.07, 0.6)
	var comp := GameState.set_completion(set_info.id)
	if comp.x == comp.y:
		Sfx.play("fanfare")
		_tray_label.text = "SET COMPLETE! %s is finished." % set_info.name
	_rebuild_picker()


func _slot_all() -> void:
	var keys := GameState.unslotted_keys(set_info.id)
	if keys.is_empty():
		return
	for k in keys:
		GameState.slot_card(k)
	GameState.save()
	Sfx.play("sleeve")
	_show_page(false)
	_refresh_tray()
	_refresh_header()
	_rebuild_picker()
	_check_page_complete()


# --------------------------------------------------------------------------
# Pointer: swipe pages, drag cards from the tray, tap to inspect
# --------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _inspect:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = true
			_press_pos = event.position
			_press_tray_key = _tray_key_at(event.position)
			_press_pocket = _pocket_at(event.position)
		else:
			_on_release(event.position)
	elif event is InputEventMouseMotion and _press:
		var d: Vector2 = event.position - _press_pos
		if _dragging:
			_ghost.global_position = event.position - _ghost.size * 0.5
			get_viewport().set_input_as_handled()
		elif _press_tray_key != "" and -d.y > DRAG_START_PX and absf(d.y) > absf(d.x):
			_start_drag(_press_tray_key, event.position)
			get_viewport().set_input_as_handled()


func _on_release(pos: Vector2) -> void:
	_press = false
	var d := pos - _press_pos
	if _dragging:
		_end_drag(pos)
		get_viewport().set_input_as_handled()
		return
	if d.length() < 16.0:
		if _press_tray_key != "":
			_jump_to(_press_tray_key)
		elif _press_pocket and _press_pocket.look == BinderPocket.Look.SLOTTED:
			_open_inspect(_press_pocket)
		return
	if _press_tray_key == "" and _page_panel.get_global_rect().has_point(_press_pos) and absf(d.x) > SWIPE_PX and absf(d.x) > absf(d.y):
		_turn(-1 if d.x > 0 else 1)


func _tray_key_at(pos: Vector2) -> String:
	if not _tray_scroll.get_global_rect().has_point(pos):
		return ""
	for c in _tray.get_children():
		if c is Control and (c as Control).get_global_rect().has_point(pos):
			return c.get_meta("key", "")
	return ""


func _pocket_at(pos: Vector2) -> BinderPocket:
	for p in _pockets:
		if p.get_global_rect().has_point(pos):
			return p
	return null


func _jump_to(key: String) -> void:
	var np := _page_of(key)
	if np != page:
		var d := 1 if np > page else -1
		page = np
		Sfx.play("page", 1.0, -4.0)
		_show_page(true, d)
	for p in _pockets:
		if p.key == key:
			p.pulse_highlight()


func _start_drag(key: String, pos: Vector2) -> void:
	_dragging = true
	_drag_key = key
	_jump_to(key)
	_ghost = CardThumb.new()
	_ghost.size = Vector2(170, 238)
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.z_index = 100
	add_child(_ghost)
	_ghost.show_card(CardDB.card_from_key(key), CardDB.key_is_reverse(key))
	_ghost.global_position = pos - _ghost.size * 0.5
	_ghost.rotation = deg_to_rad(-4.0)
	Sfx.play("sleeve", 1.3, -10.0)
	Haptics.tick()


func _end_drag(pos: Vector2) -> void:
	_dragging = false
	var target := _pocket_at(pos)
	var ghost := _ghost
	_ghost = null
	if target and target.key == _drag_key:
		var tw := ghost.create_tween().set_parallel()
		tw.tween_property(ghost, "global_position", target.global_position, 0.12)
		tw.tween_property(ghost, "size", target.size, 0.12)
		tw.tween_property(ghost, "rotation", 0.0, 0.12)
		tw.chain().tween_callback(func() -> void:
			ghost.queue_free()
			_slot(_drag_key, target))
	else:
		# Wrong pocket: it slides back to the tray.
		var back_to := _tray_scroll.global_position + Vector2(20, 10)
		var tw := ghost.create_tween().set_parallel()
		tw.tween_property(ghost, "global_position", back_to, 0.2)
		tw.tween_property(ghost, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(ghost.queue_free)
		if target and target.key != "":
			Sfx.play("tick")


# --------------------------------------------------------------------------
# Inspect
# --------------------------------------------------------------------------

func _open_inspect(pocket: BinderPocket) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_inspect = shade
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 60
	col.offset_bottom = -40
	col.offset_left = 30
	col.offset_right = -30
	col.add_theme_constant_override("separation", 10)
	shade.add_child(col)
	var big := CardThumb.new()
	big.custom_minimum_size = Vector2(460, 644)
	big.size_flags_vertical = Control.SIZE_EXPAND_FILL
	big.use_manual_tilt = true
	big.mouse_filter = Control.MOUSE_FILTER_STOP
	col.add_child(big)
	big.show_card(pocket.card, pocket.reverse_holo)
	big.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			big.manual_tilt = (big.manual_tilt + e.relative / 220.0).clamp(Vector2(-1, -1), Vector2(1, 1))
		elif e is InputEventMouseButton and not e.pressed:
			var tw := big.create_tween()
			tw.tween_property(big, "manual_tilt", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	var c := pocket.card
	var price := Market.price(c, pocket.reverse_holo)
	var arrow: String = ["↓", "→", "↑"][Market.trend(c.id) + 1]
	var info := Label.new()
	info.text = "%s%s\n%s · %s · owned ×%d\nMarket %s %s" % [
		c.name, " (reverse holo)" if pocket.reverse_holo else "",
		c.rarity_name(), c.display_number(set_info.printed_size()), GameState.owned(pocket.key),
		Market.money(price), arrow]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 24)
	col.add_child(info)
	var close := Button.new()
	close.text = "Back to binder"
	close.pressed.connect(func() -> void:
		shade.queue_free()
		_inspect = null)
	col.add_child(close)
