extends Control

signal closed

const INK := Color(0.22, 0.14, 0.07)

@onready var counter: Label = $Margin/VBox/Counter
@onready var pages_box: VBoxContainer = $Margin/VBox/Scroll/Pages
@onready var back_button: Button = $Margin/VBox/BackButton


# One torn piece of parchment: jagged top and bottom edges, drawn behind its label
class Scrap extends MarginContainer:
	const PAPER := Color(0.86, 0.76, 0.56)
	const PAPER_EMPTY := Color(0.2, 0.16, 0.12)
	const EDGE := Color(0.35, 0.24, 0.12)
	var collected: bool = false
	var edge_seed: int = 0

	func _init() -> void:
		add_theme_constant_override("margin_left", 32)
		add_theme_constant_override("margin_right", 32)
		add_theme_constant_override("margin_top", 20)
		add_theme_constant_override("margin_bottom", 20)
		resized.connect(queue_redraw)

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = edge_seed
		var teeth := 20
		var jag := 7.0
		var pts := PackedVector2Array()
		for i in teeth + 1:
			pts.append(Vector2(size.x * i / teeth, rng.randf_range(0.0, jag)))
		for i in teeth + 1:
			pts.append(Vector2(size.x * (teeth - i) / teeth, size.y - rng.randf_range(0.0, jag)))
		draw_colored_polygon(pts, PAPER if collected else PAPER_EMPTY)
		pts.append(pts[0])
		draw_polyline(pts, EDGE, 2.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	back_button.pressed.connect(close)
	_build()
	back_button.grab_focus()


func _build() -> void:
	for child in pages_box.get_children():
		pages_box.remove_child(child)
		child.queue_free()
	var found := 0
	for i in GameData.SECRET_PAGES.size():
		var unlocked := GameData.collected_secrets.has(i)
		if unlocked:
			found += 1
		var scrap := Scrap.new()
		scrap.collected = unlocked
		scrap.edge_seed = 1000 + i * 31   # every tear looks different but stays the same each time
		scrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 80.0
		if unlocked:
			label.text = GameData.SECRET_PAGES[i]
			label.add_theme_color_override("font_color", INK)
		else:
			label.text = "?"   # remove this line for completely empty pieces
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.15))
		scrap.add_child(label)
		pages_box.add_child(scrap)
	counter.text = "%d / %d" % [found, GameData.SECRET_PAGES.size()]


func close() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
