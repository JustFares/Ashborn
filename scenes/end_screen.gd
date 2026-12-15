extends CanvasLayer

# Edit freely. "{name}" becomes the princess's name.


@export_file("*.tscn") var main_menu_scene: String = "res://scenes/main_menu.tscn"

@onready var black: ColorRect = $Black
@onready var title: Label = $Center/VBox/Title
@onready var dedication: Label = $Center/VBox/Dedication
@onready var hint: Label = $Center/VBox/Hint

var can_leave: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func play() -> void:
	visible = true

	black.modulate.a = 0.0
	title.modulate.a = 0.0
	dedication.modulate.a = 0.0
	hint.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(black, "modulate:a", 1.0, 2.0)
	tween.tween_interval(0.8)
	tween.tween_property(title, "modulate:a", 1.0, 1.5)
	tween.tween_interval(2.0)
	tween.tween_property(dedication, "modulate:a", 1.0, 1.5)
	tween.tween_interval(2.5)
	tween.tween_property(hint, "modulate:a", 0.7, 1.0)
	tween.tween_callback(func(): can_leave = true)


func _unhandled_input(event: InputEvent) -> void:
	if can_leave and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().change_scene_to_file(main_menu_scene)
