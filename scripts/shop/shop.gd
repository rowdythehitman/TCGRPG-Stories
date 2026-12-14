extends Control
## The shop hub between rips: the pixel-art shop floor with the day's actions.
## Customers, trades and quests arrive in Milestones 3-4; for now the loop is
## buy stock -> rip in the back room -> fill binders -> sell bulk -> lock up.

var _viewport: SubViewport
var _pixel: PixelShop
var _status: Label
var _rent: Label
var _toast: Label
var _rip_button: Button
var _bulk_button: Button
var _popup: Control
var _customer: Customer
var _counter: PanelContainer
var _counter_title: Label
var _counter_line: Label
var _counter_card: CardThumb
var _counter_detail: Label
var _accept: Button
var _decline: Button
var _rng := RandomNumberGenerator.new()
var _bottom: PanelContainer


func _ready() -> void:
	# Pixel world: a 180 x 320 viewport scaled up with nearest filtering.
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(PixelShop.W, PixelShop.H)
	_viewport.disable_3d = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_viewport)
	_pixel = PixelShop.new()
	_viewport.add_child(_pixel)
	var world := TextureRect.new()
	world.texture = _viewport.get_texture()
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	world.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	world.set_anchors_preset(Control.PRESET_FULL_RECT)
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world)

	# Top status bar.
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 36
	add_child(top)
	var top_row := HBoxContainer.new()
	top.add_child(top_row)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_status)
	_rent = Label.new()
	_rent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rent.add_theme_font_size_override("font_size", 22)
	top_row.add_child(_rent)

	# Toast for short messages.
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 150
	_toast.offset_left = -330
	_toast.offset_right = 330
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_toast.modulate.a = 0.0
	add_child(_toast)

	# Actions.
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_bottom = -30
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bottom)
	_bottom = bottom
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	bottom.add_child(grid)
	_rip_button = _action(grid, "Rip packs", _go_rip)
	_action(grid, "Binders", _go_binders)
	_action(grid, "Distributor", _open_distributor)
	_bulk_button = _action(grid, "Bulk buyer", _sell_bulk)
	_action(grid, "Lock up", _lock_up)
	_action(grid, "Settings", _open_settings)

	GameState.money_changed.connect(func(_v: float) -> void: _refresh())
	GameState.inventory_changed.connect(_refresh)
	GameState.collection_changed.connect(_refresh)
	GameState.day_changed.connect(func(_d: int) -> void: _refresh())
	_build_counter()
	_refresh()
	Sfx.start_music()
	_rng.randomize()
	_next_customer(1.2)


func _action(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 80)
	b.add_theme_font_size_override("font_size", 24)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _refresh() -> void:
	_status.text = "Day %d · %s" % [GameState.day, Market.money(GameState.money)]
	var due := GameState.days_until_rent()
	var owed := "" if GameState.rent_owed <= 0.0 else " (+%s owed)" % Market.money(GameState.rent_owed)
	_rent.text = "Rent %s in %d day%s%s" % [Market.money(GameState.RENT), due, "" if due == 1 else "s", owed]
	_rip_button.text = "Rip (%d)" % GameState.total_packs()
	_bulk_button.text = "Bulk (%d)" % GameState.duplicate_count()
	_pixel.refresh_stock()
	if _customer == null and _counter_title:
		_show_quiet()


func toast(text: String) -> void:
	_toast.text = text
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.4)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _go_rip() -> void:
	Sfx.play("bell", 0.8, -6.0)
	Scenes.go(get_tree(), Scenes.PACK_OPENING)


func _go_binders() -> void:
	Sfx.play("page")
	Scenes.go(get_tree(), Scenes.BINDER)


func _sell_bulk() -> void:
	var r := GameState.sell_duplicates()
	if r.sold == 0:
		toast("The bulk buyer shrugs: no spare commons or uncommons to buy.")
		return
	Sfx.play("till")
	toast("Sold %d spare cards to the bulk buyer for %s." % [r.sold, Market.money(r.earned)])


