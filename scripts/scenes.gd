class_name Scenes
extends RefCounted
## Scene paths in one place.

const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const SHOP := "res://scenes/shop/shop.tscn"
const PACK_OPENING := "res://scenes/pack_opening/pack_opening.tscn"
const BINDER := "res://scenes/binder/binder.tscn"


static func go(tree: SceneTree, path: String) -> void:
	tree.change_scene_to_file(path)
