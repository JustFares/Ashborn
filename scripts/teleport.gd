extends Area2D

@onready var player: CharacterBody2D = $"../Player"

@export var pos = Vector2(0,0)



func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		body.position = pos