func _lock_up() -> void:
	if _customer:
		toast("Finish with the customer at the counter first.")
		return
	Sfx.play("bell", 0.7)
	var fade := create_tween()
	fade.tween_property(_pixel, "night", 1.0, 0.8)
	await fade.finished
	var report := GameState.end_day()
	var fade_in := create_tween()
	fade_in.tween_interval(0.4)
	fade_in.tween_property(_pixel, "night", 0.0, 0.8)
	if report.rent_due:
		if report.rent_owed > 0.0:
			toast("Rent day. The landlord grumbles about the %s still owed, but gives you more time." % Market.money(report.rent_owed))
		else:
			Sfx.play("till")
			toast("Rent paid: %s. The lights stay on!" % Market.money(report.rent_paid))
	else:
		toast("Day %d. The shop smells of fresh card stock." % GameState.day)
	_refresh()
	_next_customer(2.0)


# --------------------------------------------------------------------------
# Popups
# --------------------------------------------------------------------------

func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


func _make_popup(title_text: String) -> VBoxContainer:
	_close_popup()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_popup = shade
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = 140
	panel.offset_bottom = -140
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 34)
	head.add_child(title)
	var close := Button.new()
	close.text = "Done"
	close.pressed.connect(_close_popup)
	head.add_child(close)
	return col


func _open_distributor() -> void:
	var col := _make_popup("Distributor")
	var money := Label.new()
	col.add_child(money)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var update_money := func() -> void:
		money.text = "Till: %s · back room: %d packs" % [Market.money(GameState.money), GameState.total_packs()]
	update_money.call()
	for gid in CardDB.game_order:
		var g: GameInfo = CardDB.game(gid)
		var gl := Label.new()
		gl.text = g.name
		gl.add_theme_color_override("font_color", g.color("signature").lightened(0.3))
		list.add_child(gl)
		for sid in g.set_ids:
			var s: SetInfo = CardDB.get_set(sid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			list.add_child(row)
			var name_l := Label.new()
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_l.add_theme_font_size_override("font_size", 24)
			row.add_child(name_l)
			if not s.is_available():
				name_l.text = "%s · coming soon" % s.name
				name_l.modulate.a = 0.5
				continue
			var refresh_row := func() -> void:
				name_l.text = "%s · %s (have %d)" % [s.name, Market.money(g.pack_price), GameState.pack_count(sid)]
			refresh_row.call()
			for n in [1, 6]:
				var b := Button.new()
				b.text = "+%d" % n
				b.pressed.connect(func() -> void:
					if GameState.buy_packs(sid, n):
						Sfx.play("till")
						refresh_row.call()
						update_money.call()
						GameState.save()
					else:
						toast("Not enough in the till for that order."))
				row.add_child(b)


func _open_settings() -> void:
	var col := _make_popup("Settings")
	for entry in [["haptics", "Haptics"], ["music", "Music"], ["rip_speed", "Fast rip (auto-flip commons)"]]:
		var cb := CheckButton.new()
		cb.text = entry[1]
		cb.button_pressed = GameState.settings.get(entry[0], true)
		cb.toggled.connect(func(on: bool) -> void: GameState.set_setting(entry[0], on))
		col.add_child(cb)
	var stats := Label.new()
	var best := CardDB.card_from_key(str(GameState.stats.get("best_pull", "")))
	stats.text = "Packs opened: %d · God packs: %d\nBest pull: %s" % [
		GameState.stats.get("packs_opened", 0), GameState.stats.get("god_packs", 0),
		"%s (%s)" % [best.name, Market.money(GameState.stats.get("best_pull_value", 0.0))] if best else "none yet"]
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_theme_font_size_override("font_size", 22)
	col.add_child(stats)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var menu := Button.new()
	menu.text = "Save and quit to title"
	menu.pressed.connect(func() -> void:
		GameState.save()
		Scenes.go(get_tree(), Scenes.MAIN_MENU))
	col.add_child(menu)


# --------------------------------------------------------------------------
# Customers at the counter
# --------------------------------------------------------------------------

func _build_counter() -> void:
	_counter = PanelContainer.new()
	_counter.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_counter.offset_left = 16
	_counter.offset_right = -16
	_counter.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_counter)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_counter.add_child(row)
	_counter_card = CardThumb.new()
	_counter_card.custom_minimum_size = Vector2(130, 182)
	_counter_card.visible = false
	row.add_child(_counter_card)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	_counter_title = Label.new()
	_counter_title.add_theme_font_size_override("font_size", 22)
	_counter_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	col.add_child(_counter_title)
	_counter_line = Label.new()
	_counter_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_counter_line.add_theme_font_size_override("font_size", 24)
	col.add_child(_counter_line)
	_counter_detail = Label.new()
	_counter_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_counter_detail.add_theme_font_size_override("font_size", 20)
	_counter_detail.modulate = Color(1, 1, 1, 0.75)
	col.add_child(_counter_detail)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	col.add_child(buttons)
	_accept = Button.new()
	_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_accept.add_theme_font_size_override("font_size", 22)
	_accept.pressed.connect(_settle.bind(true))
	buttons.add_child(_accept)
	_decline = Button.new()
	_decline.text = "No thanks"
	_decline.add_theme_font_size_override("font_size", 22)
	_decline.pressed.connect(_settle.bind(false))
	buttons.add_child(_decline)
	_counter.resized.connect(_place_counter)
	_bottom.resized.connect(_place_counter)
	_show_quiet()


