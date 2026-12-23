shader_type canvas_item;
render_mode unshaded;

uniform float energy = 2.2;
uniform bool round_shape = false;

void fragment() {
	float inside = round_shape ? step(length(UV - 0.5), 0.5) : 1.0;
	COLOR = vec4(COLOR.rgb * energy, COLOR.a * inside);
}
