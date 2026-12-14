class_name CardThumb
extends TextureRect
## A card face in 2D with its real foil shader: used in binder pockets, the
## pull summary and the inspect view. Foil gently sways on its own, and
## follows the finger or mouse while held.

const SHADER := preload("res://shaders/card_face_2d.gdshader")
const ASPECT := 716.0 / 512.0

var card: CardData
var reverse_holo := false
var sway := true
var manual_tilt := Vector2.ZERO
var use_manual_tilt := false
var _mat := ShaderMaterial.new()
var _phase := randf() * TAU
var _sweep_tween: Tween


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mat.shader = SHADER
	material = _mat
	mouse_filter = Control.MOUSE_FILTER_PASS


## Sets the card and fills in its face as soon as it has been rendered.
func show_card(p_card: CardData, p_reverse := false) -> void:
	card = p_card
	reverse_holo = p_reverse
	var cached := CardFaces.cached_face(card)
	if not cached.is_empty():
		_apply(cached)
	else:
		var tex: Dictionary = await CardFaces.face(card)
		if is_instance_valid(self) and card == p_card:
			_apply(tex)


func _apply(tex: Dictionary) -> void:
	texture = tex.get("face")
	CardLayout.apply_to_material(_mat, card, reverse_holo, tex)


func set_brightness(v: float) -> void:
	_mat.set_shader_parameter("brightness", v)


func set_desaturate(v: float) -> void:
	_mat.set_shader_parameter("desaturate", v)


## The shine pass that runs across a card on a page completion or rare reveal.
func shimmer(delay := 0.0, duration := 0.7) -> void:
	if _sweep_tween:
		_sweep_tween.kill()
	_sweep_tween = create_tween()
	_sweep_tween.tween_interval(delay)
	_sweep_tween.tween_method(func(v: float) -> void: _mat.set_shader_parameter("sweep", v), -0.2, 1.3, duration)
	_sweep_tween.tween_callback(func() -> void: _mat.set_shader_parameter("sweep", -1.0))


func _process(_delta: float) -> void:
	if card == null:
		return
	var t := Vector2.ZERO
	if use_manual_tilt:
		t = manual_tilt
	elif sway:
		var s := Time.get_ticks_msec() / 1000.0
		t = Vector2(sin(s * 0.7 + _phase), cos(s * 0.53 + _phase)) * 0.45
	_mat.set_shader_parameter("tilt", t)
