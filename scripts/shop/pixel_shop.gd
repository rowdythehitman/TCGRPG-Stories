class_name PixelShop
extends Node2D
## Placeholder pixel-art shop floor, drawn with primitives at 180 x 320 and
## integer-scaled up. Replace with real sprites and a TileMap later; the
## shelf stock and the evening light already follow the game state.

const W := 180
const H := 320

var night := 0.0
var _t := 0.0
var _rain: Array[Vector2] = []
var _pack_colors: Array[Color] = []

## The customer at (or walking to) the counter; empty when nobody is in.
var customer_look: Dictionary = {}
var customer_x := 200.0
var customer_walking := false
const COUNTER_X := 104.0
const DOOR_X := 200.0


## Walks a customer in from the door to the counter.
func customer_enter(look: Dictionary) -> Tween:
	customer_look = look
	customer_x = DOOR_X
	customer_walking = true
	var tw := create_tween()
	tw.tween_property(self, "customer_x", COUNTER_X, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: customer_walking = false)
	return tw


func customer_leave() -> Tween:
	customer_walking = true
	var tw := create_tween()
	tw.tween_property(self, "customer_x", DOOR_X, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		customer_walking = false
		customer_look = {})
	return tw


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 40:
		_rain.append(Vector2(rng.randf() * 60.0, rng.randf() * 70.0))
	refresh_stock()


## Rebuild the shelves from the back-room stock.
func refresh_stock() -> void:
	_pack_colors.clear()
	for s in CardDB.available_sets():
		var g: GameInfo = CardDB.game(s.game_id)
		for i in mini(GameState.pack_count(s.id), 8):
			_pack_colors.append(g.color("pack_b"))
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(floorf(x), floorf(y), floorf(w), floorf(h)), c)


