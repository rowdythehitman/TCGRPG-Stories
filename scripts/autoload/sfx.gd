extends Node
## Sound effects and the adaptive music bed. Autoloaded as `Sfx`.
## Placeholder sounds live in res://audio/sfx/ (see tools/generate_placeholder_audio.py).

const SFX_DIR := "res://audio/sfx/"
const NAMES := [
	"crinkle", "rip", "snap", "tick", "whoosh", "sleeve", "page", "chime", "sparkle",
	"chord", "choir", "fanfare", "thump", "shockwave", "till", "bell", "cheer",
]
const VOICES := 10
const MUSIC_DB := -10.0

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_tween: Tween
var music_enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path: String = SFX_DIR + n + ".wav"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	var bed_path := SFX_DIR + "music_bed.wav"
	if ResourceLoader.exists(bed_path):
		var bed: AudioStreamWAV = load(bed_path)
		bed.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bed.loop_begin = 0
		bed.loop_end = int(bed.get_length() * bed.mix_rate)
		_music.stream = bed


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.pitch_scale = maxf(0.05, pitch + randf_range(-pitch_jitter, pitch_jitter))
	p.volume_db = volume_db
	p.play()


func start_music() -> void:
	if _music == null:
		return
	if music_enabled and _music.stream and not _music.playing:
		_music.volume_db = -40.0
		_music.play()
		_fade_music(MUSIC_DB, 1.5)


## Drop the music out for a tease.
func duck_music(seconds: float = 0.4) -> void:
	_fade_music(-60.0, seconds)


## Bring the music back after a reveal.
func restore_music(seconds: float = 1.2) -> void:
	_fade_music(MUSIC_DB, seconds)


func set_music_enabled(on: bool) -> void:
	music_enabled = on
	if _music == null:
		return
	if on:
		start_music()
	else:
		_music.stop()


func _fade_music(db: float, seconds: float) -> void:
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", db, seconds)
