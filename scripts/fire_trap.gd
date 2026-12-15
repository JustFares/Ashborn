extends Node2D

@export var damage: int = 1
@export var start_delay: float = 0.0       # offset between several traps
@export var pause_between: float = 1.0     # wait between two cycles
@export var first_danger_frame: int = 4    # frame 5 in your counting
@export var danger_heights: Array[int] = [12, 28, 44, 56, 56]  # frames 5 to 9
@export var danger_width: float = 20.0
@export var sprite_height: float = 64.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hazard: Area2D = $Hazard
@onready var shape: CollisionShape2D = $Hazard/CollisionShape2D

func _ready() -> void:
	shape.shape = RectangleShape2D.new()
	hazard.monitoring = false
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)
	await get_tree().create_timer(start_delay).timeout
	sprite.play()

func _on_frame_changed() -> void:
	var i := sprite.frame - first_danger_frame
	if i >= 0 and i < danger_heights.size():
		var h: float = danger_heights[i]
		(shape.shape as RectangleShape2D).size = Vector2(danger_width, h)
		# Anchor the hitbox to the bottom of the sprite so it grows upward
		shape.position.y = sprite_height / 2.0 - h / 2.0
		hazard.monitoring = true
	else:
		hazard.monitoring = false

func _on_animation_finished() -> void:
	hazard.monitoring = false
	await get_tree().create_timer(pause_between).timeout
	sprite.stop()
	sprite.frame = 0
	sprite.play()

func _physics_process(_delta: float) -> void:
	if not hazard.monitoring:
		return
	for body in hazard.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_damage(damage)
