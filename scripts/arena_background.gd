extends Sprite2D

@export var arena: Area2D          # an Area2D with a RectangleShape2D: gives the position (and the size, unless the option below is ticked)
@export var feather: float = 96.0  # width of the soft edge in pixels
@export var use_inspector_scale: bool = false   # true = keep the Scale you set in the Inspector; the zone only gives the position
@export var smooth: bool = false                # true = smooth filtering (big pictures scaled down); false = crisp pixels

const FEATHER_SHADER := """
shader_type canvas_item;
uniform vec2 feather_uv = vec2(0.1, 0.1);
void fragment() {
	float ax = smoothstep(0.0, feather_uv.x, UV.x) * smoothstep(0.0, feather_uv.x, 1.0 - UV.x);
	float ay = smoothstep(0.0, feather_uv.y, UV.y) * smoothstep(0.0, feather_uv.y, 1.0 - UV.y);
	COLOR.a *= ax * ay;
}
"""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if smooth else CanvasItem.TEXTURE_FILTER_NEAREST
	centered = true
	if arena == null or texture == null:
		push_warning("ArenaBackground: assign the 'Arena' node and a texture")
		return

	for c in arena.get_children():
		if c is CollisionShape2D and c.shape is RectangleShape2D:
			var size: Vector2 = c.shape.size * c.global_scale
			global_position = c.global_position
			var k: float
			if use_inspector_scale:
				k = global_scale.x   # your own scale, untouched
			else:
				# The picture is a bit larger than the rectangle: the soft edge lives outside it
				var padded := size + Vector2(feather, feather) * 2.0
				k = max(padded.x / texture.get_width(), padded.y / texture.get_height())
				global_scale = Vector2(k, k)
			_apply_feather(k)
			return
	push_warning("ArenaBackground: no RectangleShape2D found in the arena node")


func _apply_feather(k: float) -> void:
	if feather <= 0.0:
		return
	var shader := Shader.new()
	shader.code = FEATHER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("feather_uv", Vector2(
		feather / (texture.get_width() * k),
		feather / (texture.get_height() * k)))
	material = mat
