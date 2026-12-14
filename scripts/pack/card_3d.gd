class_name Card3D
extends Node3D
## A two-sided card in the pack opening: foil-shaded face, printed back and a
## glow quad behind it for the tease. Node layout:
##   Card3D (position, faces the camera)
##     Tilter (gyro / drag tilt)
##       Glow
##       Flipper (rotation.y = PI while face down)
##         Front, Back

const FACE_SHADER := preload("res://shaders/card_face.gdshader")
const BACK_SHADER := preload("res://shaders/card_back.gdshader")
const GLOW_SHADER := preload("res://shaders/glow_quad.gdshader")
const MAX_TILT_RAD := 0.32

var pulled: PulledCard
var face_up := false
## The tween moving this card, if any (see pack_opening.gd `_move`).
var move_tween: Tween
var tilter := Node3D.new()
var flipper := Node3D.new()
var front := MeshInstance3D.new()
var back := MeshInstance3D.new()
var glow := MeshInstance3D.new()
var face_mat := ShaderMaterial.new()
var back_mat := ShaderMaterial.new()
var glow_mat := ShaderMaterial.new()


func _init() -> void:
	add_child(tilter)
	tilter.add_child(glow)
	tilter.add_child(flipper)
	flipper.add_child(front)
	flipper.add_child(back)

	var quad := QuadMesh.new()
	quad.size = CardLayout.CARD_SIZE_3D
	front.mesh = quad
	back.mesh = quad
	front.position.z = 0.001
	back.position.z = -0.001
	back.rotation.y = PI
	face_mat.shader = FACE_SHADER
	back_mat.shader = BACK_SHADER
	front.material_override = face_mat
	back.material_override = back_mat
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var gq := QuadMesh.new()
	var margin := 0.32
	gq.size = CardLayout.CARD_SIZE_3D + Vector2(margin, margin)
	glow.mesh = gq
	glow.position.z = -0.01
	glow_mat.shader = GLOW_SHADER
	glow_mat.set_shader_parameter("inner", CardLayout.CARD_SIZE_3D / gq.size)
	glow_mat.set_shader_parameter("intensity", 0.0)
	glow.material_override = glow_mat
	glow.visible = false
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	flipper.rotation.y = PI


func setup(p: PulledCard, textures: Dictionary, back_tex: Texture2D) -> void:
	pulled = p
	CardLayout.apply_to_material(face_mat, p.card, p.reverse_holo, textures)
	back_mat.set_shader_parameter("back_tex", back_tex)


func set_tilt(t: Vector2, physical := true) -> void:
	face_mat.set_shader_parameter("tilt", t)
	back_mat.set_shader_parameter("tilt", t)
	if physical:
		tilter.rotation = Vector3(-t.y * MAX_TILT_RAD, t.x * MAX_TILT_RAD, 0.0)
	else:
		tilter.rotation = Vector3.ZERO


func set_sweep(v: float) -> void:
	face_mat.set_shader_parameter("sweep", v)


func set_glow(color: Color, intensity: float, rainbow := false) -> void:
	glow.visible = intensity > 0.001
	glow_mat.set_shader_parameter("color", color)
	glow_mat.set_shader_parameter("intensity", intensity)
	glow_mat.set_shader_parameter("rainbow", rainbow)


func glow_intensity() -> float:
	return glow_mat.get_shader_parameter("intensity")


func set_glow_intensity(v: float) -> void:
	glow.visible = v > 0.001
	glow_mat.set_shader_parameter("intensity", v)


## Flips the card face up. Returns the tween so callers can await it.
func flip_up(duration: float, trans := Tween.TRANS_BACK) -> Tween:
	face_up = true
	var tw := create_tween()
	tw.tween_property(flipper, "rotation:y", 0.0, duration).set_trans(trans).set_ease(Tween.EASE_OUT)
	return tw
