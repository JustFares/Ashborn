extends Area2D

@export var stream: AudioStream
@export var fade_time: float = 1.0
@export var volume_db: float = 0.0     # songs are often louder than the game music: try -6

var inside := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # the player is on physics layer 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if inside or not body.is_in_group("player"):
		return
	inside = true
	if stream != null:
		MusicManager.play_temporary(stream, fade_time, volume_db)


func _on_body_exited(body: Node2D) -> void:
	if not inside or not body.is_in_group("player"):
		return
	inside = false
	MusicManager.restore_scene_music(fade_time)
