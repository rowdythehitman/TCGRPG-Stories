extends Node3D
## The back-room rip mat. Pick a pack, tear it open, flip the cards and let
## the big hits land. Pillar 1: the rip is the reward.
##
## Sequence: PICK -> TEAR -> (cards slide out and fan) -> FLIP each card ->
## TEASE before a hit -> REVEAL -> ADMIRE (tilt, pinch, flick to keep) -> SUMMARY.

enum State { LOADING, PICK, LIFTING, TEAR, OPENING, FLIP, BUSY, TEASE, ADMIRE, SUMMARY, EMPTY }

const CAM_POS := Vector3(0.0, 3.3, 2.5)
const LOOK_AT := Vector3(0.0, 0.0, 0.15)
const HOLD_DIST := 2.1
const HERO_DIST := 1.45
const MIN_HERO_DIST := 0.85
const PILE_POS := Vector3(-0.85, 0.03, 1.55)
## How far a card is pulled towards the camera, clear of the stack, before it
## flips. Must exceed half the card's width, or its edge swings through the
## cards behind it.
const PRESENT_LIFT := 0.42
const BASE_FOV := 42.0
const PACK_SLOTS := [
	Vector3(-0.8, 0.02, 0.45), Vector3(0.0, 0.02, 0.45), Vector3(0.8, 0.02, 0.45),
	Vector3(-0.42, 0.02, -0.85), Vector3(0.42, 0.02, -0.85),
]
const TIER_GLOW := {
	PulledCard.Tier.RARE: Color(0.85, 0.9, 1.0),
	PulledCard.Tier.HOLO: Color(1.0, 1.0, 1.0),
	PulledCard.Tier.ULTRA: Color(1.0, 0.72, 0.2),
	PulledCard.Tier.SECRET: Color(1.0, 0.3, 0.9),
}
const TIER_GLOW_STRENGTH := [0.0, 0.55, 1.0, 1.5, 2.2]
const TIER_HINTS := ["", "A faint shine…", "It's glowing!", "It's… trembling?!", "Something BIG is in here…"]
const TAP_MAX_PX := 30.0
const TAP_MAX_MS := 450
const FLICK_MIN_PX := 140.0

@onready var env: Environment = $WorldEnvironment.environment
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var spot: SpotLight3D = $Spot
@onready var cam_pivot: Node3D = $CamPivot
@onready var cam: Camera3D = $CamPivot/Camera3D
@onready var backdrop: MeshInstance3D = $Backdrop
@onready var flash: ColorRect = $UI/Flash
@onready var hint: Label = $UI/Hint
@onready var title: Label = $UI/TopBar/Title
@onready var speed_toggle: CheckButton = $UI/TopBar/Speed
@onready var keep_button: Button = $UI/Keep
@onready var empty_panel: Control = $UI/Empty
@onready var ui: CanvasLayer = $UI

var state := State.LOADING
var tilt := TiltInput.new()
var packs: Array[Pack3D] = []
var pack: Pack3D
var result: PackGenerator.PackResult
var cards: Array[Card3D] = []
var current := 0
var pile_count := 0
var faces_ready := false
var back_tex: Texture2D

var _cam_basis := Basis()
var _fwd := Vector3.FORWARD
var _hero: Card3D
var _hero_dist := HERO_DIST
var _pressing := false
var _press_pos := Vector2.ZERO
var _press_time := 0
var _touches := {}
var _pinch_dist_start := 0.0
var _pinch_hero_start := HERO_DIST
var _tear_active := false
var _tear_base := 0.0
var _tear_progress := 0.0
var _tear_dir := 0.0
var _tear_last_cm := 0
var _crinkle_last := 0.0
var _tremble := 0.0
var _tremble_base := Vector3.ZERO
var _auto_running := false
var _base := {}
var _summary: Control


func _ready() -> void:
	var home := Transform3D(Basis(), CAM_POS).looking_at(LOOK_AT, Vector3.UP)
	_cam_basis = home.basis
	_fwd = -home.basis.z
	cam_pivot.position = CAM_POS + _fwd * HERO_DIST
	cam.transform = Transform3D(home.basis, CAM_POS - cam_pivot.position)
	cam.fov = BASE_FOV
	key_light.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	spot.position = Vector3(0.0, 4.2, 0.4)
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	backdrop.transform = Transform3D(_cam_basis, CAM_POS + _fwd * 2.45)
	_base = {
		"key": key_light.light_energy, "spot": spot.light_energy,
		"ambient": env.ambient_light_energy, "glow": env.glow_intensity,
	}
	speed_toggle.button_pressed = GameState.settings.get("rip_speed", false)
	speed_toggle.toggled.connect(_on_speed_toggled)
	$UI/TopBar/Back.pressed.connect(_go_shop)
	$UI/Empty/VBox/ToShop.pressed.connect(_go_shop)
	keep_button.pressed.connect(_keep)
	Sfx.start_music()
	_enter_pick()


