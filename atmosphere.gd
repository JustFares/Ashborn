extends CanvasLayer

const VIGNETTE_STRENGTH := 0.55   # 0 = none, 1 = very dark edges
const VIGNETTE_SOFTNESS := 0.8

const SHADER_CODE := """
shader_type canvas_item;
uniform float strength = 0.55;
uniform float softness = 0.8;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.0, 0.8));
	float v = smoothstep(0.25, 0.25 + softness, d);
	COLOR = vec4(0.0, 0.0, 0.0, v * strength);
}
"""

var rect: ColorRect


func _ready() -> void:
	layer = 5   # above the world, below menus (raise it if it covers your HUD)
	process_mode = Node.PROCESS_MODE_ALWAYS

	var shader := Shader.new()
	shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("strength", VIGNETTE_STRENGTH)
	mat.set_shader_parameter("softness", VIGNETTE_SOFTNESS)

	rect = ColorRect.new()
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_vignette_visible(on: bool) -> void:
	rect.visible = on
