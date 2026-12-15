extends Panel

signal finished

@export var box_width: float = 760.0
@export var box_height: float = 150.0
@export var bottom_margin: float = 36.0
@export var text_color: Color = Color(0.96, 0.92, 0.82)
@export var seconds_per_char: float = 0.03

@onready var label: Label = $DialogueText
@onready var page_counter: Label = $PageCounter

var lines: Array[String] = []
var index: int = 0
var active: bool = false
var player: Node
var typing_tween: Tween


func _ready() -> void:
	_apply_style()
	hide()


func _apply_style() -> void:
	GameData.style_dialogue_panel(self, box_width, box_height, bottom_margin)
	# The text fills the box, with a margin
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", text_color)

	# Bottom-right corner: page counter + blinking arrow, side by side
	var corner := HBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 10)
	add_child(corner)
	page_counter.reparent(corner)
	page_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	page_counter.add_theme_color_override("font_color", Color(0.85, 0.7, 0.4, 0.85))
	var arrow := Arrow.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	corner.add_child(arrow)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # if the text gets longer, it grows to the left
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var blink := arrow.create_tween().set_loops()
	blink.tween_property(arrow, "modulate:a", 0.2, 0.5)
	blink.tween_property(arrow, "modulate:a", 1.0, 0.5)


# A small triangle drawn by code (no font or texture needed)
class Arrow extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(16.0, 12.0)

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(8, 12)]), Color(0.85, 0.7, 0.4))


func start(new_lines: Array[String]) -> void:
	player = get_tree().get_first_node_in_group("player")
	player.set_physics_process(false)
	lines = new_lines
	index = 0
	show_line()
	show()
	active = true


func show_line() -> void:
	label.text = lines[index]
	page_counter.visible = lines.size() > 1
	page_counter.text = "%d/%d" % [index + 1, lines.size()]
	# The text writes itself, letter by letter
	label.visible_ratio = 0.0
	if typing_tween:
		typing_tween.kill()
	typing_tween = create_tween()
	typing_tween.tween_property(label, "visible_ratio", 1.0, maxf(lines[index].length() * seconds_per_char, 0.1))


func _unhandled_input(event: InputEvent) -> void:
	if not active or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	# First press: finish writing the line. Second press: next page.
	if typing_tween != null and typing_tween.is_running():
		typing_tween.kill()
		label.visible_ratio = 1.0
		return
	index += 1
	if index >= lines.size():
		end()
	else:
		show_line()


func end() -> void:
	active = false
	if typing_tween:
		typing_tween.kill()
	hide()
	if player != null and is_instance_valid(player):
		player.set_physics_process(true)
	finished.emit()
