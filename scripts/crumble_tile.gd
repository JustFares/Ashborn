extends StaticBody2D

@export var tile_size: Vector2 = Vector2(16, 16)
@export var crumble_delay: float = 0.25   # time between the first step and the fall
@export var shake_amount: float = 1.0
@export var respawn_time: float = 0.0     # 0 = comes back only when the player dies
@export var reveal_group: StringName = &"secret_cover"
@export var debug_print: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var sensor: Area2D = $StepSensor
@onready var sensor_shape: CollisionShape2D = $StepSensor/CollisionShape2D

var triggered := false
var sprite_base: Vector2
var run_id := 0                 # incremented on reset: cancels any running timer

func _ready() -> void:
	add_to_group("stalactite")   # reloaded when the player respawns
	sprite_base = sprite.position

	var b := RectangleShape2D.new()
	b.size = tile_size
	body_shape.shape = b

	# Thin sensor just above the top surface: it detects the player's feet
	var s := RectangleShape2D.new()
	s.size = Vector2(tile_size.x - 2.0, 4.0)
	sensor_shape.shape = s
	sensor_shape.position = Vector2(0, -tile_size.y / 2.0 - 1.0)

	sensor.body_entered.connect(_on_sensor_body_entered)

func _on_sensor_body_entered(body: Node2D) -> void:
	if debug_print:
		print("sensor entered: ", body.name, " groups: ", body.get_groups())
	if triggered or not body.is_in_group("player"):
		return
	triggered = true
	crumble()

func crumble() -> void:
	var id := run_id

	# Shake, then disappear
	var t := 0.0
	while t < crumble_delay:
		sprite.position = sprite_base + Vector2(randf_range(-shake_amount, shake_amount), 0)
		await get_tree().process_frame
		if id != run_id:
			return
		t += get_process_delta_time()
	sprite.position = sprite_base
	sprite.visible = false
	body_shape.set_deferred("disabled", true)

	# The hidden pit shows itself
	get_tree().call_group(reveal_group, "reveal")

	if respawn_time > 0.0:
		await get_tree().create_timer(respawn_time).timeout
		if id != run_id:
			return
		reset()

# Called when the player respawns: puts the block back
func reset() -> void:
	run_id += 1
	sprite.position = sprite_base
	sprite.visible = true
	body_shape.set_deferred("disabled", false)
	triggered = false