# --------------------------------------------------------------------------
# Transforms
# --------------------------------------------------------------------------

## Where card k (0 = the one being flipped) sits in the fanned hand.
func _hold_xform(k: int) -> Transform3D:
	var right := _cam_basis.x
	var up := _cam_basis.y
	var pos := CAM_POS + _fwd * (HOLD_DIST + k * 0.012) + right * (k * 0.02) + up * (k * 0.008 - 0.06)
	return Transform3D(_cam_basis * Basis(Vector3.BACK, -deg_to_rad(k * 2.2)), pos)


func _hero_pos() -> Vector3:
	return CAM_POS + _fwd * _hero_dist + _cam_basis.y * 0.03


func _hero_xform() -> Transform3D:
	return Transform3D(_cam_basis, _hero_pos())


## Where the card being flipped sits: in front of the stack, so it can turn.
func _present_xform() -> Transform3D:
	var hold := _hold_xform(0)
	return Transform3D(_cam_basis, hold.origin - _fwd * PRESENT_LIFT + _cam_basis.y * 0.04)


## Moves a card, replacing any movement it already had, so tweens never fight.
func _move(c: Card3D, target: Transform3D, duration: float, trans := Tween.TRANS_QUAD, ease := Tween.EASE_OUT) -> Tween:
	if c.move_tween and c.move_tween.is_valid():
		c.move_tween.kill()
	c.move_tween = c.create_tween()
	c.move_tween.tween_property(c, "transform", target, duration).set_trans(trans).set_ease(ease)
	return c.move_tween


func _pack_hold_xform() -> Transform3D:
	return Transform3D(_cam_basis, CAM_POS + _fwd * HOLD_DIST - _cam_basis.y * 0.05)


func _flat_on_mat(pos: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0), pos)


# --------------------------------------------------------------------------
# Pick
# --------------------------------------------------------------------------

func _enter_pick() -> void:
	state = State.LOADING
	_clear_all()
	var sets := GameState.sets_with_packs()
	title.text = "The Back Room · %d packs" % GameState.total_packs()
	if sets.is_empty():
		state = State.EMPTY
		hint.text = ""
		empty_panel.show()
		return
	hint.text = "Pick a pack to rip"
	for i in mini(sets.size(), PACK_SLOTS.size()):
		var s := sets[i]
		var art := await CardFaces.pack_art(s.id, false)
		if not is_inside_tree():
			return
		var p := Pack3D.new()
		add_child(p)
		p.setup(s, art)
		var target := _flat_on_mat(PACK_SLOTS[i], randf_range(-0.12, 0.12))
		p.transform = target.translated(Vector3(0.0, 0.9, 0.0))
		var label := Label3D.new()
		label.text = "%s\n× %d" % [s.name, GameState.pack_count(s.id)]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 40
		label.outline_size = 12
		label.pixel_size = 0.0028
		label.width = 250.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.position = PACK_SLOTS[i] + Vector3(0.0, 0.12, 0.72)
		label.modulate = Color(1.0, 0.95, 0.85)
		add_child(label)
		p.label = label
		packs.append(p)
		var tw := p.create_tween()
		tw.tween_property(p, "transform", target, 0.4 + i * 0.06).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Sfx.play("whoosh", 1.2 + i * 0.05, -12.0)
	state = State.PICK


func _pick_at(pos: Vector2) -> void:
	# Front row first, so overlapping packs pick the nearest.
	for p in packs:
		if Geometry2D.is_point_in_polygon(pos, p.screen_polygon(cam)):
			_pick(p)
			return


