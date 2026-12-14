extends Node
## Haptic patterns for the rip. Autoloaded as `Haptics`.
## Uses Input.vibrate_handheld, so it only does something on phones.

var enabled := true


func _can() -> bool:
	return enabled and OS.has_feature("mobile")


## Tear tick, once per centimetre of swipe.
func tick() -> void:
	if _can():
		Input.vibrate_handheld(8, 0.25)


## A card flip snapping over.
func flip() -> void:
	if _can():
		Input.vibrate_handheld(14, 0.4)


## Holo reveal pulse.
func pulse() -> void:
	if _can():
		Input.vibrate_handheld(45, 0.7)


## Heavy hit thump for big reveals.
func thump() -> void:
	if _can():
		Input.vibrate_handheld(140, 1.0)


## A double pulse, for the secret-rare shockwave.
func double_thump() -> void:
	if not _can():
		return
	Input.vibrate_handheld(90, 1.0)
	await get_tree().create_timer(0.16).timeout
	Input.vibrate_handheld(160, 1.0)
