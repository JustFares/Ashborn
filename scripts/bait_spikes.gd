extends Node2D

enum TrapState { IDLE, WARNING, RISING, UP, RETRACTING, COOLDOWN }

@export_group("Timing")
@export var warning_time: float = 0.6      # shaking time before the spikes rise
@export var shake_interval: float = 0.07   # speed of the shaking
@export var rise_time: float = 0.25
@export var up_time: float = 1.2           # time the spikes stay up
@export var retract_time: float = 0.3
@export var cooldown_time: float = 0.5
@export var retrigger_if_inside: bool = true

@export_group("Frames")
@export var shake_frames: int = 2          # frames 1-2 in your counting
@export var danger_start_frame: int = 2    # frame 3 in your counting

@export_group("Shapes")
@export var trigger_size: Vector2 = Vector2(64, 40)
@export var trigger_offset: Vector2 = Vector2(0, -16)
@export var danger_size: Vector2 = Vector2(30, 8)
@export var danger_offset: Vector2 = Vector2.ZERO

@export_group("Gameplay")
@export var damage: int = 1
@export var debug_print: bool = false
@export var hurt_while_up: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var trigger_zone: Area2D = $TriggerZone
@onready var hazard: Area2D = $Hazard
@onready var trigger_shape: CollisionShape2D = $TriggerZone/CollisionShape2D
@onready var danger_shape: CollisionShape2D = $Hazard/CollisionShape2D

var state: TrapState = TrapState.IDLE
var last_frame: int = 0

func _ready() -> void:
	var t := RectangleShape2D.new()
	t.size = trigger_size
	trigger_shape.shape = t
	trigger_shape.position = trigger_offset

	var d := RectangleShape2D.new()
	d.size = danger_size
	danger_shape.shape = d
	danger_shape.position = danger_offset

	last_frame = sprite.sprite_frames.get_frame_count(sprite.animation) - 1
	sprite.stop()
	sprite.frame = 0
	trigger_zone.body_entered.connect(_on_trigger_entered)
	trigger_zone.area_entered.connect(_on_trigger_area_entered)

func _on_trigger_entered(body: Node2D) -> void:
	if debug_print:
		print("trigger entered: ", body.name, " groups: ", body.get_groups(), " state: ", state)
	if state == TrapState.IDLE and body.is_in_group("player"):
		run_cycle()

func run_cycle() -> void:
	# 1. Warning: the spikes shake, still harmless
	state = TrapState.WARNING
	var t := 0.0
	while t < warning_time:
		sprite.frame = int(t / shake_interval) % shake_frames
		await get_tree().process_frame
		t += get_process_delta_time()

	# 2. The spikes rise
	state = TrapState.RISING
	sprite.frame = shake_frames
	var rise := create_tween()
	rise.tween_property(sprite, "frame", last_frame, rise_time).from(shake_frames)
	await rise.finished

	# 3. The spikes stay up
	state = TrapState.UP
	await get_tree().create_timer(up_time).timeout

	# 4. The spikes retract (animation in reverse)
	state = TrapState.RETRACTING
	var retract := create_tween()
	retract.tween_property(sprite, "frame", 0, retract_time).from(last_frame)
	await retract.finished
	sprite.frame = 0

	# 5. Cooldown, then re-trigger if the player is still there
	state = TrapState.COOLDOWN
	await get_tree().create_timer(cooldown_time).timeout
	state = TrapState.IDLE

	if retrigger_if_inside:
		for body in trigger_zone.get_overlapping_bodies():
			if body.is_in_group("player"):
				run_cycle()
				return

func _physics_process(_delta: float) -> void:
	var can_hurt := state == TrapState.RISING or (hurt_while_up and state == TrapState.UP)
	if not can_hurt or sprite.frame < danger_start_frame:
		return
	for body in hazard.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_damage(damage)

func _on_trigger_area_entered(area: Area2D) -> void:
	if debug_print:
		print("area entered: ", area.name, " parent: ", area.get_parent().name)
	if state == TrapState.IDLE and area.get_parent().is_in_group("bait_trigger"):
		run_cycle()
