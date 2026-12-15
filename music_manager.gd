extends Node

const SILENT_DB := -60.0

var player_a: AudioStreamPlayer
var player_b: AudioStreamPlayer
var active: AudioStreamPlayer
var current_stream: AudioStream
var scene_stream: AudioStream       # the music of the current scene (comes back after a temporary track)
var scene_volume_db := 0.0
var saved_position := 0.0           # where the scene track was interrupted
var fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the music keeps playing in the pause menu
	player_a = _make_player()
	player_b = _make_player()
	active = player_a


func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Music" if AudioServer.get_bus_index("Music") != -1 else &"Master"
	p.volume_db = SILENT_DB
	add_child(p)
	return p


# Music of a scene, or a new "background" for the rest of the level (e.g. the victory music)
func play_scene_music(stream: AudioStream, fade_time: float = 1.0, volume_db: float = 0.0) -> void:
	scene_stream = stream
	scene_volume_db = volume_db
	saved_position = 0.0
	_crossfade(stream, fade_time, volume_db, 0.0)


# Temporary music (boss fight, secret room): restore_scene_music() brings the scene track back
func play_temporary(stream: AudioStream, fade_time: float = 0.6, volume_db: float = 0.0) -> void:
	if current_stream == scene_stream and active.playing:
		saved_position = active.get_playback_position()   # remember where the scene track was
	_crossfade(stream, fade_time, volume_db, 0.0)


func restore_scene_music(fade_time: float = 1.5) -> void:
	var start := saved_position
	saved_position = 0.0
	_crossfade(scene_stream, fade_time, scene_volume_db, start)


func stop(fade_time: float = 1.0) -> void:
	scene_stream = null
	saved_position = 0.0
	_crossfade(null, fade_time, 0.0, 0.0)


func _crossfade(stream: AudioStream, fade_time: float, volume_db: float, start_position: float) -> void:
	if stream == current_stream:
		return
	current_stream = stream

	if fade_tween != null:
		fade_tween.kill()
	var old := active
	var fresh := player_b if active == player_a else player_a
	fresh.stop()   # a player left over from an interrupted fade

	fade_tween = create_tween().set_parallel(true)
	if old.playing:
		fade_tween.tween_property(old, "volume_db", SILENT_DB, fade_time)
	if stream != null:
		_enable_loop(stream)
		fresh.stream = stream
		fresh.volume_db = SILENT_DB
		fresh.play(start_position)
		fade_tween.tween_property(fresh, "volume_db", volume_db, fade_time)
		active = fresh
	fade_tween.chain().tween_callback(old.stop)


func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
