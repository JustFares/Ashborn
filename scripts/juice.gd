extends Node

const SHAKE_DECAY := 28.0

var shake_strength := 0.0
var shake_cam: Camera2D
var shake_applied := Vector2.ZERO
var hit_stop_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------- Screen shake (the strongest request wins) ----------

func add_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)


func _process(delta: float) -> void:
	# Remove last frame's shake first: the camera's own offset is never lost
	if is_instance_valid(shake_cam):
		shake_cam.offset -= shake_applied
	shake_applied = Vector2.ZERO
	shake_cam = null

	if shake_strength <= 0.0:
		return
	shake_strength = move_toward(shake_strength, 0.0, SHAKE_DECAY * delta)
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	shake_applied = (Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength).round()
	cam.offset += shake_applied
	shake_cam = cam


# ---------- Hit-stop (the game freezes for a few milliseconds) ----------

func hit_stop(duration: float = 0.06) -> void:
	hit_stop_id += 1
	var id := hit_stop_id
	Engine.time_scale = 0.02   # not 0.0: a zero physics step breaks moving platforms
	await get_tree().create_timer(duration, true, false, true).timeout
	if id == hit_stop_id:
		Engine.time_scale = 1.0


# ---------- One particle helper for everything ----------

func spawn_burst(pos: Vector2, color: Color = Color.WHITE, amount: int = 12, speed: float = 110.0) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 0.9           # all at once = a pop
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = color
	p.z_index = 20
	scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
