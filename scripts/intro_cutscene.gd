extends Control


const INTRO_LINES: Array[String] = [
	"Long ago, the kingdom stood in peace.",
	"You were a knight of the realm, sworn to protect the princess with your life.",
	"For years, Lord Varek coveted our crown. For years, our walls held.",
	"Until the day the castle fell.",
	"Fire in the towers. The royal banners burning. The black banners of Varek on the gates.",
	"You fought at her side until you could no longer stand.",
	"When your eyes closed, the princess was gone.",
	"You should have died that day.",
	"Now, with the castle in enemy hands and the princess gone, there is only one thing left to do.",
	"Find her.",
]

@export var key_normal: Texture2D          # the key, not pressed
@export var key_pressed: Texture2D         # the key, pressed
@export var key_scale: int = 2             # pixel-art zoom of the key
@export var bottom_margin: float = 40.0    # distance between the key and the bottom of the screen
@export var fade_in_time: float = 0.7
@export var fade_out_time: float = 0.5
@export var pause_between_lines: float = 0.25
@export var prompt_delay: float = 0.6      # pause before the key appears, once the line is fully visible

var current_line: int = 0
var busy: bool = true                      # true during the fades: inputs are ignored
var line_tween: Tween
var prompt_tween: Tween

@onready var story_text: Label = $StoryText
@onready var key_prompt: TextureRect = $KeyPrompt


func _ready() -> void:
	_setup_key_prompt()
	story_text.modulate.a = 0.0
	story_text.text = INTRO_LINES[0]
	_show_line()


func _setup_key_prompt() -> void:
	key_prompt.modulate.a = 0.0
	key_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_prompt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if key_normal == null:
		push_warning("IntroCutscene: assign 'Key Normal' and 'Key Pressed' in the Inspector")
		return
	key_prompt.texture = key_normal
	# One fixed size (the biggest of the two pictures): the key never shifts when it changes picture
	var s: Vector2 = key_normal.get_size()
	if key_pressed != null:
		s = s.max(key_pressed.get_size())
	key_prompt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_prompt.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	key_prompt.pivot_offset = s / 2.0
	key_prompt.scale = Vector2(key_scale, key_scale)
	# Bottom center of the screen
# Bottom right of the screen
	key_prompt.anchor_left = 1.0
	key_prompt.anchor_right = 1.0
	key_prompt.anchor_top = 1.0
	key_prompt.anchor_bottom = 1.0
	
	var right_margin: float = 40.0
	key_prompt.offset_left = -right_margin - s.x
	key_prompt.offset_right = -right_margin
	key_prompt.offset_bottom = -bottom_margin - (key_scale - 1) * s.y / 2.0
	key_prompt.offset_top = key_prompt.offset_bottom - s.y


# Fade the line in, then show the key once the line is fully readable
func _show_line() -> void:
	busy = true
	line_tween = create_tween()
	line_tween.tween_property(story_text, "modulate:a", 1.0, fade_in_time)
	line_tween.tween_interval(prompt_delay)
	line_tween.tween_callback(_on_line_ready)


func _on_line_ready() -> void:
	busy = false
	if key_normal == null:
		return

	key_prompt.texture = key_normal
	prompt_tween = create_tween()
	prompt_tween.tween_property(key_prompt, "modulate:a", 1.0, 0.3)

func _unhandled_input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_accept") or clicked:
		get_viewport().set_input_as_handled()
		if not busy:
			_next_line()


func _next_line() -> void:
	busy = true

	if prompt_tween:
		prompt_tween.kill()

	if key_normal != null:
		key_prompt.texture = key_pressed if key_pressed != null else key_normal
	
	var fade_out := create_tween().set_parallel(true)
	fade_out.tween_property(story_text, "modulate:a", 0.0, fade_out_time)
	fade_out.tween_property(key_prompt, "modulate:a", 0.0, fade_out_time)
	await fade_out.finished
	await get_tree().create_timer(pause_between_lines).timeout

	current_line += 1
	if current_line >= INTRO_LINES.size():
		get_tree().change_scene_to_file("res://scenes/wizard_house.tscn")
		return

	story_text.text = INTRO_LINES[current_line]
	if key_normal != null:
		key_prompt.texture = key_normal
	_show_line()
