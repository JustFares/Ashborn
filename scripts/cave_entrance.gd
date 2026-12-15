extends Area2D

@export_file("*.tscn") var target_scene: String
@export var completes_objective: int = -1   # on the castle door: 5 ("Reach the enemy castle")
@onready var prompt: CanvasItem = $InteractPrompt

var player_inside := false

func _ready() -> void:
	prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		prompt.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		prompt.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if player_inside and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		enter()

func enter() -> void:
	if target_scene.is_empty():
		push_error("No target scene assigned to this door.")
		return
	if completes_objective >= 0:
		GameData.complete_objective(completes_objective)
	get_tree().change_scene_to_file.call_deferred(target_scene)
