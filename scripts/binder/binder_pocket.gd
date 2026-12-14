class_name BinderPocket
extends PanelContainer
## One sleeve on a binder page. Shows the card once it is slotted, a greyed
## silhouette while missing, and a soft glow when the card is owned and
## waiting to be dragged in.

enum Look { EMPTY, MISSING, READY, SLOTTED }

var key := ""
var card: CardData
var reverse_holo := false
var look := Look.EMPTY
var thumb: CardThumb
var _label: Label
var _glow_tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(196, 274)
	mouse_filter = Control.MOUSE_FILTER_PASS
	pivot_offset = custom_minimum_size * 0.5


func setup(p_key: String) -> void:
	key = p_key
	card = CardDB.card_from_key(key) if key != "" else null
	reverse_holo = CardDB.key_is_reverse(key)
	refresh()


func refresh() -> void:
	for c in get_children():
		c.queue_free()
	thumb = null
	_label = null
	if _glow_tween:
		_glow_tween.kill()
	modulate = Color.WHITE
	if card == null:
		look = Look.EMPTY
		_style(Color(0, 0, 0, 0.12), Color(1, 1, 1, 0.05))
		return
	if GameState.is_slotted(key):
		look = Look.SLOTTED
		_style(Color(0, 0, 0, 0.0), Color(1, 1, 1, 0.18))
		thumb = CardThumb.new()
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(thumb)
		thumb.show_card(card, reverse_holo)
		return
	var owned := GameState.owned(key) > 0
	look = Look.READY if owned else Look.MISSING
	_style(Color(0.12, 0.1, 0.1, 0.65), Color(1, 0.85, 0.45, 0.9) if owned else Color(1, 1, 1, 0.12))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	var num := card.number if card.variant == CardData.Variant.PROMO else "#" + card.number.pad_zeros(3)
	_label.text = "%s\n%s%s" % [num, card.rarity_symbol(), " RH" if reverse_holo else ""]
	if owned:
		_label.text += "\nready to slot"
		_label.modulate = Color(1, 0.9, 0.6)
		_glow_tween = create_tween().set_loops()
		_glow_tween.tween_property(self, "modulate", Color(1.15, 1.1, 0.9), 0.7).set_trans(Tween.TRANS_SINE)
		_glow_tween.tween_property(self, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)
	else:
		_label.modulate = Color(1, 1, 1, 0.35)
		if card.rarity == CardData.Rarity.PROMO:
			_label.text += "\npromo: quests & events"
	center.add_child(_label)


func _style(bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(4)
	add_theme_stylebox_override("panel", sb)


## The little pop when a card snaps into the sleeve.
func snap_in() -> void:
	refresh()
	scale = Vector2(1.12, 1.12)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func pulse_highlight() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(self, "modulate", Color(1.6, 1.4, 0.8), 0.15)
		tw.tween_property(self, "modulate", Color.WHITE, 0.15)
