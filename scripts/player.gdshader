shader_type canvas_item;

uniform vec4 old_color_1 : source_color;
uniform vec4 new_color_1 : source_color;

uniform vec4 old_color_2 : source_color;
uniform vec4 new_color_2 : source_color;

uniform vec4 old_color_3 : source_color;
uniform vec4 new_color_3 : source_color;

void fragment() {
	vec4 color = texture(TEXTURE, UV);

	if (distance(color.rgb, old_color_1.rgb) < 0.01) {
		color.rgb = new_color_1.rgb;
	}
	else if (distance(color.rgb, old_color_2.rgb) < 0.01) {
		color.rgb = new_color_2.rgb;
	}
	else if (distance(color.rgb, old_color_3.rgb) < 0.01) {
		color.rgb = new_color_3.rgb;
	}

	COLOR = color;
}