## Keeps the counter panel sitting just above the action buttons.
func _place_counter() -> void:
	_counter.offset_bottom = _bottom.offset_bottom - _bottom.size.y - 12
	_counter.offset_top = _counter.offset_bottom


func _show_quiet() -> void:
	_counter_card.visible = false
	_accept.visible = false
	_decline.visible = false
	_counter_detail.text = ""
	if GameState.visits_left() > 0:
		_counter_title.text = "Shop hours"
		_counter_line.text = "The shop is open. Someone will be in shortly…"
	else:
		_counter_title.text = "Evening"
		_counter_line.text = "It's gone quiet. Rip some packs, sort the binders, and lock up when you're ready."
	_place_counter.call_deferred()


func _next_customer(delay: float) -> void:
	if GameState.visits_left() <= 0:
		_show_quiet()
		return
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or _customer != null or GameState.visits_left() <= 0:
		return
	_customer = Customer.generate(_rng)
	await _pixel.customer_enter(_customer.look).finished
	if not is_inside_tree():
		return
	Sfx.play("bell", randf_range(0.95, 1.1), -4.0)
	_show_customer(_customer)


func _show_customer(c: Customer) -> void:
	_counter_title.text = c.title()
	_counter_line.text = "\u201c%s\u201d" % c.line
	_counter_card.visible = false
	_accept.visible = c.request != Customer.Request.NOTHING
	_decline.visible = true
	_decline.text = "No thanks" if _accept.visible else "Maybe next time"
	_accept.text = c.accept_label()
	_accept.disabled = not c.can_accept()
	_counter_detail.text = c.cant_reason() if _accept.visible and not c.can_accept() else ""
	match c.request:
		Customer.Request.BUY_CARD:
			var card := CardDB.card_from_key(c.card_key)
			var rh := CardDB.key_is_reverse(c.card_key)
			_counter_card.visible = true
			_counter_card.show_card(card, rh)
			var market := Market.price(card, rh)
			var have := GameState.owned(c.card_key)
			var note := ""
			if have == 1 and GameState.is_slotted(c.card_key):
				note = " It's your only copy, and it's in your binder."
			elif have > 1:
				note = " You have %d." % have
			_counter_detail.text = "%s%s · market %s.%s" % [card.name, " (reverse holo)" if rh else "", Market.money(market), note] \
					if have > 0 else "%s%s · you don't have one." % [card.name, " (reverse holo)" if rh else ""]
		Customer.Request.BUY_PACKS:
			_counter_detail.text = "You have %d in the back room (cost %s each from the distributor)." % [
				GameState.pack_count(c.set_id), Market.money(Market.pack_price(c.set_id))]
		Customer.Request.SELL_BULK:
			_counter_detail.text = "%d %s commons and uncommons, roughly. About %s a card." % [
				c.bulk_keys.size(), CardDB.get_set(c.set_id).name, Market.money(c.price / c.bulk_keys.size())]
	_place_counter.call_deferred()


func _settle(accepted: bool) -> void:
	if _customer == null:
		return
	var c := _customer
	var msg := GameState.settle_customer(c, accepted)
	_accept.visible = false
	_decline.visible = false
	if accepted and msg != "":
		Sfx.play("till")
		Haptics.tick()
		toast(msg)
		_counter_line.text = "\u201cCheers!\u201d"
	else:
		_counter_line.text = "\u201cNo worries. See you around.\u201d"
	await _pixel.customer_leave().finished
	_customer = null
	_refresh()
	_next_customer(randf_range(1.5, 3.0))
