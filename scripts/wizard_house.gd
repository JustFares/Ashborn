extends Node2D

func _ready() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		push_error("Player not found in group 'player'.")
		return

	player.global_position = $EntranceSpawn.global_position

	var camera: Camera2D = player.get_node("Camera2D")

	var rect: Rect2 = $Background.get_rect()
	var origin: Vector2 = $Background.global_position + rect.position * $Background.global_scale
	var size: Vector2 = rect.size * $Background.global_scale




	var screen: Vector2 = get_viewport_rect().size
	var z: float = min(screen.x / size.x, screen.y / size.y)
	camera.zoom = Vector2(z, z)

	camera.top_level = true
	camera.global_position = origin + size / 2.0

	RenderingServer.set_default_clear_color(Color("#1a1410"))
