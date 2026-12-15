extends Area2D

@export var instant_death: bool = false
@export var damage: int = 1
var player_died = false

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		if instant_death:
			body.die()
		else:
			body.take_damage(damage)
