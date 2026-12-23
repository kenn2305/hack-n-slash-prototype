shader_type canvas_item;
render_mode unshaded, blend_add;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.1, 0.8, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.05, 0.2, 1.0, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;
uniform float lines = 13.0;

void fragment() {
	float row = floor(UV.y * lines);
	float pick = hash(vec2(row, seed));
	float middle = 1.0 - abs((row + 0.5) / lines - 0.5) * 2.0;
	float head = clamp(progress / 0.25, 0.0, 1.0) * mix(0.8, 1.0, middle);
	float tail = clamp((progress - 0.12) / 0.88, 0.0, 1.0) * mix(1.5, 1.0, middle * pick) + pick * 0.25 * (1.0 - middle);
	float u = (UV.x - tail) / max(head - tail, 0.001);
	float inside = step(0.0, u) * step(u, 1.0) * step(tail, head);
	float thick = middle * smoothstep(0.0, 0.7, u) * (1.0 - smoothstep(0.9, 1.0, u)) * (0.35 + 0.65 * pick);
	float across = abs(fract(UV.y * lines) - 0.5) * 2.0;
	float line = inside * step(across, thick) * step(0.35, pick + middle * 0.5);
	vec3 albedo = mix(edge_color.rgb, mid_color.rgb * 1.3, smoothstep(0.2, 0.6, u));
	albedo = mix(albedo, core_color.rgb * energy, smoothstep(0.65, 1.0, u) * middle);
	COLOR = vec4(albedo, line * (1.0 - progress * 0.6));
}
