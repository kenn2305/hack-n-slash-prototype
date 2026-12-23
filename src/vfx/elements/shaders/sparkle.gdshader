shader_type canvas_item;
render_mode unshaded;

uniform float energy = 2.5;
uniform bool plus = false;
varying flat float seed;

void vertex() {
	seed = mod(float(INSTANCE_ID), 31.0);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = abs(UV - 0.5) * 2.0;
	float star = step(sqrt(p.x) + sqrt(p.y), 1.0);
	float cross_shape = step(min(p.x, p.y), 0.24) * step(max(p.x, p.y), 0.85);
	vec3 albedo = tint.rgb * energy;
	COLOR = vec4(albedo, (plus ? cross_shape : star) * step(0.25, fract(TIME * 4.0 + seed * 0.37)));
}
