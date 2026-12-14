class_name TiltInput
extends RefCounted
## Turns the phone's gravity sensor (or a touch drag, or the mouse on PC) into
## a smooth -1..1 tilt for the foil shaders.
##
## The gravity reading is high-passed against a slowly drifting baseline, so
## however the player holds the phone, that becomes "flat" and only movement
## from it plays the foil.

const SENSOR_GAIN := 2.6
const BASELINE_FOLLOW := 0.7
const SMOOTHING := 12.0

## Set by the scene while a finger drags on a card, roughly -1..1.
var drag := Vector2.ZERO
var dragging := false
var gyro_available := false

var _baseline := Vector3.ZERO
var _value := Vector2.ZERO


func update(delta: float, viewport: Viewport) -> Vector2:
	var target := Vector2.ZERO
	var g := Input.get_gravity()
	if g.length() > 0.5:
		gyro_available = true
		if _baseline == Vector3.ZERO:
			_baseline = g
		_baseline = _baseline.lerp(g, clampf(delta * BASELINE_FOLLOW, 0.0, 1.0))
		var d := (g - _baseline) / 9.81
		target = Vector2(clampf(d.x * SENSOR_GAIN, -1.0, 1.0), clampf(-d.y * SENSOR_GAIN, -1.0, 1.0))
	elif not DisplayServer.is_touchscreen_available() and viewport:
		# PC: the mouse stands in for the gyro.
		var rect := viewport.get_visible_rect()
		var m := (viewport.get_mouse_position() - rect.size * 0.5) / (rect.size * 0.5)
		target = m.clamp(Vector2(-1, -1), Vector2(1, 1)) * 0.8
	if dragging:
		target = (target + drag).clamp(Vector2(-1.2, -1.2), Vector2(1.2, 1.2))
	else:
		drag = drag.lerp(Vector2.ZERO, clampf(delta * 6.0, 0.0, 1.0))
		target += drag
	_value = _value.lerp(target, 1.0 - exp(-delta * SMOOTHING))
	return _value


func value() -> Vector2:
	return _value
