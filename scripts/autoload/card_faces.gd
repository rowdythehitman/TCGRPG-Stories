extends Node
## Renders card faces, card backs and pack wrappers into textures, once, and
## caches them. Autoloaded as `CardFaces`.
##
## Each face is laid out as 2D controls in an off-screen SubViewport, drawn for
## a single frame, read back into an ImageTexture with mipmaps, and the
## viewport is freed. All getters are coroutines: `var tex = await CardFaces.face(card)`.

signal _built(key: String)

const MASK_SCALE := 0.5
const CACHE_LIMIT := 72
## Faces rendered at the same time; keeps memory flat on phones.
const MAX_CONCURRENT := 12

var _cache := {}             # key -> Variant (Dictionary for faces, Texture2D otherwise)
var _lru: Array[String] = []
var _pending := {}
var _headless := false
var _active := 0


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"


## {"face": Texture2D, "mask": Texture2D} for a card.
func face(card: CardData) -> Dictionary:
	var key := "face:" + card.id
	if await _wait_cached(key):
		return _cache[key]
	_pending[key] = true
	while _active >= MAX_CONCURRENT:
		await _built
	_active += 1
	var face_vp := _viewport(CardLayout.FACE_SIZE)
	var view := CardFaceView.new()
	face_vp.add_child(view)
	view.setup(card)

	var mask_size := Vector2i(Vector2(CardLayout.FACE_SIZE) * MASK_SCALE)
	var mask_vp := _viewport(mask_size)
	var mask_root := Control.new()
	mask_root.size = Vector2(CardLayout.FACE_SIZE)
	mask_root.scale = Vector2(MASK_SCALE, MASK_SCALE)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = mask_root.size
	mask_root.add_child(black)
	var subject := CardFaceView.make_art(card, true)
	var r := CardLayout.art_rect(card)
	subject.position = r.position
	subject.size = r.size
	mask_root.add_child(subject)
	mask_vp.add_child(mask_root)

	await _render()
	var result := {"face": _grab(face_vp, true, Color(0.5, 0.45, 0.4)), "mask": _grab(mask_vp, false, Color.BLACK)}
	face_vp.queue_free()
	mask_vp.queue_free()
	_active -= 1
	_store(key, result)
	return result


func back(game_id: String) -> Texture2D:
	var key := "back:" + game_id
	if await _wait_cached(key):
		return _cache[key]
	_pending[key] = true
	var vp := _viewport(CardLayout.FACE_SIZE)
	var view := CardBackView.new()
	vp.add_child(view)
	view.setup(CardDB.game(game_id))
	await _render()
	var tex := _grab(vp, true, Color(0.2, 0.15, 0.3))
	vp.queue_free()
	_store(key, tex, false)
	return tex


func pack_art(set_id: String, god: bool) -> Texture2D:
	var key := "pack:%s:%s" % [set_id, god]
	if await _wait_cached(key):
		return _cache[key]
	_pending[key] = true
	var vp := _viewport(PackArtView.SIZE)
	var view := PackArtView.new()
	vp.add_child(view)
	view.setup(CardDB.get_set(set_id), god)
	await _render()
	var tex := _grab(vp, true, Color(0.3, 0.2, 0.5))
	vp.queue_free()
	_store(key, tex, false)
	return tex


## Builds several faces at once (they share the same frame), then returns.
func prepare_faces(cards: Array) -> void:
	for c: CardData in cards:
		face(c)  # start without awaiting; they render together
	for c: CardData in cards:
		var key := "face:" + c.id
		while not _cache.has(key):
			await _built


func cached_face(card: CardData) -> Dictionary:
	return _cache.get("face:" + card.id, {})


func _wait_cached(key: String) -> bool:
	if _cache.has(key):
		_touch(key)
		return true
	if _pending.has(key):
		while not _cache.has(key):
			await _built
		return true
	return false


func _viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp


func _render() -> void:
	if _headless:
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _grab(vp: SubViewport, mipmaps: bool, fallback: Color) -> Texture2D:
	var img: Image = null
	if not _headless:
		img = vp.get_texture().get_image()
	if img == null or img.is_empty():
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(fallback)
	if mipmaps:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _store(key: String, value: Variant, evictable := true) -> void:
	_cache[key] = value
	_pending.erase(key)
	if evictable:
		_lru.append(key)
		while _lru.size() > CACHE_LIMIT:
			_cache.erase(_lru.pop_front())
	_built.emit(key)


func _touch(key: String) -> void:
	var i := _lru.find(key)
	if i >= 0:
		_lru.remove_at(i)
		_lru.append(key)
