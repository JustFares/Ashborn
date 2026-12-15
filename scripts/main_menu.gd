extends Node2D   # change to Node2D / CanvasLayer if your menu root is of another type

@export_file("*.tscn") var first_scene: String   # the old man's house scene
@export var confirm_dialog_scene: PackedScene
@export var play_button: Button
@export var continue_button: Button
@export var quit_button: Button
@export var options_button: Button
@export var hard_mode_button: BaseButton
var pending_hard_mode: bool = false

func _ready() -> void:
	play_button.grab_focus()
	play_button.pressed.connect(_on_play_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	options_button.pressed.connect(_on_options_pressed)
	if quit_button != null:
		quit_button.pressed.connect(_on_quit_pressed)

	# Continue only appears if there is a game to continue
	continue_button.visible = GameData.has_save()
	if hard_mode_button != null:
		hard_mode_button.visible = GameData.hard_mode_unlocked
		hard_mode_button.pressed.connect(_on_hard_pressed)


func _on_play_pressed() -> void:
	pending_hard_mode = false
	_try_start()

func _on_hard_pressed() -> void:
	pending_hard_mode = true
	_try_start()

func _try_start() -> void:
	if GameData.has_save() and confirm_dialog_scene != null:
		_open_confirm()
	else:
		_start_new_game()


func _open_confirm() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var dialog := confirm_dialog_scene.instantiate() as Control
	layer.add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.confirmed.connect(_start_new_game)
	dialog.cancelled.connect(_on_confirm_closed.bind(layer))


func _on_confirm_closed(layer: CanvasLayer) -> void:
	layer.queue_free()
	play_button.grab_focus()


func _start_new_game() -> void:
	GameData.start_new_game()
	GameData.hard_mode = pending_hard_mode
	if first_scene.is_empty():
		push_warning("MainMenu: assign 'First Scene' in the Inspector")
		return
	get_tree().change_scene_to_file("res://scenes/intro_cutscene.tscn")

func _on_continue_pressed() -> void:
	GameData.continue_game()


func _on_quit_pressed() -> void:
	get_tree().quit()



func _on_options_pressed() -> void:
	$SettingsPanel.open_settings()
