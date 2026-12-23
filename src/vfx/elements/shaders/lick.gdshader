shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform vec4 core_color : source_color = vec4(1.0, 0.9, 0.42, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.42, 0.03, 1.0);
uniform vec4 edge_color : source_color = vec4(0.8, 0.09, 0.01, 1.0);
uniform float energy = 2.4;
varying flat float seed;

void vertex() {
	seed = mod(float(INSTANCE_ID) * 3.71, 29.0);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float bend = (noise(vec2(p.y * 1.4 + seed, TIME * 2.0)) - 0.5) * 0.9 * (p.y + 1.0) * 0.5;
	float taper = mix(0.42, 0.03, smoothstep(-0.6, 0.95, p.y)) * smoothstep(-1.0, -0.6, p.y);
	float heat = 1.0 - abs(p.x + bend) / max(taper, 0.01);
	heat += (fbm(vec2(p.x * 3.0 + seed, p.y * 2.2 - TIME * 4.0)) - 0.5) * 1.1 - (1.0 - tint.a) * 1.2;
	vec3 color = mix(edge_color.rgb, mid_color.rgb * 1.5, smoothstep(0.1, 0.35, heat));
	vec3 albedo = mix(color, core_color.rgb * energy, smoothstep(0.45, 0.8, heat));
	COLOR = vec4(albedo, smoothstep(0.04, 0.14, heat));
}
