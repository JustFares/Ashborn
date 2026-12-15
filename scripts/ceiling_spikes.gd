extends Node2D

enum TrapState { IDLE, WARNING, DOWN, RISING, COOLDOWN }

@export_group("Timing")
@export var warning_time: float = 0.4
@export var shake_amount: float = 1.0
@export var down_time: float = 0.6
@export var rise_time: float = 0.6
@export var settle_step: float = 0.1
@export var cooldown_time: float = 1.0
@export var retrigger_if_inside: bool = true

@export_group("Frames")
@export var slam_frame: int = 1
@export var dust_last_frame: int = 3
@export var rise_first_frame: int = 4
@export var rise_last_frame: int = 11
@export var settle_first_frame: int = 12
@export var settle_last_frame: int = 13
@export var danger_last_frame: int = 6   # while rising, spikes stop hurting after this frame

@export_group("Shapes")
@export var trigger_size: Vector2 = Vector2(40, 60)
@export var trigger_offset: Vector2 = Vector2(0, 30)
@export var danger_size: Vector2 = Vector2(28, 24)
@export var danger_offset: Vector2 = Vector2(0, 12)
@export var top_size: Vector2 = Vector2(32, 13)
@export var frame_height: float = 48.0        # full height of one sprite frame in pixels
@export var top_offset_adjust: Vector2 = Vector2.ZERO
@export var top_danger_from_frame: int = 8    # while rising, the top zone is back from this frame

@export_group("Gameplay")
@export var damage: int = 1
@export var debug_print: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var trigger_zone: Area2D = $TriggerZone
@onready var hazard: Area2D = $Hazard
@onready var trigger_shape: CollisionShape2D = $TriggerZone/CollisionShape2D
@onready var danger_shape: CollisionShape2D = $Hazard/CollisionShape2D

var state: TrapState = TrapState.IDLE
var top_shape: CollisionShape2D

func _ready() -> void:
	var t := RectangleShape2D.new()
	t.size = trigger_size
	trigger_shape.shape = t
	trigger_shape.position = trigger_offset

	var d := RectangleShape2D.new()
	d.size = danger_size
	danger_shape.shape = d
	danger_shape.position = danger_offset

	sprite.stop()
	sprite.frame = 0
	trigger_zone.body_entered.connect(_on_trigger_entered)
		# Second danger zone: the spikes resting in the ceiling
	top_shape = CollisionShape2D.new()
	var top := RectangleShape2D.new()
	top.size = top_size
	top_shape.shape = top
	top_shape.position = Vector2(0, -frame_height / 2.0 + top_size.y / 2.0) + top_offset_adjust
	hazard.add_child(top_shape)

func _on_trigger_entered(body: Node2D) -> void:
	if debug_print:
		print("trigger entered: ", body.name, " state: ", state)
	if state == TrapState.IDLE and body.is_in_group("player"):
		run_cycle()

func run_cycle() -> void:
	# 1. Warning: the trap shakes in the ceiling
	state = TrapState.WARNING
	var base := sprite.position
	var t := 0.0
	while t < warning_time:
		sprite.position = base + Vector2(randf_range(-shake_amount, shake_amount), 0)
		await get_tree().process_frame
		t += get_process_delta_time()
	sprite.position = base

	# 2. Slam: spikes drop instantly, then dust
	state = TrapState.DOWN
	for f in range(slam_frame, dust_last_frame + 1):
		sprite.frame = f
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(down_time).timeout

	# 3. The spikes rise back
	state = TrapState.RISING
	var rise := create_tween()
	rise.tween_property(sprite, "frame", rise_last_frame, rise_time).from(rise_first_frame)
	await rise.finished

	# 4. Settle in the ceiling
	for f in range(settle_first_frame, settle_last_frame + 1):
		sprite.frame = f
		await get_tree().create_timer(settle_step).timeout
	sprite.frame = 0

	# 5. Cooldown, then re-trigger if the player is still under
	state = TrapState.COOLDOWN
	await get_tree().create_timer(cooldown_time).timeout
	state = TrapState.IDLE
	if retrigger_if_inside:
		for body in trigger_zone.get_overlapping_bodies():
			if body.is_in_group("player"):
				run_cycle()
				return

func _physics_process(_delta: float) -> void:
	var f := sprite.frame
	var bottom_on := state == TrapState.DOWN or (state == TrapState.RISING and f <= danger_last_frame)
	var top_on := state in [TrapState.IDLE, TrapState.WARNING, TrapState.COOLDOWN] \
		or (state == TrapState.RISING and f >= top_danger_from_frame)

	danger_shape.disabled = not bottom_on
	top_shape.disabled = not top_on

	for body in hazard.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_damage(damage)
