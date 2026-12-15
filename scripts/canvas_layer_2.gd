extends CanvasLayer

@export var layers: Array[BackgroundLayerData] = []   # first = farthest, last = nearest
@export var far_scroll: float = 0.1                   # automatic speed of the first layer
@export var near_scroll: float = 0.7                  # automatic speed of the last layer

@export_group("Menu mode (no player)")
@export var ignore_camera: bool = false               # true = never follow the camera (use it in the main menu)
@export var static_camera_position: Vector2 = Vector2.ZERO   # the camera position the menu pretends to have

var sprites: Array[Sprite2D] = []
var auto_offsets: Array[float] = []

func _ready() -> void:
	layer = -10   # draws behind the game world

	# Remove anything left in the scene: the layers are created here
	for child in get_children():
		child.queue_free()

	for i in layers.size():
		var s := Sprite2D.new()
		s.name = "BgLayer" + str(i)
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		sprites.append(s)
		auto_offsets.append(0.0)

# Settings are re-read every frame: you can edit them live (Remote tab) while the game runs
func _process(delta: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var cam_pos: Vector2 = static_camera_position
	var zoom := Vector2.ONE

	var cam := get_viewport().get_camera_2d()
	if cam != null and not ignore_camera:
		cam_pos = cam.get_screen_center_position()
		zoom = cam.zoom

	var count := layers.size()

	for i in count:
		var data: BackgroundLayerData = layers[i]
		var s := sprites[i]
		if data == null or data.texture == null or not data.enabled:
			s.visible = false
			continue
		s.visible = true
		s.texture = data.texture
		s.modulate = data.tint

		auto_offsets[i] += data.auto_scroll_speed * delta

		var tex_size: Vector2 = data.texture.get_size()
		var k: float = (screen.y / tex_size.y) * data.scale_multiplier if data.scale_mode == BackgroundLayerData.ScaleMode.FIT_HEIGHT else data.manual_scale
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		var f: float = data.scroll_x if data.scroll_x >= 0.0 else lerpf(far_scroll, near_scroll, t)

		if data.repeat_horizontally:
			# Image repeated endlessly: camera scroll + its own automatic movement
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.region_enabled = true
			s.scale = Vector2(k, k)
			s.position = Vector2.ZERO
			var region: Vector2 = screen / k
			var x := floorf((cam_pos.x * zoom.x * f + auto_offsets[i]) / k)
			var y := floorf(cam_pos.y * zoom.y * data.scroll_y / k)
			s.region_rect = Rect2(x, y, region.x, region.y)
		else:
			# A single image, placed once (castle...)
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
			s.region_enabled = false
			var grow := 1.0
			if data.grow_while_approaching and data.grow_to_camera_x != data.grow_from_camera_x:
				var p: float = clampf(inverse_lerp(data.grow_from_camera_x, data.grow_to_camera_x, cam_pos.x), 0.0, 1.0)
				grow = lerpf(data.start_scale_factor, data.end_scale_factor, p)
			var ks: float = k * grow
			s.scale = Vector2(ks, ks)
			var size_px: Vector2 = tex_size * ks
			var center_x: float = screen.x * data.screen_x_ratio + (data.centered_at_camera_x - cam_pos.x) * zoom.x * f
			s.position = Vector2(center_x - size_px.x / 2.0, screen.y * data.bottom_y_ratio - size_px.y + data.y_offset)
