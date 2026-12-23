shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.5, 1.0, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;
uniform float lines = 11.0;

void fragment() {
	float bend = sin(UV.x * 5.0 + seed) * 0.05 * UV.x;
	float y = UV.y + bend;
	float row = floor(y * lines);
	float pick = hash(vec2(row, floor(seed)));
	float middle = clamp(1.0 - abs((row + 0.5) / lines - 0.5) * 2.0, 0.0, 1.0);
	float late = pick * 0.15 * (1.0 - middle);
	float head = (1.0 - pow(1.0 - clamp((progress - late) / 0.45, 0.0, 1.0), 3.0)) * mix(0.55, 1.0, middle * 0.6 + pick * 0.4);
	float tail = pow(clamp((progress - 0.1) / 0.9, 0.0, 1.0), 0.8) * mix(1.0, 0.8, pick);
	float u = (UV.x - tail) / max(head - tail, 0.001);
	float live = step(0.0, u) * step(u, 1.0) * step(tail, head);
	float thick = smoothstep(0.0, 0.75, u) * (1.0 - smoothstep(0.82, 1.0, u)) * (0.3 + 0.7 * pick) * (0.5 + 0.5 * middle);
	float across = abs(fract(y * lines) - 0.5) * 2.0;
	float line = live * step(across, thick) * step(0.25, pick + middle * 0.4);
	float heart = step(across, thick * 0.45);
	vec3 color = mix(edge_color.rgb, mid_color.rgb * 1.3, max(heart, step(0.6, pick)));
	color = mix(color, core_color.rgb * energy, heart * step(0.55, u) * step(0.35, middle));
	COLOR = vec4(color, line * step(0.0, y) * step(y, 1.0));
}
