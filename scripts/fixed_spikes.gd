extends Node2D

@export_enum("six_spikes", "four_spikes") var spikes: String = "six_spikes"

@export var damage: int = 1
@export var first_frame: int = 4          # blinking frames (same layout in both animations)
@export var last_frame: int = 9           # -1 = use the last frame of the animation
@export var frames_per_second: float = 6.0
@export var random_start: bool = true     # avoids several traps blinking in sync

@export_group("Hitbox")
@export var auto_width: bool = true       # hitbox width follows the sprite width
@export var width_margin: float = 1.0     # pixels removed on each side when auto_width is on
@export var danger_size: Vector2 = Vector2(30, 8)   # x is ignored when auto_width is on
@export var danger_offset: Vector2 = Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hazard: Area2D = $Hazard
@onready var shape: CollisionShape2D = $Hazard/CollisionShape2D

var timer := 0.0
var real_last_frame := 0

func _ready() -> void:
	if not sprite.sprite_frames.has_animation(spikes):
		push_warning("FixedSpikes: animation '" + spikes + "' not found in SpriteFrames")
		return

	sprite.animation = spikes
	sprite.stop()

	var frame_count := sprite.sprite_frames.get_frame_count(spikes)
	real_last_frame = frame_count - 1 if last_frame < 0 else min(last_frame, frame_count - 1)
	sprite.frame = min(first_frame, real_last_frame)

	# Hitbox: width taken from the texture of the chosen animation
	var size := danger_size
	if auto_width:
		var tex := sprite.sprite_frames.get_frame_texture(spikes, sprite.frame)
		if tex != null:
			size.x = tex.get_width() - width_margin * 2.0

	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = danger_offset

	if random_start:
		timer = randf() * float(real_last_frame - first_frame + 1) / frames_per_second

func _process(delta: float) -> void:
	if not sprite.sprite_frames.has_animation(spikes):
		return
	timer += delta
	var count := real_last_frame - first_frame + 1
	sprite.frame = first_frame + int(timer * frames_per_second) % count

func _physics_process(_delta: float) -> void:
	for body in hazard.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_damage(damage)