func _pick(p: Pack3D) -> void:
	state = State.LIFTING
	result = GameState.open_pack(p.set_info.id)
	if result == null:
		state = State.PICK
		return
	pack = p
	for other in packs:
		if other.label:
			other.label.queue_free()
		if other != p:
			var tw := other.create_tween().set_parallel()
			tw.tween_property(other, "position", other.position + Vector3(0.0, -0.3, -1.2), 0.4).set_ease(Tween.EASE_IN)
			tw.tween_method(other.set_fade, 1.0, 0.0, 0.35)
			tw.chain().tween_callback(other.queue_free)
	packs.clear()
	faces_ready = false
	_prepare_faces()
	title.text = CardDB.get_set(result.set_id).name
	hint.text = ""
	Sfx.play("whoosh")
	Haptics.flip()
	if result.god_pack:
		# A different-coloured wrapper: the god-pack tell.
		var gtex := await CardFaces.pack_art(result.set_id, true)
		p.set_art(gtex)
		Sfx.play("sparkle", 0.8)
	var lift := create_tween()
	lift.tween_property(p, "transform", _pack_hold_xform(), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await lift.finished
	if result.best_tier() == PulledCard.Tier.SECRET or result.god_pack:
		# Secret rares make the pack itself glow before it is torn.
		var glow_col := Color(1.0, 0.8, 0.3) if result.god_pack else Color(1.0, 0.3, 0.9)
		var gt := p.create_tween().set_loops()
		gt.tween_method(func(v: float) -> void: p.set_glow(glow_col, v), 0.05, 0.55, 0.7).set_trans(Tween.TRANS_SINE)
		gt.tween_method(func(v: float) -> void: p.set_glow(glow_col, v), 0.55, 0.05, 0.7).set_trans(Tween.TRANS_SINE)
	_tear_progress = 0.0
	_tear_dir = 0.0
	state = State.TEAR
	hint.text = "Swipe along the top to tear it open"


func _prepare_faces() -> void:
	var list: Array = []
	for pc in result.cards:
		list.append(pc.card)
	back_tex = await CardFaces.back(CardDB.get_set(result.set_id).game_id)
	await CardFaces.prepare_faces(list)
	faces_ready = true


# --------------------------------------------------------------------------
# Tear
# --------------------------------------------------------------------------

func _tear_zone() -> Rect2:
	var poly := pack.screen_polygon(cam, true)
	var r := Rect2(poly[0], Vector2.ZERO)
	for pt in poly:
		r = r.expand(pt)
	return r.grow_individual(80.0, 150.0, 80.0, 120.0)


func _tear_drag(pos: Vector2) -> void:
	if not _tear_active or pack == null:
		return
	var poly := pack.screen_polygon(cam, true)
	var width := maxf(absf(poly[1].x - poly[0].x), 40.0)
	var dx := pos.x - _press_pos.x
	if _tear_dir == 0.0:
		if absf(dx) < 12.0:
			return
		_tear_dir = signf(dx)
	var progress := clampf(_tear_base + dx * _tear_dir / (width * 0.85), 0.0, 1.0)
	if progress <= _tear_progress:
		return
	var cm := int(absf(dx) / _px_per_cm())
	if cm > _tear_last_cm:
		_tear_last_cm = cm
		Haptics.tick()
	if progress - _crinkle_last > 0.07:
		_crinkle_last = progress
		Sfx.play("crinkle", 1.0, -3.0, 0.25)
	_tear_progress = progress
	pack.set_tear(progress, _tear_dir)
	if progress >= 1.0:
		_torn()


func _px_per_cm() -> float:
	var dpi := float(DisplayServer.screen_get_dpi())
	var scale := float(DisplayServer.window_get_size().x) / maxf(get_viewport().get_visible_rect().size.x, 1.0)
	return maxf(dpi / 2.54 / maxf(scale, 0.01), 20.0)


func _torn() -> void:
	state = State.OPENING
	_tear_active = false
	hint.text = ""
	Sfx.play("rip")
	Haptics.pulse()
	var strip := pack.strip
	var tw := pack.create_tween().set_parallel()
	tw.tween_property(strip, "position", strip.position + Vector3(0.9 * _tear_dir, 0.55, 0.35), 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(strip, "rotation", Vector3(0.6, 0.0, -1.4 * _tear_dir), 0.5)
	tw.chain().tween_callback(strip.hide)
	while not faces_ready:
		await get_tree().process_frame
	_spawn_cards()
	# The stack slides up out of the pack while the empty wrapper drops away.
	var slide := create_tween().set_parallel()
	for i in cards.size():
		var c := cards[i]
		slide.tween_property(c, "position", c.position + _cam_basis.y * 1.05, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(i * 0.012)
	slide.tween_property(pack, "position", pack.position - _cam_basis.y * 1.9 + _fwd * 0.4, 0.6).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slide.tween_method(pack.set_fade, 1.0, 0.0, 0.5).set_delay(0.2)
	Sfx.play("sleeve")
	await slide.finished
	pack.queue_free()
	pack = null
	var last: Tween
	for i in cards.size():
		last = _move(cards[i], _hold_xform(i), 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	await last.finished
	current = 0
	hint.text = "Tap to flip"
	_present_current(false)


func _spawn_cards() -> void:
	cards.clear()
	var origin := pack.global_position
	for i in result.cards.size():
		var pc: PulledCard = result.cards[i]
		var c := Card3D.new()
		add_child(c)
		c.setup(pc, CardFaces.cached_face(pc.card), back_tex)
		c.transform = Transform3D(_cam_basis, origin + _fwd * (0.02 + i * 0.004) - _cam_basis.y * 0.15)
		cards.append(c)


# --------------------------------------------------------------------------
# Flip
# --------------------------------------------------------------------------

func _is_hit(c: Card3D) -> bool:
	return c.pulled.tier() != PulledCard.Tier.NONE


func _layout_hand(duration: float) -> void:
	for j in range(current, cards.size()):
		_move(cards[j], _hold_xform(j - current), duration)


func _present_current(auto_flip: bool) -> void:
	_layout_hand(0.22)
	var c := cards[current]
	if _is_hit(c):
		await get_tree().create_timer(0.22).timeout
		_start_tease(c)
		return
	state = State.FLIP
	if speed_toggle.button_pressed:
		_auto_run()
	elif auto_flip:
		await _flip_simple(c)


func _flip_simple(c: Card3D) -> void:
	state = State.BUSY
	var dur := 0.13 + 0.022 * current  # the pace slows towards the rare slot
	# Pull the card out of the stack first, then turn it, so it never clips.
	await _move(c, _present_xform(), 0.09, Tween.TRANS_QUAD, Tween.EASE_OUT).finished
	await c.flip_up(dur).finished
	Sfx.play("snap", 1.0 + current * 0.02, -2.0, 0.08)
	Haptics.flip()
	if c.pulled.reverse_holo:
		Sfx.play("sparkle", 1.25, -6.0)
		_burst(c.global_position - _fwd * 0.08, 16, Color(0.8, 0.9, 1.0), true, 0.9)
		_sweep(c, 0.45)
		Haptics.pulse()
	if state == State.BUSY:
		state = State.FLIP


## Toss the current card to the kept pile and move on.
func _advance() -> void:
	_toss(cards[current])
	current += 1
	if current >= cards.size():
		_show_summary()
		return
	hint.text = ""
	_present_current(true)


func _toss(c: Card3D) -> void:
	pile_count += 1
	c.set_tilt(Vector2.ZERO, false)
	c.set_glow_intensity(0.0)
	var jitter := Vector3(randf_range(-0.04, 0.04), pile_count * 0.004, randf_range(-0.04, 0.04))
	var target := _flat_on_mat(PILE_POS + jitter, randf_range(-0.35, 0.35))
	if c.move_tween and c.move_tween.is_valid():
		c.move_tween.kill()
	# Out to the side while still in front of the stack, then down to the pile.
	var side := c.transform
	side.origin = c.position - _fwd * 0.1 - _cam_basis.x * 0.8 - _cam_basis.y * 0.25
	c.move_tween = c.create_tween()
	c.move_tween.tween_property(c, "transform", side, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	c.move_tween.tween_property(c, "transform", target, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play("whoosh", 1.5, -12.0, 0.15)


## Rip-speed mode: auto-flip commons and stop on anything rare or better.
func _auto_run() -> void:
	if _auto_running:
		return
	_auto_running = true
	while is_inside_tree() and state == State.FLIP and speed_toggle.button_pressed:
		var c := cards[current]
		if not c.face_up:
			await _flip_simple(c)
		await get_tree().create_timer(0.2).timeout
		if not is_inside_tree() or state != State.FLIP or not speed_toggle.button_pressed:
			break
		_toss(cards[current])
		current += 1
		if current >= cards.size():
			_auto_running = false
			_show_summary()
			return
		_layout_hand(0.18)
		if _is_hit(cards[current]):
			_auto_running = false
			await get_tree().create_timer(0.2).timeout
			_start_tease(cards[current])
			return
	_auto_running = false


# --------------------------------------------------------------------------
# Tease and reveal
# --------------------------------------------------------------------------

func _start_tease(c: Card3D) -> void:
	state = State.BUSY
	var tier := c.pulled.tier()
	Sfx.duck_music(0.5)
	c.set_glow(TIER_GLOW.get(tier, Color.WHITE), 0.0, tier == PulledCard.Tier.HOLO)
	var tw := create_tween().set_parallel()
	tw.tween_method(c.set_glow_intensity, 0.0, TIER_GLOW_STRENGTH[tier], 0.8)
	_move(c, _present_xform(), 0.8, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	if tier >= PulledCard.Tier.HOLO:
		tw.tween_property(cam, "fov", BASE_FOV - 5.0, 1.2).set_trans(Tween.TRANS_SINE)
	if tier >= PulledCard.Tier.ULTRA:
		_set_lights(0.3, 0.9)
	Haptics.tick()
	await tw.finished
	if not is_inside_tree():
		return
	if tier >= PulledCard.Tier.ULTRA:
		_tremble_base = c.position
		_tremble = 0.004 if tier == PulledCard.Tier.ULTRA else 0.008
	hint.text = TIER_HINTS[tier] + "\nTap to reveal"
	state = State.TEASE


func _reveal(c: Card3D) -> void:
	state = State.BUSY
	hint.text = ""
	_tremble = 0.0
	var tier := c.pulled.tier()
	var game: GameInfo = CardDB.game(c.pulled.card.game_id)
	var final_god := result.god_pack and current == cards.size() - 1
	var flip_time: float = {PulledCard.Tier.RARE: 0.35, PulledCard.Tier.HOLO: 0.45, PulledCard.Tier.ULTRA: 0.6, PulledCard.Tier.SECRET: 1.6}.get(tier, 0.4)
	_hero_dist = HERO_DIST
	if tier == PulledCard.Tier.SECRET:
		Sfx.play("whoosh", 0.55)
	_move(c, _hero_xform(), flip_time, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	var tw := create_tween().set_parallel()
	tw.tween_method(c.set_glow_intensity, c.glow_intensity(), 0.0, flip_time)
	tw.tween_property(cam, "fov", BASE_FOV, flip_time)
	c.flip_up(flip_time, Tween.TRANS_SINE if tier == PulledCard.Tier.SECRET else Tween.TRANS_BACK)
	await tw.finished
	if not is_inside_tree():
		return
	_hero = c
	var front := c.global_position - _fwd * 0.12
	var sig := game.color("signature")
	match tier:
		PulledCard.Tier.RARE:
			Sfx.play("chime")
			Haptics.flip()
			_sweep(c, 0.55)
		PulledCard.Tier.HOLO:
			_flash(0.55, 0.35)
			_bloom(1.8)
			_burst(front, 60, Color(1, 1, 1), true, 1.6)
			_backdrop_in(sig, 0.7)
			Sfx.play("chord")
			Sfx.play("sparkle", 1.0, -4.0)
			Haptics.pulse()
		PulledCard.Tier.ULTRA:
			_flash(0.8, 0.45)
			_bloom(2.2)
			_burst(front, 110, Color(1.0, 0.8, 0.3), false, 2.0)
			_backdrop_in(sig, 1.0)
			_orbit()
			Sfx.play("choir")
			Sfx.play("chord", 1.0, -5.0)
			Haptics.thump()
		PulledCard.Tier.SECRET:
			_flash(1.0, 0.6)
			_bloom(2.8)
			_shockwave(front)
			_confetti(front)
			_burst(front, 150, Color(1.0, 0.5, 0.95), true, 2.4)
			_backdrop_in(sig, 1.0)
			_orbit()
			Sfx.play("shockwave")
			Sfx.play("fanfare")
			Haptics.double_thump()
	if final_god:
		Sfx.play("cheer")
		_confetti(front)
	Sfx.restore_music(2.0)
	_set_lights(1.0, 0.8)
	state = State.ADMIRE
	keep_button.show()
	hint.text = "Tilt to admire · pinch to zoom · flick up to keep"


func _keep() -> void:
	if state != State.ADMIRE:
		return
	state = State.BUSY
	keep_button.hide()
	hint.text = ""
	_backdrop_out(0.4)
	_hero = null
	_hero_dist = HERO_DIST
	var tw := create_tween()
	tw.tween_property(cam_pivot, "rotation:y", 0.0, 0.3)
	Sfx.play("sleeve")
	Haptics.tick()
	_advance()


# --------------------------------------------------------------------------
# Summary
# --------------------------------------------------------------------------

func _show_summary() -> void:
	state = State.SUMMARY
	hint.text = ""
	keep_button.hide()
	_summary = PackSummary.new()
	ui.add_child(_summary)
	_summary.show_result(result)
	_summary.binder_pressed.connect(_go_binder)
	_summary.again_pressed.connect(_enter_pick)
	_summary.shop_pressed.connect(_go_shop)
	Sfx.play("page")


func _go_shop() -> void:
	Scenes.go(get_tree(), Scenes.SHOP)


func _go_binder() -> void:
	GameState.focus_set_id = result.set_id if result else ""
	Scenes.go(get_tree(), Scenes.BINDER)


func _clear_all() -> void:
	for c in cards:
		c.queue_free()
	cards.clear()
	for p in packs:
		if p.label:
			p.label.queue_free()
		p.queue_free()
	packs.clear()
	if pack:
		pack.queue_free()
		pack = null
	if _summary:
		_summary.queue_free()
		_summary = null
	empty_panel.hide()
	keep_button.hide()
	_hero = null
	_tremble = 0.0
	current = 0
	pile_count = 0
	result = null
	cam.fov = BASE_FOV
	cam_pivot.rotation = Vector3.ZERO
	_set_backdrop_alpha(0.0)
	_set_lights(1.0, 0.0)


# --------------------------------------------------------------------------
# Effects
# --------------------------------------------------------------------------

func _flash(alpha: float, duration: float) -> void:
	flash.color = Color(1, 1, 1, alpha)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, duration).set_ease(Tween.EASE_OUT)


func _bloom(peak: float) -> void:
	env.glow_intensity = peak
	var tw := create_tween()
	tw.tween_property(env, "glow_intensity", _base["glow"], 0.9).set_ease(Tween.EASE_OUT)


func _set_lights(factor: float, duration: float) -> void:
	if duration <= 0.0:
		key_light.light_energy = _base["key"] * factor
		spot.light_energy = _base["spot"] * factor
		env.ambient_light_energy = _base["ambient"] * factor
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(key_light, "light_energy", _base["key"] * factor, duration)
	tw.tween_property(spot, "light_energy", _base["spot"] * factor, duration)
	tw.tween_property(env, "ambient_light_energy", _base["ambient"] * factor, duration)


func _backdrop_mat() -> ShaderMaterial:
	return (backdrop.mesh as QuadMesh).material as ShaderMaterial


func _set_backdrop_alpha(a: float) -> void:
	_backdrop_mat().set_shader_parameter("alpha", a)


func _backdrop_in(color: Color, alpha: float) -> void:
	var mat := _backdrop_mat()
	mat.set_shader_parameter("color_a", color)
	mat.set_shader_parameter("color_b", color.darkened(0.85))
	var tw := create_tween()
	tw.tween_method(_set_backdrop_alpha, 0.0, alpha, 0.35)


func _backdrop_out(duration: float) -> void:
	var from: float = _backdrop_mat().get_shader_parameter("alpha")
	var tw := create_tween()
	tw.tween_method(_set_backdrop_alpha, from, 0.0, duration)


func _orbit() -> void:
	cam_pivot.rotation.y = -0.45
	var tw := create_tween()
	tw.tween_property(cam_pivot, "rotation:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _sweep(c: Card3D, duration: float) -> void:
	var tw := c.create_tween()
	tw.tween_method(c.set_sweep, -0.2, 1.3, duration)
	tw.tween_callback(c.set_sweep.bind(-1.0))


func _particle_material(round_sprite: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if round_sprite:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 32
		gt.height = 32
		m.albedo_texture = gt
	return m


func _burst(pos: Vector3, amount: int, color: Color, rainbow: bool, speed: float) -> void:
	var p := CPUParticles3D.new()
	add_child(p)
	p.global_position = pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = 1.1
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = _particle_material(true)
	p.mesh = q
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -1.0, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	if rainbow:
		p.color = Color.from_hsv(randf(), 0.6, 1.0)
		p.hue_variation_min = -1.0
		p.hue_variation_max = 1.0
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.6).timeout.connect(p.queue_free)


func _confetti(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	add_child(p)
	p.global_position = pos + _cam_basis.y * 0.3
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 140
	p.lifetime = 2.4
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.03)
	var m := _particle_material(false)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -3.0, 0)
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.particle_flag_rotate_y = true
	p.color = Color.from_hsv(0.0, 0.55, 1.0)
	p.hue_variation_min = -1.0
	p.hue_variation_max = 1.0
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.6).timeout.connect(p.queue_free)


func _shockwave(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.8, 2.8)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/shockwave.gdshader")
	q.material = mat
	ring.mesh = q
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_transform = Transform3D(_cam_basis, pos)
	var tw := ring.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)


# --------------------------------------------------------------------------
# Per-frame and input
# --------------------------------------------------------------------------

func _process(delta: float) -> void:
	var t := tilt.update(delta, get_viewport())
	if pack and is_instance_valid(pack):
		pack.set_tilt(t)
	for p in packs:
		p.set_tilt(t * 0.5)
	if _hero and state == State.ADMIRE:
		_hero.set_tilt(t)
		_hero.position = _hero.position.lerp(_hero_pos(), 1.0 - exp(-delta * 10.0))
	elif current < cards.size() and state in [State.FLIP, State.TEASE, State.BUSY]:
		var c := cards[current]
		c.set_tilt(t * (0.6 if c.face_up else 0.25))
		if _tremble > 0.0 and state == State.TEASE:
			c.position = _tremble_base + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _tremble


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			_pinch_dist_start = (pts[0] as Vector2).distance_to(pts[1])
			_pinch_hero_start = _hero_dist
			tilt.dragging = false
		return
	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2 and state == State.ADMIRE and _pinch_dist_start > 0.0:
			var pts: Array = _touches.values()
			var d := (pts[0] as Vector2).distance_to(pts[1])
			_hero_dist = clampf(_pinch_hero_start * _pinch_dist_start / maxf(d, 1.0), MIN_HERO_DIST, HERO_DIST)
		return
	if event is InputEventMagnifyGesture and state == State.ADMIRE:
		_hero_dist = clampf(_hero_dist / event.factor, MIN_HERO_DIST, HERO_DIST)
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_on_press(event.position)
				else:
					_on_release(event.position)
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed and state == State.ADMIRE:
					_hero_dist = clampf(_hero_dist - 0.06, MIN_HERO_DIST, HERO_DIST)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed and state == State.ADMIRE:
					_hero_dist = clampf(_hero_dist + 0.06, MIN_HERO_DIST, HERO_DIST)
	elif event is InputEventMouseMotion and _pressing:
		_on_drag(event.position)


func _on_press(pos: Vector2) -> void:
	_pressing = true
	_press_pos = pos
	_press_time = Time.get_ticks_msec()
	if state == State.TEAR and pack:
		_tear_active = _tear_zone().has_point(pos)
		_tear_base = _tear_progress
		_tear_last_cm = 0
		if not _tear_active:
			hint.text = "Swipe along the crimped top edge"
	elif state in [State.ADMIRE, State.FLIP, State.TEASE]:
		tilt.dragging = true
		tilt.drag = Vector2.ZERO


func _on_drag(pos: Vector2) -> void:
	if state == State.TEAR:
		_tear_drag(pos)
	elif tilt.dragging and _touches.size() < 2:
		var w := get_viewport().get_visible_rect().size.x
		tilt.drag = ((pos - _press_pos) / (w * 0.35)).clamp(Vector2(-1.2, -1.2), Vector2(1.2, 1.2))


func _on_release(pos: Vector2) -> void:
	_pressing = false
	tilt.dragging = false
	var d := pos - _press_pos
	var ms := Time.get_ticks_msec() - _press_time
	if state == State.TEAR:
		_tear_active = false
		return
	if d.length() < TAP_MAX_PX and ms < TAP_MAX_MS:
		_on_tap(pos)
	elif -d.y > FLICK_MIN_PX and ms < 600:
		if state == State.ADMIRE:
			_keep()
		elif state == State.FLIP and not _auto_running and cards[current].face_up:
			_advance()


func _on_tap(pos: Vector2) -> void:
	match state:
		State.PICK:
			_pick_at(pos)
		State.FLIP:
			if _auto_running:
				return
			var c := cards[current]
			if not c.face_up:
				_flip_simple(c)
			else:
				_advance()
		State.TEASE:
			_reveal(cards[current])


func _on_speed_toggled(on: bool) -> void:
	GameState.set_setting("rip_speed", on)
	if on and state == State.FLIP:
		_auto_run()
