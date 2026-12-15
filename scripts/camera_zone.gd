extends Area2D

@export var zoom_factor: float = 0.6                  # multiplies the camera zoom: below 1 shows more of the level
@export var transition_time: float = 0.8
@export var camera_offset: Vector2 = Vector2.ZERO     # extra offset while inside (e.g. (0, 40) shows more below the player)

@export_group("Limits")
@export var use_limits: bool = false                  # true = the camera cannot leave the limits while inside
@export var limits_from_zone: bool = true             # true = limits are the rectangle of this zone's CollisionShape2D
@export var limit_rect: Rect2 = Rect2(0, 0, 0, 0)     # used only if limits_from_zone is false: x, y, width, height

@export var debug_print: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _get_camera(body: Node2D) -> Camera2D:
	return body.get_node_or_null("Camera2D") as Camera2D

func _zone_rect() -> Rect2:
	for c in get_children():
		if c is CollisionShape2D and c.shape is RectangleShape2D:
			var size: Vector2 = c.shape.size * c.global_scale
			return Rect2(c.global_position - size / 2.0, size)
	return Rect2()

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var cam := _get_camera(body)
	if cam == null:
		push_warning("CameraZone: no Camera2D found under the player")
		return

	# Remember the original camera settings the first time only
	if not cam.has_meta("base_zoom"):
		cam.set_meta("base_zoom", cam.zoom)
		cam.set_meta("base_offset", cam.offset)
		cam.set_meta("base_limits", [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom])
	cam.set_meta("active_zone", self)

	var base_zoom: Vector2 = cam.get_meta("base_zoom")
	var base_offset: Vector2 = cam.get_meta("base_offset")
	if debug_print:
		print("CameraZone ", name, ": entered, zoom ", base_zoom, " -> ", base_zoom * zoom_factor)
	_tween_camera(cam, base_zoom * zoom_factor, base_offset + camera_offset)

	if use_limits:
		var r: Rect2 = _zone_rect() if limits_from_zone else limit_rect
		if debug_print:
			print("CameraZone ", name, ": limits ", r)
		cam.limit_left = int(r.position.x)
		cam.limit_top = int(r.position.y)
		cam.limit_right = int(r.end.x)
		cam.limit_bottom = int(r.end.y)

func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var cam := _get_camera(body)
	if cam == null or not cam.has_meta("base_zoom"):
		return
	# If another zone took over in the meantime, leave the camera alone
	if cam.get_meta("active_zone", null) != self:
		return

	if debug_print:
		print("CameraZone ", name, ": exited, camera goes back to normal")
	cam.remove_meta("active_zone")
	_tween_camera(cam, cam.get_meta("base_zoom"), cam.get_meta("base_offset"))

	var l: Array = cam.get_meta("base_limits")
	cam.limit_left = l[0]
	cam.limit_top = l[1]
	cam.limit_right = l[2]
	cam.limit_bottom = l[3]

func _tween_camera(cam: Camera2D, zoom_to: Vector2, offset_to: Vector2) -> void:
	if cam.has_meta("zone_tween"):
		var old = cam.get_meta("zone_tween")
		if old is Tween and old.is_valid():
			old.kill()
	var tw := cam.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "zoom", zoom_to, transition_time)
	tw.tween_property(cam, "offset", offset_to, transition_time)
	cam.set_meta("zone_tween", tw)
