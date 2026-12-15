extends Node2D

@export var texture: Texture2D   # leave empty to keep the texture set in the scene

@export_group("Timing")
@export var warning_time: float = 0.5        # shaking before the fall
@export var shake_amount: float = 1.0
@export var gravity: float = 900.0
@export var max_fall_speed: float = 400.0
@export var planted_time: float = 3.0        # time stuck in the ground, harmless
@export var fade_time: float = 0.5
@export var respawn_time: float = 0.0        # 0 = comes back only when the player dies

@export_group("Shapes")
@export var trigger_size: Vector2 = Vector2(28, 96)    # zone under the stalactite
@export var hazard_width_ratio: float = 0.5            # tip width, relative to the sprite width
@export var hazard_height_ratio: float = 0.7           # tip height, relative to the sprite height

@export_group("Gameplay")
@export var damage: int = 1
@export var min_fall_before_ground_hit: float = 6.0    # ignore the ceiling right at the start
@export var debug_print: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var trigger_zone: Area2D = $TriggerZone
@onready var hazard: Area2D = $Hazard
@onready var trigger_shape: CollisionShape2D = $TriggerZone/CollisionShape2D
@onready var hazard_shape: CollisionShape2D = $Hazard/CollisionShape2D

enum StalactiteState { HANGING, WARNING, FALLING, PLANTED, GONE }

var state: StalactiteState = StalactiteState.HANGING
var start_position: Vector2
var sprite_base: Vector2
var fall_speed := 0.0
var has_hit_player := false
var run_id := 0                 # incremented on reset: cancels any running timer
var fade_tween: Tween

func _ready() -> void:
	add_to_group("stalactite")
	start_position = global_position
	sprite_base = sprite.position

	if texture != null:
		sprite.texture = texture

	# Shapes are computed from the real size of the texture
	var tex_size: Vector2 = sprite.texture.get_size()

	var t := RectangleShape2D.new()
	t.size = trigger_size
	trigger_shape.shape = t
	trigger_shape.position = Vector2(0, tex_size.y / 2.0 + trigger_size.y / 2.0)

	var h := RectangleShape2D.new()
	h.size = Vector2(tex_size.x * hazard_width_ratio, tex_size.y * hazard_height_ratio)
	hazard_shape.shape = h
	hazard_shape.position = Vector2(0, tex_size.y / 2.0 - h.size.y / 2.0)

	hazard.monitoring = false
	trigger_zone.body_entered.connect(_on_trigger_entered)

func _on_trigger_entered(body: Node2D) -> void:
	if debug_print:
		print("stalactite trigger: ", body.name, " groups: ", body.get_groups())
	if state == StalactiteState.HANGING and body.is_in_group("player"):
		start_fall()

func start_fall() -> void:
	var id := run_id

	# 1. Warning: shake in the ceiling
	state = StalactiteState.WARNING
	var t := 0.0
	while t < warning_time:
		sprite.position = sprite_base + Vector2(randf_range(-shake_amount, shake_amount), 0)
		await get_tree().process_frame
		if id != run_id:
			return
		t += get_process_delta_time()
	sprite.position = sprite_base

	# 2. Fall
	state = StalactiteState.FALLING
	fall_speed = 0.0
	has_hit_player = false
	hazard.monitoring = true

func _physics_process(delta: float) -> void:
	if state != StalactiteState.FALLING:
		return

	fall_speed = min(fall_speed + gravity * delta, max_fall_speed)
	global_position.y += fall_speed * delta

	var fallen := global_position.y - start_position.y
	for body in hazard.get_overlapping_bodies():
		if body.is_in_group("player"):
			if not has_hit_player:
				has_hit_player = true
				body.take_damage(damage)
		elif fallen > min_fall_before_ground_hit:
			plant()   # hit the ground
			return

func plant() -> void:
	var id := run_id

	# Stuck in the ground: harmless
	state = StalactiteState.PLANTED
	hazard.set_deferred("monitoring", false)

	await get_tree().create_timer(planted_time).timeout
	if id != run_id:
		return

	# Fade out
	fade_tween = create_tween()
	fade_tween.tween_property(sprite, "modulate:a", 0.0, fade_time)
	fade_tween.tween_callback(_finish_gone.bind(id))

func _finish_gone(id: int) -> void:
	if id != run_id:
		return
	state = StalactiteState.GONE
	sprite.visible = false

	# Optional automatic comeback
	if respawn_time > 0.0:
		await get_tree().create_timer(respawn_time).timeout
		if id != run_id:
			return
		reset()

# Called when the player respawns: puts the stalactite back in the ceiling
func reset() -> void:
	run_id += 1
	if fade_tween != null:
		fade_tween.kill()
	global_position = start_position
	sprite.position = sprite_base
	sprite.modulate.a = 1.0
	sprite.visible = true
	hazard.set_deferred("monitoring", false)
	fall_speed = 0.0
	has_hit_player = false
	state = StalactiteState.HANGING
