shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0, 0.9, 0.5, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 edge_color : source_color = vec4(0.75, 0.08, 0.03, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;
	float n = fbm(vec2(x * 2.4 + seed, y * 2.6 - TIME * 2.2));
	float sway = (noise(vec2(seed, y * 2.0 - TIME * 1.6)) - 0.5) * 0.7 * y;
	float wide = 0.72 * sqrt(max(1.0 - y, 0.0)) * smoothstep(-0.12, 0.18, y);
	float life = smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.65, 1.0, progress));
	float heat = (1.0 - abs(x + sway) / max(wide, 0.02)) * 0.8 + (n - 0.5) * 1.3 * (0.35 + y) - y * 0.3 - (1.0 - life) * 1.1;
	vec3 albedo = heat > 0.5 ? core_color.rgb * energy : (heat > 0.27 ? mid_color.rgb * 1.5 : edge_color.rgb);
	COLOR = vec4(albedo, step(0.1, heat));
}
