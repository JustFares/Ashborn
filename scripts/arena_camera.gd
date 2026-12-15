extends Area2D

enum FitMode { SHOW_ALL, FILL_SCREEN }

@export var fit_mode: FitMode = FitMode.SHOW_ALL   # SHOW_ALL = the whole rectangle is visible, FILL_SCREEN = no space outside, edges may be cropped
@export var transition_time: float = 0.8
@export var extra_zoom: float = 1.0                # 1.0 = exact fit, above 1 = slightly closer
@export var center_offset: Vector2 = Vector2.ZERO  # shifts the camera from the center of the rectangle
@export var debug_print: bool = false

@onready var arena_cam: Camera2D = $FixedCamera

static var active_arena: Area2D = null   # the arena that currently owns the camera (shared by all arenas)

var player_cam: Camera2D
var tween: Tween
var inside := false

func _ready() -> void:
	arena_cam.enabled = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _zone_rect() -> Rect2:
	for c in get_children():
		if c is CollisionShape2D and c.shape is RectangleShape2D:
			var size: Vector2 = c.shape.size * c.global_scale
			return Rect2(c.global_position - size / 2.0, size)
	push_warning("ArenaCamera: no RectangleShape2D found")
	return Rect2()

func _target_zoom(rect: Rect2) -> Vector2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var zx: float = view.x / rect.size.x
	var zy: float = view.y / rect.size.y
	var z: float = (min(zx, zy) if fit_mode == FitMode.SHOW_ALL else max(zx, zy)) * extra_zoom
	return Vector2(z, z)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var cam := body.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		push_warning("ArenaCamera: no Camera2D found under the player")
		return
	player_cam = cam
	inside = true
	active_arena = self

	var rect := _zone_rect()
	var target_pos: Vector2 = rect.get_center() + center_offset
	var target_zoom: Vector2 = _target_zoom(rect)
	if debug_print:
		print("ArenaCamera: center ", target_pos, " zoom ", target_zoom, " rect ", rect)

	# Start exactly where the camera that is on screen right now is (player camera or another arena's)
	var current := get_viewport().get_camera_2d()
	if current == null:
		current = player_cam
	arena_cam.global_position = current.get_screen_center_position()
	arena_cam.zoom = current.zoom
	arena_cam.enabled = true
	arena_cam.make_current()

	if tween != null:
		tween.kill()
	tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(arena_cam, "global_position", target_pos, transition_time)
	tween.tween_property(arena_cam, "zoom", target_zoom, transition_time)

func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player") or not inside or player_cam == null:
		return
	inside = false
	if active_arena == self:
		active_arena = null
	if debug_print:
		print("ArenaCamera: exited, back to the player camera")

	var start_pos: Vector2 = arena_cam.global_position
	var start_zoom: Vector2 = arena_cam.zoom
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	# Blend toward the live position of the player camera, so there is no jump at the end
	# Blend toward the LIVE position of the player camera (its "screen center" is stale while it is not current)
	tween.tween_method(func(t: float):
		var follow_pos: Vector2 = player_cam.global_position + player_cam.offset
		arena_cam.global_position = start_pos.lerp(follow_pos, t)
		arena_cam.zoom = start_zoom.lerp(player_cam.zoom, t), 0.0, 1.0, transition_time)
	tween.tween_callback(func():
		if active_arena == null:   # no other arena has taken the camera in the meantime
			player_cam.make_current()
			player_cam.reset_smoothing()   # no slide from the old position
		arena_cam.enabled = false)
