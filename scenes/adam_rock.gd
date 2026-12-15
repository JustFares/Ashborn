extends Area2D

@export var dialogue_box: Panel            # DialogueLayer/DialogueBox (the same one as the old man's)
@export var hold_time: float = 6.0         # seconds the "unlocked" message stays on screen
@export var font_size: int = 28
@export var text_width: float = 700.0
@export var zoom_padding: Vector2 = Vector2(90.0, 90.0)   # x: free space left/right of the two characters; y: free space above the highest one
@export var max_zoom_in: float = 4.0                      # never closer than this many times the current view
@export var zoom_time: float = 0.7
@export var bottom_shift: float = 0.0                     # positive = shows a bit more floor below
@export var dialogue_on_top: bool = true                  # the box would hide the characters at the bottom
@export var dialogue_top_margin: float = 36.0   # distance between the top of the screen and the box: raise it to lower the box

var cam_tween: Tween
var zoomed_cam: Camera2D
var saved_cam_position: Vector2 = Vector2.ZERO
var saved_cam_zoom: Vector2 = Vector2.ONE
var box_saved: Array = []
const LINES: Array[String] = [
	"Hello. I am Adam.",
	"I am a rock.",
	"...",
	"Please leave."
]

const ANNOUNCEMENT := "[center][rainbow]Congratulations!\nYou have unlocked Adam.[/rainbow]\n\nAbilities:\n\n- Moving: No.\n- Talking: Yes.\n- Intelligence: Questionable.\n- Existence: Confirmed.[/center]"

@onready var prompt: CanvasItem = $InteractPrompt

var player_inside: bool = false
var busy: bool = false


func _ready() -> void:
	prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		prompt.visible = not busy


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if player_inside and not busy and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_talk()


func _talk() -> void:
	busy = true
	prompt.visible = false

	# The dialogue only happens the very first time
	if not GameData.adam_unlocked:
		if dialogue_box == null:
			push_warning("Adam: assign 'Dialogue Box' in the Inspector")
			busy = false
			prompt.visible = player_inside
			return
		_zoom_to_conversation()
		if dialogue_on_top:
			_move_box(true)
		dialogue_box.start(LINES)
		await dialogue_box.finished
		_zoom_back()
		if dialogue_on_top:
			_move_box(false)
		GameData.adam_unlocked = true
		GameData.save_game()

	# The big message appears every time
	await _show_announcement()
	busy = false
	prompt.visible = player_inside


func _show_announcement() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	get_tree().current_scene.add_child(layer)

	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.modulate.a = 0.0
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()   # dark backdrop so the rainbow stays readable
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(text_width, 0.0)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.text = ANNOUNCEMENT
	center.add_child(label)

	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.8)
	tween.tween_interval(hold_time)
	tween.tween_property(root, "modulate:a", 0.0, 1.0)
	await tween.finished
	layer.queue_free()


func _zoom_to_conversation() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var cam := get_viewport().get_camera_2d()   # the arena camera that is currently on screen
	if player == null or cam == null:
		return
	zoomed_cam = cam
	saved_cam_position = cam.global_position
	saved_cam_zoom = cam.zoom

	var view := get_viewport().get_visible_rect().size
	# Bottom edge of the view RIGHT NOW: it never moves, only the top comes closer
	var bottom_y := cam.get_screen_center_position().y + view.y / cam.zoom.y / 2.0 + bottom_shift
	var a := player.global_position
	var b := global_position
	var needed_w := absf(a.x - b.x) + zoom_padding.x * 2.0
	var needed_h := (bottom_y - minf(a.y, b.y)) + zoom_padding.y
	var fit := minf(view.x / needed_w, view.y / needed_h)
	var target_zoom := clampf(fit, cam.zoom.x, cam.zoom.x * max_zoom_in)   # never zooms OUT
	var target_pos := Vector2((a.x + b.x) / 2.0, bottom_y - view.y / target_zoom / 2.0)

	if cam_tween:
		cam_tween.kill()
	cam_tween = create_tween().set_parallel(true)
	cam_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam_tween.tween_property(cam, "global_position", target_pos, zoom_time)
	cam_tween.tween_property(cam, "zoom", Vector2(target_zoom, target_zoom), zoom_time)


# Moves the dialogue box to the top of the screen (and back), whatever its current layout
func _move_box(to_top: bool) -> void:
	if to_top:
		box_saved = [dialogue_box.anchor_top, dialogue_box.anchor_bottom, dialogue_box.offset_top, dialogue_box.offset_bottom]
		var h: float = dialogue_box.offset_bottom - dialogue_box.offset_top
		dialogue_box.anchor_top = 0.0
		dialogue_box.anchor_bottom = 0.0
		dialogue_box.offset_top = dialogue_top_margin
		dialogue_box.offset_bottom = dialogue_top_margin + h
	elif box_saved.size() == 4:
		dialogue_box.anchor_top = box_saved[0]
		dialogue_box.anchor_bottom = box_saved[1]
		dialogue_box.offset_top = box_saved[2]
		dialogue_box.offset_bottom = box_saved[3]


func _zoom_back() -> void:
	if zoomed_cam == null or not is_instance_valid(zoomed_cam):
		return
	if cam_tween:
		cam_tween.kill()
	cam_tween = create_tween().set_parallel(true)
	cam_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam_tween.tween_property(zoomed_cam, "global_position", saved_cam_position, zoom_time)
	cam_tween.tween_property(zoomed_cam, "zoom", saved_cam_zoom, zoom_time)
