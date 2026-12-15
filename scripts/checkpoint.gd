extends AnimatedSprite2D

@export var checkpoint_order: int = 0


func _ready() -> void:
	_update_animation()


func _on_area_2d_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	var checkpoint_position = $Marker2D.global_position
	var changed := false

	# If this checkpoint is further along than the one already reached
	if checkpoint_order > GameData.current_checkpoint_order:
		GameData.current_checkpoint_order = checkpoint_order
		GameData.checkpoint_pos = checkpoint_position
		GameData.checkpoint_scene = get_tree().current_scene.scene_file_path
		changed = true

	# Visual activation only the first time
	if checkpoint_position not in GameData.activated_checkpoints:
		GameData.activated_checkpoints.append(checkpoint_position)
		play("activate")
		changed = true

	if changed:
		GameData.save_game()


func _update_animation() -> void:
	var checkpoint_position = $Marker2D.global_position

	if checkpoint_position in GameData.activated_checkpoints:
		play("up")
	else:
		play("down")
