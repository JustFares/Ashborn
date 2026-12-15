extends PointLight2D

@export var light_color := Color(1.0, 0.75, 0.4)   # warm orange by default
@export var light_energy: float = 0.8
@export var radius_px: float = 90.0                # size of the glow in pixels
@export var flicker_amount: float = 0.0            # 0 = steady, 0.2 = candle
@export var flicker_speed: float = 8.0
@export var only_in_dark_scenes: bool = true       # hidden in scenes without a CanvasModulate

var t := 0.0


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(0, 0, 0, 0))

	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256

	texture = tex
	texture_scale = radius_px * 2.0 / 256.0
	color = light_color
	energy = light_energy

	t = randf() * 100.0   # every flame flickers differently
	set_process(flicker_amount > 0.0)

	if only_in_dark_scenes:
		visible = get_tree().current_scene.find_child("CanvasModulate", true, false) != null


func _process(delta: float) -> void:
	t += delta * flicker_speed
	energy = light_energy + (sin(t) * 0.5 + sin(t * 2.3) * 0.5) * flicker_amount