func _draw() -> void:
	var wall := Color(0.42, 0.27, 0.18)
	var wall_dark := Color(0.33, 0.2, 0.13)
	var wood := Color(0.48, 0.3, 0.17)
	var wood_dark := Color(0.32, 0.19, 0.1)

	# Wall with wallpaper stripes, and the floorboards.
	_px(0, 0, W, 210, wall)
	for x in range(0, W, 12):
		_px(x, 0, 5, 210, wall_dark)
	_px(0, 206, W, 4, wood_dark)
	for y in range(210, H, 10):
		_px(0, y, W, 9, wood if posmod(int(y / 10.0), 2) == 0 else wood.darkened(0.08))
		_px(((y * 7) % 50) + 20, y, 1, 9, wood_dark)

	# Window with rain and the high street beyond.
	var outside := Color(0.18, 0.24, 0.42).lerp(Color(0.05, 0.06, 0.15), night)
	var wy := 62
	_px(12, wy, 64, 74, Color(0.2, 0.12, 0.07))
	_px(15, wy + 3, 58, 68, outside)
	_px(15, wy + 50, 58, 21, Color(0.1, 0.12, 0.2).lerp(Color(0.03, 0.03, 0.08), night))
	for i in 3:
		_px(20 + i * 18, wy + 30 - i * 6, 12, 22 + i * 6, Color(0.12, 0.14, 0.25))
		_px(23 + i * 18, wy + 36 - i * 6, 3, 3, Color(1, 0.85, 0.4, 0.6 + night * 0.4))
	for r in _rain:
		var y := fmod(r.y + _t * 90.0, 68.0)
		_px(15 + r.x * 0.96, wy + 3 + y, 1, 3, Color(0.7, 0.8, 1.0, 0.45))
	_px(43, wy + 3, 2, 68, Color(0.2, 0.12, 0.07))
	_px(15, wy + 35, 58, 2, Color(0.2, 0.12, 0.07))

	# Shop sign, hung below the status bar.
	_px(8, 38, 84, 18, Color(0.16, 0.09, 0.05))
	_px(10, 40, 80, 14, Color(0.25, 0.42, 0.3))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(10, 51), GameState.shop_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 80, 10, Color(1, 0.88, 0.55))

	# Shelves of sealed stock.
	for row in 3:
		var y := 62 + row * 34
		_px(90, y + 22, 82, 4, wood_dark)
		_px(90, y + 26, 82, 2, Color(0, 0, 0, 0.25))
	for i in mini(_pack_colors.size(), 30):
		var row := int(i / 10.0)
		var col := i % 10
		var c := _pack_colors[i]
		_px(92 + col * 8, 62 + row * 34 + 8, 6, 14, c)
		_px(92 + col * 8, 62 + row * 34 + 8, 6, 2, c.lightened(0.4))
		if int(_t * 2.0 + i) % 9 == 0:
			_px(93 + col * 8, 62 + row * 34 + 11, 1, 1, Color.WHITE)

	# Uncle Ron's portrait.
	_px(28, 144, 30, 36, Color(0.6, 0.45, 0.2))
	_px(31, 147, 24, 30, Color(0.3, 0.38, 0.45))
	_px(38, 153, 10, 10, Color(0.9, 0.72, 0.58))
	_px(36, 151, 14, 4, Color(0.85, 0.85, 0.85))
	_px(35, 164, 16, 13, Color(0.45, 0.25, 0.2))

	_draw_customer()

	# Counter with the glass display case and till.
	_px(8, 196, 164, 46, wood_dark)
	_px(10, 198, 160, 6, wood.lightened(0.15))
	_px(14, 206, 90, 30, Color(0.55, 0.75, 0.8, 0.35))
	for i in 6:
		var cc := Color.from_hsv(fmod(i * 0.17, 1.0), 0.5, 0.95)
		_px(18 + i * 14, 214, 10, 14, cc)
		if int(_t * 3.0 + i * 2) % 7 == 0:
			_px(20 + i * 14, 216, 2, 2, Color.WHITE)
	_px(120, 180, 30, 18, Color(0.25, 0.25, 0.28))
	_px(122, 182, 26, 8, Color(0.4, 0.7, 0.45))
	_px(124, 192, 22, 6, Color(0.15, 0.15, 0.17))

	# The shop cat, asleep on the counter (it breathes).
	var breathe := sin(_t * 2.0) * 0.6
	_px(60, 186 - breathe, 22, 10 + breathe, Color(0.95, 0.6, 0.3))
	_px(78, 182, 8, 8, Color(0.95, 0.6, 0.3))
	_px(79, 180, 2, 3, Color(0.95, 0.6, 0.3))
	_px(84, 180, 2, 3, Color(0.95, 0.6, 0.3))
	_px(80, 186, 4, 1, Color(0.3, 0.15, 0.1))
	_px(56, 192, 6, 3, Color(0.95, 0.6, 0.3))

	# A warm lamp.
	_px(140, 40, 2, 30, Color(0.2, 0.2, 0.2))
	_px(132, 68, 18, 8, Color(0.9, 0.75, 0.35))
	draw_circle(Vector2(141, 80), 26, Color(1, 0.8, 0.4, 0.08 + night * 0.08))

	# Evening falls.
	if night > 0.0:
		_px(0, 0, W, H, Color(0.05, 0.03, 0.12, night * 0.55))


## A chunky placeholder person standing behind the counter.
func _draw_customer() -> void:
	if customer_look.is_empty():
		return
	var hgt: float = customer_look.get("height", 1.0)
	var bob := absf(sin(_t * 9.0)) * 2.0 if customer_walking else sin(_t * 1.5) * 0.5
	var feet := 206.0
	var x := floorf(customer_x)
	var leg_h := 18.0 * hgt
	var body_h := 22.0 * hgt
	var top := feet - leg_h - body_h - 14.0 - bob
	var step := sin(_t * 9.0) * 2.0 if customer_walking else 0.0
	_px(x - 6 + step, feet - leg_h, 5, leg_h, customer_look.legs)
	_px(x + 1 - step, feet - leg_h, 5, leg_h, customer_look.legs)
	_px(x - 9, feet - leg_h - body_h - bob, 18, body_h, customer_look.shirt)
	_px(x - 11, feet - leg_h - body_h + 3 - bob, 3, body_h * 0.7, customer_look.shirt.darkened(0.2))
	_px(x + 8, feet - leg_h - body_h + 3 - bob, 3, body_h * 0.7, customer_look.shirt.darkened(0.2))
	_px(x - 6, top, 12, 13, customer_look.skin)
	_px(x - 7, top - 2, 14, 5, customer_look.hair)
	_px(x - 7, top + 1, 2, 6, customer_look.hair)
	if not customer_walking:
		_px(x - 3, top + 6, 2, 2, Color(0.1, 0.08, 0.08))
		_px(x + 2, top + 6, 2, 2, Color(0.1, 0.08, 0.08))
