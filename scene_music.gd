extends Node

@export var stream: AudioStream
@export var fade_time: float = 1.0
@export var volume_db: float = 0.0            # lower it (e.g. -6) if this track is too loud
@export var stop_music_here: bool = false     # true = silence in this scene


func _ready() -> void:
	if stop_music_here:
		MusicManager.stop(fade_time)
	elif stream != null:
		MusicManager.play_scene_music(stream, fade_time, volume_db)
