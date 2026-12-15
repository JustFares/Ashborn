extends Label
@export var strike_offset: float = 0.0
@onready var strike: ColorRect = $StrikeLine

var tween: Tween

func _ready() -> void:
	text = GameData.get_objective()
	strike.visible = false
	GameData.objective_changed.connect(_on_objective_changed)

func _on_objective_changed() -> void:
	var new_text: String = GameData.get_objective()
	if new_text == text:
		return

	if tween:
		tween.kill()
	modulate.a = 1.0

	# Measure the current text so the strike line fits it exactly
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

	var line_height: float = font.get_height(font_size)
	strike.position = Vector2(size.x - text_width, line_height / 2.0 + strike_offset)
	strike.size = Vector2(0.0, 2.0)
	strike.visible = true

	tween = create_tween()
	tween.tween_property(strike, "size:x", text_width, 0.25)   # line draws across the text
	tween.tween_interval(0.4)                                   # short pause
	tween.tween_property(self, "modulate:a", 0.0, 0.25)         # fade out
	tween.tween_callback(func():
		text = new_text
		strike.visible = false)
	tween.tween_property(self, "modulate:a", 1.0, 0.25)         # fade in
