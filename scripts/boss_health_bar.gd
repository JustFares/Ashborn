extends ProgressBar

@export var boss_name: String = "Boss"
@export var name_on_left: bool = false      # false = name above the bar, true = name on the left of it
@export var bar_width: float = 520.0
@export var bar_height: float = 22.0
@export var top_margin: float = 28.0        # distance from the top of the screen
@export var name_font_size: int = 18
@export var fill_color: Color = Color(0.78, 0.1, 0.1)
@export var trail_color: Color = Color(0.95, 0.72, 0.45)
@export var back_color: Color = Color(0.08, 0.03, 0.03, 0.9)
@export var border_color: Color = Color(0.85, 0.7, 0.4)

var trail: ProgressBar
var trail_tween: Tween


func _ready() -> void:
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(bar_width, bar_height)

	# Top center of the screen
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -bar_width / 2.0
	offset_right = bar_width / 2.0
	offset_top = top_margin
	offset_bottom = top_margin + bar_height

	# Red fill, transparent background (the real background is the frame drawn behind)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	add_theme_stylebox_override("fill", fill)
	add_theme_stylebox_override("background", StyleBoxEmpty.new())

	# Frame behind everything
	var frame := Panel.new()
	frame.show_behind_parent = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = back_color
	frame_style.border_color = border_color
	frame_style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", frame_style)
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = -3.0
	frame.offset_top = -3.0
	frame.offset_right = 3.0
	frame.offset_bottom = 3.0

	# Damage trail (between the frame and the red fill)
	trail = ProgressBar.new()
	trail.show_behind_parent = true
	trail.show_percentage = false
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var trail_fill := StyleBoxFlat.new()
	trail_fill.bg_color = trail_color
	trail.add_theme_stylebox_override("fill", trail_fill)
	trail.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	add_child(trail)
	trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail.max_value = max_value
	trail.value = value

	# Boss name
	var label := Label.new()
	label.text = boss_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", name_font_size)
	label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	var label_size := label.get_combined_minimum_size()
	if name_on_left:
		label.position = Vector2(-label_size.x - 14.0, (bar_height - label_size.y) / 2.0)
	else:
		label.position = Vector2(2.0, -label_size.y - 2.0)

	value_changed.connect(_on_value_changed)


func _on_value_changed(new_value: float) -> void:
	trail.max_value = max_value
	if trail_tween:
		trail_tween.kill()
	if new_value >= trail.value:
		trail.value = new_value   # start of the fight or reset: no trail
		return
	trail_tween = create_tween()
	trail_tween.tween_interval(0.35)
	trail_tween.tween_property(trail, "value", new_value, 0.4)


# Small tick at 50%: where the boss enters phase 2
func _draw() -> void:
	draw_line(Vector2(size.x / 2.0, 0.0), Vector2(size.x / 2.0, size.y), Color(0, 0, 0, 0.55), 2.0)
