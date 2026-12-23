shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.2;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.5, 1.0, 1.0);
uniform float angle = 0.0;
uniform float pixels = 72.0;
uniform float seed = 0.0;

const float RAYS = 11.0;

void fragment() {
	vec2 p = (floor(UV * pixels) + 0.5) / pixels * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x);
	float slot = (turn - angle) / TAU * RAYS;
	float ray = floor(slot + 0.5);
	float key = mod(ray, RAYS);
	float away = abs(slot - ray) * TAU / RAYS * r;
	float axis = pow(abs(cos(turn - angle)), 3.0);
	float front = 1.0 - pow(1.0 - progress, 4.0);
	float long = (0.45 + 0.3 * hash(vec2(key, seed)) + 0.25 * axis) * front;
	float tail = long * smoothstep(0.12, 0.9, progress);
	float at = clamp((r - tail) / max(long - tail, 0.001), 0.0, 1.0);
	float thick = 0.13 * (1.0 - progress) * min(at * 5.0 + 0.25, 1.0) * (1.0 - at);
	float ball = (1.0 - smoothstep(0.0, 0.35, progress)) * 0.42 * (0.4 + front);
	float inside = max(step(away, thick) * step(tail, r) * step(r, long), step(r, ball));
	float heat = max(1.0 - away / max(thick, 0.001) - progress * 0.7, step(r, ball * 0.8));
	vec3 color = heat > 0.35 ? core_color.rgb * 2.2 : heat > -0.1 ? mid_color.rgb * 1.5 : edge_color.rgb;
	COLOR = vec4(color, inside);
}
