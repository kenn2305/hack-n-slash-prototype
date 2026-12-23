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
	float gone = 1.0 - tint.a;
	float edge = length(p) + (noise(vec2(atan(p.y, p.x) * 1.6, seed)) - 0.5) * 0.16;
	float hollow = length(p - vec2(0.35, 0.3) * (0.4 + gone)) ;
	float lit = step(length(p - vec2(-0.16, -0.2)), 0.68);
	float high = step(length(p - vec2(-0.3, -0.36)), 0.36);
	vec3 albedo = tint.rgb * (0.62 + 0.3 * lit + 0.28 * high);
	COLOR = vec4(albedo, step(edge, 0.92) * step(gone * 1.75, hollow + 0.25) * 0.86);
}
