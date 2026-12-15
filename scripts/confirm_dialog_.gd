extends Control

signal confirmed
signal cancelled

@export var yes_button: BaseButton
@export var back_button: BaseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for button in [yes_button, back_button]:
		_style_button(button)
	yes_button.pressed.connect(func(): confirmed.emit())
	back_button.pressed.connect(func(): cancelled.emit())
	back_button.grab_focus()   # Back is the safe default (no accidental "Yes" with a gamepad)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelled.emit()


# Same look as the pause menu: focus = hover picture
func _style_button(control: Control) -> void:
	if control is TextureButton:
		var button := control as TextureButton
		button.texture_focused = null
		var normal_texture := button.texture_normal
		if button.texture_hover != null:
			var hover_texture := button.texture_hover
			_lock_button_size(button, normal_texture, hover_texture)
			button.focus_entered.connect(func(): button.texture_normal = hover_texture)
			button.focus_exited.connect(func(): button.texture_normal = normal_texture)
			return
	control.mouse_entered.connect(_set_hovered.bind(control, true))
	control.mouse_exited.connect(_set_hovered.bind(control, false))
	control.focus_entered.connect(_refresh_brightness.bind(control))
	control.focus_exited.connect(_refresh_brightness.bind(control))


func _lock_button_size(button: TextureButton, a: Texture2D, b: Texture2D) -> void:
	if a == null or b == null:
		return
	var target := Vector2(maxf(a.get_width(), b.get_width()), maxf(a.get_height(), b.get_height()))
	var old_size := button.size
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
	button.custom_minimum_size = target
	button.size = target
	if not (button.get_parent() is Container):
		button.position -= (target - old_size) / 2.0


func _set_hovered(control: Control, value: bool) -> void:
	control.set_meta("hovered", value)
	_refresh_brightness(control)


func _refresh_brightness(control: Control) -> void:
	var on: bool = control.has_focus() or control.get_meta("hovered", false)
	control.modulate = Color(1.3, 1.3, 1.3) if on else Color.WHITE
