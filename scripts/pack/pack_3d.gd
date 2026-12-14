class_name Pack3D
extends Node3D
## A sealed booster: a pillowed foil body plus a tear strip along the top crimp.

const SHADER := preload("res://shaders/pack_wrapper.gdshader")
const SIZE := Vector2(0.72, 1.18)
## Fraction of the pack's height that tears off.
const STRIP := 0.09

var set_info: SetInfo
var god := false
var body := MeshInstance3D.new()
var strip := MeshInstance3D.new()
var body_mat := ShaderMaterial.new()
var strip_mat := ShaderMaterial.new()
var label: Label3D


func _init() -> void:
	var bh := SIZE.y * (1.0 - STRIP)
	var sh := SIZE.y * STRIP
	var bq := QuadMesh.new()
	bq.size = Vector2(SIZE.x, bh)
	bq.subdivide_width = 10
	bq.subdivide_depth = 14
	body.mesh = bq
	body.position.y = -sh * 0.5
	var sq := QuadMesh.new()
	sq.size = Vector2(SIZE.x, sh)
	sq.subdivide_width = 40
	sq.subdivide_depth = 2
	strip.mesh = sq
	strip.position.y = SIZE.y * 0.5 - sh * 0.5
	for pair in [[body, body_mat, STRIP, 1.0, false], [strip, strip_mat, 0.0, STRIP, true]]:
		var mi: MeshInstance3D = pair[0]
		var mat: ShaderMaterial = pair[1]
		mat.shader = SHADER
		mat.set_shader_parameter("uv_y_start", pair[2])
		mat.set_shader_parameter("uv_y_end", pair[3])
		mat.set_shader_parameter("is_strip", pair[4])
		mat.set_shader_parameter("size", SIZE)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func setup(p_set: SetInfo, art: Texture2D, p_god := false) -> void:
	set_info = p_set
	god = p_god
	set_art(art)


func set_art(art: Texture2D) -> void:
	body_mat.set_shader_parameter("art_tex", art)
	strip_mat.set_shader_parameter("art_tex", art)


func set_tilt(t: Vector2) -> void:
	body_mat.set_shader_parameter("tilt", t)
	strip_mat.set_shader_parameter("tilt", t)


func set_tear(progress: float, direction: float) -> void:
	strip_mat.set_shader_parameter("tear", progress)
	strip_mat.set_shader_parameter("tear_dir", direction)


func set_glow(color: Color, amount: float) -> void:
	var c := Vector4(color.r, color.g, color.b, amount)
	body_mat.set_shader_parameter("glow_color", c)
	strip_mat.set_shader_parameter("glow_color", c)


func set_fade(v: float) -> void:
	body_mat.set_shader_parameter("fade", v)
	strip_mat.set_shader_parameter("fade", v)


## Screen-space outline of the whole pack, or of just its tear strip.
func screen_polygon(cam: Camera3D, strip_only := false) -> PackedVector2Array:
	var hw := SIZE.x * 0.5
	var top := SIZE.y * 0.5
	var bottom := top - SIZE.y * STRIP if strip_only else -top
	var pts := PackedVector2Array()
	for p in [Vector3(-hw, top, 0), Vector3(hw, top, 0), Vector3(hw, bottom, 0), Vector3(-hw, bottom, 0)]:
		pts.append(cam.unproject_position(global_transform * p))
	return pts
