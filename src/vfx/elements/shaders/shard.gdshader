shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform vec4 white_color : source_color = vec4(1.0);
uniform vec4 body_color : source_color = vec4(0.36, 0.96, 1.0, 1.0);
uniform float white_energy = 1.5;
varying flat float seed;

void vertex() {
	seed = mod(float(INSTANCE_ID) * 3.71, 29.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float slot = (atan(p.y, p.x) / TAU + 0.5) * 5.0;
	float side = floor(slot);
	float low = mix(0.55, 1.0, hash(vec2(side, seed)));
	float high = mix(0.55, 1.0, hash(vec2(mod(side + 1.0, 5.0), seed)));
	vec2 a = vec2(cos((side / 5.0 - 0.5) * TAU), sin((side / 5.0 - 0.5) * TAU)) * low;
	vec2 b = vec2(cos(((side + 1.0) / 5.0 - 0.5) * TAU), sin(((side + 1.0) / 5.0 - 0.5) * TAU)) * high;
	float inside = step(0.0, (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x));
	float white = step(0.6, hash(vec2(side + 3.0, seed)));
	COLOR = vec4(mix(body_color.rgb, white_color.rgb * white_energy, white), inside);
}
