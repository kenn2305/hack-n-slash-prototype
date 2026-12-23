shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

varying flat float seed;

void vertex() {
	seed = mod(float(INSTANCE_ID) * 3.71, 29.0);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = mat2(vec2(cos(seed), sin(seed)), vec2(-sin(seed), cos(seed))) * p;
	float n = fbm(q * 1.7 + seed + vec2(0.0, TIME * 0.4));
	float shape = pow(clamp(1.0 - length(p), 0.0, 1.0), 1.4) * 1.7 * smoothstep(0.32, 0.75, n);
	vec3 albedo = tint.rgb * (0.7 + n * 0.5);
	COLOR = vec4(albedo, shape * tint.a * 0.55);
}
