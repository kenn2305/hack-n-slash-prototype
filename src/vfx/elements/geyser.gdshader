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
	float rise = 1.0 - pow(1.0 - clamp(progress / 0.25, 0.0, 1.0), 3.0);
	float n = fbm(vec2(x * 3.0 + seed, y * 4.0 - TIME * 7.0));
	float top = rise * (0.82 + 0.2 * noise(vec2(x * 5.0 + seed, TIME * 6.0)));
	float wide = mix(0.62, 0.3, smoothstep(0.0, 0.3, y)) + 0.3 * smoothstep(0.55, 1.0, y / max(rise, 0.01));
	float heat = 1.0 - abs(x) / (wide * (0.55 + n * 0.9));
	heat -= max(progress - 0.4, 0.0) * 2.1 * (0.4 + n);
	heat = min(heat, (top - y) * 5.0);
	vec2 cell = voronoi(vec2(x * 4.0 + seed, y * 7.0 - TIME * 5.0));
	float crust = smoothstep(0.12, 0.22, cell.x) * step(heat, 0.42) * step(0.45, cell.y);
	vec3 color = heat > 0.52 ? core_color.rgb * energy : (heat > 0.26 ? mid_color.rgb * 1.6 : edge_color.rgb * 1.2);
	vec3 albedo = mix(color, vec3(0.06, 0.02, 0.02), crust);
	COLOR = vec4(albedo, step(0.06, heat));
}
