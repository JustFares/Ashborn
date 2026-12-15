extends Control

signal closed

# Same order in both lists: the order of your levels
@export_file("*.tscn") var scene_paths: Array[String] = []
@export var scene_names: Array[String] = []

@onready var buttons_box: VBoxContainer = $Center/Panel/Vbox/Buttons
@onready var back_button: Button = $Center/Panel/Vbox/BackButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	back_button.pressed.connect(close)
	_build()


func _build() -> void:
	for child in buttons_box.get_children():
		buttons_box.remove_child(child)
		child.queue_free()
	var here := get_tree().current_scene.scene_file_path
	var first_enabled: Button = null
	for i in scene_paths.size():
		var path := GameData.to_scene_path(scene_paths[i])
		var level_name := scene_names[i] if i < scene_names.size() else path.get_file().get_basename()
		var unlocked := GameData.is_scene_completed(path)
		var button := Button.new()
		button.text = level_name if unlocked else "???"
		if path == here:
			button.text += "  (you are here)"
		button.disabled = not unlocked or path == here
		button.pressed.connect(GameData.teleport_to.bind(path))
		buttons_box.add_child(button)
		if first_enabled == null and not button.disabled:
			first_enabled = button
	if first_enabled:
		first_enabled.grab_focus()
	else:
		back_button.grab_focus()


func close() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
