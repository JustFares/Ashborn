extends Area2D

@export_file("*.tscn") var target_scene: String
@export var save_return_position: bool = false
@export var return_to_previous_scene: bool = false

var player_inside: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false

func _unhandled_input(event: InputEvent) -> void:
	if player_inside and event.is_action_pressed("interact"):
		var destination := target_scene
		# Exit door of the house: go back to the level we came from
		if return_to_previous_scene and not GameData.return_scene.is_empty():
			destination = GameData.return_scene

		if destination.is_empty():
			push_error("No target scene assigned to this door.")
			return

		if save_return_position:
			GameData.return_position = global_position
			GameData.return_scene = get_tree().current_scene.scene_file_path
			GameData.returning_from_house = true

		get_tree().change_scene_to_file(destination)
