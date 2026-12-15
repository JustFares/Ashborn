extends Control

@export var teleport_menu_scene: PackedScene

@export var ui_scale: int = 1   # your book is 512x450: it already fits, keep 1

var focus_before_settings: Control
var screen_open: bool = false      # true while Travel or Secrets is displayed
var screen_closed_at: int = -10    # frame where the last screen was closed

@onready var dim: ColorRect = get_node_or_null("ColorRect") as ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100   # drawn above everything else in the level
		# Safety net: make sure the menu is drawn on screen, whatever the level's structure
	visible = true
	modulate.a = 1.0
	self_modulate.a = 1.0
	_ensure_canvas_layer.call_deferred()
	_make_books_visible()
	if dim != null:
		dim.material = null                  # no blur shader, just a dark layer
		dim.color = Color(0, 0, 0, 0.55)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		dim.visible = false
	$TextureRect.visible = false
	$SettingsPanel.visible = false
	var music_db = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	var sfx_db = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	$SettingsPanel/MarginContainer/Control/MusicVolume.value = db_to_linear(music_db)
	$SettingsPanel/MarginContainer/Control/SFXVolume.value = db_to_linear(sfx_db)
	_layout()
	_setup_focus_visuals(self)

func _ensure_canvas_layer() -> void:
	var node: Node = get_parent()
	while node != null:
		if node is CanvasLayer:
			return   # already drawn in screen space
		node = node.get_parent()
	# No CanvasLayer above: the menu would be drawn in the WORLD, off-screen
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().add_child(layer)
	reparent(layer)


# The books must be opaque (an old animation had saved them with alpha 0)
func _make_books_visible() -> void:
	for book in [$TextureRect, $SettingsPanel]:
		(book as CanvasItem).modulate.a = 1.0
		(book as CanvasItem).self_modulate.a = 1.0
		for node in book.find_children("*", "CanvasItem", true, false):
			var item := node as CanvasItem
			item.modulate.a = 1.0
			item.self_modulate.a = 1.0


# Full screen for the root and the dark layer, centered panels, tidy content
func _layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if dim != null:
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center_panel($TextureRect)
	_center_panel($SettingsPanel)


func _center_panel(panel: TextureRect) -> void:
	if panel.texture != null:
		panel.size = panel.texture.get_size()   # native size of the picture
	panel.scale = Vector2(ui_scale, ui_scale)
	panel.pivot_offset = panel.size / 2.0       # it grows from its center
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_tidy_content(panel)


# Works whatever the container type is (VBoxContainer, plain Control...)
func _tidy_content(panel: TextureRect) -> void:
	# Every TextureButton in the panel, wherever it is
	for node in panel.find_children("*", "TextureButton", true, false):
		(node as TextureButton).stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
	# Only used if you kept a VBoxContainer
	var margin := panel.get_node_or_null("MarginContainer") as Control
	if margin == null:
		return
	var box := margin.get_node_or_null("Control") as BoxContainer
	if box == null:
		return
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	for child in box.get_children():
		var item := child as Control
		if item != null:
			item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func resume() -> void:
	get_tree().paused = false
	if dim != null:
		dim.visible = false
	$TextureRect.visible = false
	$SettingsPanel.visible = false


func pause() -> void:
	get_tree().paused = true
	if dim != null:
		dim.visible = true
	$TextureRect.visible = true
	_focus_first($TextureRect)
	# TEMPORARY: if the book is still invisible, send me this line from the Output panel



func testEsc() -> void:
	if not Input.is_action_just_pressed("esc"):
		return
	# A Travel / Secrets screen is open (or was closed this very frame by the same key press)
	if screen_open or Engine.get_process_frames() - screen_closed_at < 2:
		return
	var menu_open: bool = $TextureRect.visible or $SettingsPanel.visible
	if get_tree().paused and not menu_open:
		return   # the game is paused by something else (the shop): ignore
	if menu_open:
		resume()
	else:
		pause()


func _process(_delta: float) -> void:
	# B button / Escape inside the settings: go back to the pause menu
	if $SettingsPanel.visible and Input.is_action_just_pressed("ui_cancel"):
		_on_back_pressed()
		return
	testEsc()


func _on_resume_pressed() -> void:
	resume()


func _on_restart_pressed() -> void:
	resume()
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	resume()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_settings_pressed() -> void:
	focus_before_settings = get_viewport().gui_get_focus_owner()
	$TextureRect.visible = false
	$SettingsPanel.visible = true
	$SettingsPanel/MarginContainer/Control/MusicVolume.grab_focus()


func _on_back_pressed() -> void:
	$TextureRect.visible = true
	$SettingsPanel.visible = false
	if is_instance_valid(focus_before_settings):
		focus_before_settings.grab_focus()
	else:
		_focus_first($TextureRect)


func _on_music_volume_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("Music"),
		linear_to_db(value)
	)


func _on_fullscrean_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _on_sfx_volume_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("SFX"),
		linear_to_db(value)
	)


# ---------- Travel and Secrets screens ----------

func _on_travel_pressed() -> void:
	_open_screen(teleport_menu_scene)



func _open_screen(scene: PackedScene) -> void:
	if scene == null:
		push_warning("PauseMenu: assign the Travel / Secrets scenes in the Inspector")
		return
	if screen_open:
		return
	screen_open = true
	var previous_focus := get_viewport().gui_get_focus_owner()

	# Own CanvasLayer: "Full Rect" now means "the whole screen"
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var screen := scene.instantiate() as Control
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.closed.connect(_on_screen_closed.bind(layer, previous_focus))


func _on_screen_closed(layer: CanvasLayer, previous_focus: Control) -> void:
	screen_open = false
	screen_closed_at = Engine.get_process_frames()
	layer.queue_free()
	if is_instance_valid(previous_focus):
		previous_focus.grab_focus()


# ---------- Gamepad navigation helpers ----------

# Gives the focus to the first selectable control (top to bottom) under `root`
func _focus_first(root: Control) -> void:
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			control.grab_focus()
			return


# Focus looks exactly like hover (no yellow tint, no extra picture drawn on top)
func _setup_focus_visuals(root: Control) -> void:
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode != Control.FOCUS_ALL:
			continue
		if control is TextureButton:
			var button := control as TextureButton
			button.texture_focused = null   # the engine draws this one ON TOP of the normal picture
			var normal_texture := button.texture_normal
			var hover_texture := button.texture_hover if button.texture_hover != null else normal_texture
			_lock_button_size(button, normal_texture, hover_texture)
			button.focus_entered.connect(func(): button.texture_normal = hover_texture)
			button.focus_exited.connect(func(): button.texture_normal = normal_texture)
		else:
			# Sliders and checkboxes: a light brightening instead of yellow
			control.focus_entered.connect(func(): control.modulate = Color(1.3, 1.3, 1.3))
			control.focus_exited.connect(func(): control.modulate = Color.WHITE)

# The button keeps ONE fixed size (the biggest picture); every picture is centered inside it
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
		button.position -= (target - old_size) / 2.0   # the normal picture stays exactly where it was
