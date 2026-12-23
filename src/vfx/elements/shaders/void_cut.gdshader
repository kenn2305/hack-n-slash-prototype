shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.75, 0.93, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.43, 0.76, 0.95, 1.0);
uniform vec2 size = vec2(280.0, 64.0);
uniform float wide = 9.5;
uniform float seed = 0.0;

void fragment() {
	vec2 p = floor(UV * size) + 0.5;
	float head = (1.0 - pow(1.0 - clamp(progress / 0.14, 0.0, 1.0), 2.0)) * size.x;
	float open = smoothstep(0.04, 0.24, progress) * 0.75 + 0.25;
	float fade = smoothstep(0.5, 1.0, progress);
	vec4 color = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		float side = float(i) - 1.0;
		float from = size.x * (0.01 + 0.16 * abs(side) + 0.09 * side);
		float to = size.x * (0.99 - 0.13 * abs(side) + 0.09 * side);
		float along = (p.x - from) / (to - from);
		if (along <= 0.0 || along >= 1.0 || p.x > head) {
			continue;
		}
		float bow = (along - 0.5) * (along - 0.5) * 4.0 - 1.0;
		float across = p.y - size.y * 0.5 - side * 15.0 * (1.0 + 0.3 * bow) - bow * 5.0 - (noise(vec2(p.x * 0.03 + seed, side * 7.0)) - 0.5) * 2.0;
		float body = pow(along, 1.3) * pow(1.0 - along, 0.8) * 3.6;
		float half_width = body * (i == 1 ? wide : wide * 0.24) * open * (1.0 - fade * 0.8);
		float torn = noise(vec2((p.x + across * 2.5) * 0.07 + seed, side * 5.0 + across * 0.12 + progress * 2.0)) - fade * 1.05;
		float d = abs(across) - half_width;
		if (d > 1.2 || half_width < 0.35 || torn < -0.02) {
			continue;
		}
		float mist = fbm(vec2(p.x * 0.05 - progress * 5.0, across * 0.16 + seed));
		if (d > 0.0) {
			color = vec4(edge_color.rgb, 1.0);
		} else if (d > -1.6) {
			color = vec4(core_color.rgb * 2.2, 1.0);
		} else {
			color = mist > 0.62 ? vec4(core_color.rgb * 1.8, 1.0) : mist > 0.45 ? vec4(mid_color.rgb, 1.0) : vec4(edge_color.rgb, 1.0);
		}
	}
	COLOR = color;
}
