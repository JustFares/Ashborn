extends Area2D

signal collected

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Small floating animation
	var tween := create_tween().set_loops()
	tween.tween_property(sprite, "position:y", -4.0, 0.7)
	tween.tween_property(sprite, "position:y", 4.0, 0.7)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameData.dragon_trophy_collected = true
		collected.emit()
		queue_free()
