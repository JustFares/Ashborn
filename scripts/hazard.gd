extends Area2D

@export var damage: int = 1
@export var damage_from_frame: int = 1     # first frame of the animation that hurts
@export var damage_to_frame: int = 999     # last frame that hurts
@export var animation_name: StringName = &"default"

var move_velocity: Vector2 = Vector2.ZERO
var already_hit: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("boss_projectile")
	body_entered.connect(_on_body_entered)
	sprite.frame_changed.connect(_update_damage)
	sprite.animation_finished.connect(queue_free)
	sprite.play(animation_name)
	_update_damage()


# Used by the waves: moves the hazard and stretches its animation so it lasts `lifetime` seconds
func launch(velocity: Vector2, lifetime: float) -> void:
	move_velocity = velocity
	if lifetime > 0.0:
		var frames := sprite.sprite_frames
		var natural := frames.get_frame_count(animation_name) / frames.get_animation_speed(animation_name)
		sprite.speed_scale = natural / lifetime


func _physics_process(delta: float) -> void:
	global_position += move_velocity * delta


# The hitbox is only active during the frames where the effect is really visible
func _update_damage() -> void:
	var active := sprite.frame >= damage_from_frame and sprite.frame <= damage_to_frame
	shape.set_deferred("disabled", not active)


func _on_body_entered(body: Node2D) -> void:
	if already_hit or not body.is_in_group("player") or not body.has_method("take_damage"):
		return
	already_hit = true   # one hit per effect, whatever happens
	body.take_damage(damage)
