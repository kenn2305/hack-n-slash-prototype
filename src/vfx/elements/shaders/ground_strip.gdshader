shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.3, 0.85, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.05, 0.4, 0.9, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;
uniform vec2 extents = vec2(3.0, 0.5);
uniform float origin : hint_range(-1.0, 1.0) = 0.0;
uniform float depth = 0.16;
uniform float open_time = 0.15;
uniform bool molten = false;

void fragment() {
	vec2 p = (floor((UV - 0.5) * 2.0 * extents * 32.0) + 0.5) / 32.0;
	float along = abs(p.x / extents.x - origin) / (1.0 + abs(origin));
	float open = 1.0 - pow(1.0 - clamp(progress / open_time, 0.0, 1.0), 2.0);
	float ends = 1.0 - smoothstep(0.55, 1.0, abs(p.x) / extents.x);
	float shown = step(along, open) * step(0.001, ends);
	float fade = 1.0 - smoothstep(0.55, 1.0, progress);
	float grain = noise(vec2(p.x * 5.0 + seed, 3.0));
	float body = shown * step(0.0, p.y) * step(p.y, depth * ends * (0.45 + 0.75 * grain) * fade);
	float vein = noise(vec2(p.x * 3.5 + seed + TIME * 0.25, p.y * 16.0 + seed));
	float cool = smoothstep(0.1, 0.9, progress);
	float hot = molten ? smoothstep(0.3 + cool * 0.35, 0.6 + cool * 0.3, vein) : 1.0 - smoothstep(0.0, depth, p.y);
	vec3 bright = mix(mid_color.rgb * 1.3, core_color.rgb * energy, smoothstep(0.55, 1.0, hot) * (1.0 - cool * 0.7));
	vec3 albedo = mix(molten ? vec3(0.05, 0.02, 0.025) : edge_color.rgb, bright, hot);
	float glow = shown * ends * step(p.y, 0.0) * exp(p.y * 9.0) * fade * 0.55;
	COLOR = vec4(albedo * body + mid_color.rgb * glow, body);
}
