extends TextureRect

@export var ui_scale: int = 1

var focus_before_settings: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 100   # always drawn above the rest of the main menu
	_make_visible()
	_place_panel()
	_setup_controls()
	_setup_hover_visuals()


# The panel copied from the pause menu can have alpha 0: force it opaque
func _make_visible() -> void:
	modulate.a = 1.0
	self_modulate.a = 1.0
	for node in find_children("*", "CanvasItem", true, false):
		var item := node as CanvasItem
		item.modulate.a = 1.0
		item.self_modulate.a = 1.0


# Centers the panel on screen (same result as the pause menu)
func _place_panel() -> void:
	if texture == null:
		return
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = texture.get_size()
	pivot_offset = size / 2.0
	scale = Vector2(ui_scale, ui_scale)
	position = (get_viewport_rect().size - size) / 2.0


# Finds every control by name/type and connects the signals itself
func _setup_controls() -> void:
	var music := find_child("MusicVolume", true, false) as Range
	if music != null:
		music.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
		_connect_once(music.value_changed, _on_music_volume_value_changed)

	var sfx := find_child("SFXVolume", true, false) as Range
	if sfx != null:
		sfx.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")))
		_connect_once(sfx.value_changed, _on_sfx_volume_value_changed)

	var back: BaseButton = find_child("Back", true, false) as BaseButton
	for node in find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.toggle_mode:
			# The fullscreen check
			button.set_pressed_no_signal(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
			_connect_once(button.toggled, _on_fullscrean_toggled)
		elif back == null:
			back = button
	if back != null:
		_connect_once(back.pressed, _on_back_pressed)


func _connect_once(sig: Signal, callable: Callable) -> void:
	if not sig.is_connected(callable):
		sig.connect(callable)


func open_settings() -> void:
	focus_before_settings = get_viewport().gui_get_focus_owner()
	visible = true
	var music := find_child("MusicVolume", true, false) as Control
	if music != null:
		music.grab_focus()


func close_settings() -> void:
	visible = false
	if is_instance_valid(focus_before_settings):
		focus_before_settings.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_settings()


func _on_back_pressed() -> void:
	close_settings()


func _on_music_volume_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(value))


func _on_sfx_volume_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(value))


func _on_fullscrean_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

# Focus looks exactly like hover: no yellow tint, no extra picture drawn on top
func _setup_hover_visuals() -> void:
	for node in find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode != Control.FOCUS_ALL:
			continue
		if control is TextureButton:
			var button := control as TextureButton
			button.texture_focused = null   # the engine draws this one ON TOP of the normal picture
			var normal_texture := button.texture_normal
			if button.texture_hover != null:
				var hover_texture := button.texture_hover
				button.focus_entered.connect(func(): button.texture_normal = hover_texture)
				button.focus_exited.connect(func(): button.texture_normal = normal_texture)
				continue
		# Sliders, check boxes, or a button without a hover picture: light brightening
		_brighten_on_hover(control)





func _brighten_on_hover(control: Control) -> void:
	control.mouse_entered.connect(_set_hovered.bind(control, true))
	control.mouse_exited.connect(_set_hovered.bind(control, false))
	control.focus_entered.connect(_refresh_brightness.bind(control))
	control.focus_exited.connect(_refresh_brightness.bind(control))


func _set_hovered(control: Control, value: bool) -> void:
	control.set_meta("hovered", value)
	_refresh_brightness(control)


func _refresh_brightness(control: Control) -> void:
	var on: bool = control.has_focus() or control.get_meta("hovered", false)
	control.modulate = Color(1.3, 1.3, 1.3) if on else Color.WHITE
