shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform int style = 0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 frost_color = vec3(0.8, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.4, 0.9, 1.0);
const float UNIT = 32.0;

void fragment() {
	float inside = texture(TEXTURE, UV).a;
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) / TEXTURE_PIXEL_SIZE / UNIT;
	float rim = pow(1.0 - clamp(texture(NORMAL_TEXTURE, UV).z * 2.0 - 1.0, 0.0, 1.0), 2.0);
	float fade = 1.0 - smoothstep(0.55, 1.0, progress);
	vec3 color = mid_color.rgb;
	float cover = 0.0;
	if (style == 0) {
		float lines = step(0.62, noise(vec2(q.x * 1.5 - progress * 9.0, q.y * 16.0)));
		color = mix(mid_color.rgb, core_color.rgb * 1.3, lines);
		cover = max(lines * 0.8, rim * 0.6) * fade;
	} else if (style == 1) {
		float flow = noise(vec2(q.x * 11.0, q.y * 2.4 + TIME * 2.6));
		float runs = step(0.6, flow);
		color = mix(edge_color.rgb * 0.9, core_color.rgb, max(runs, smoothstep(0.5, 0.9, rim)));
		cover = max(0.42, max(runs * 0.85, rim * 0.8)) * fade;
	} else if (style == 2) {
		vec2 cell = voronoi(q * 5.5);
		float seams = 1.0 - smoothstep(0.03, 0.09, cell.x);
		color = mix(mix(mid_color.rgb, frost_color, cell.y), core_color.rgb * 1.5, max(seams, rim * 0.8));
		cover = 0.88 * step(progress, 0.93) * step(q.y / 2.8, progress * 9.0);
	} else if (style == 3) {
		float n = fbm(vec2(q.x * 4.0, q.y * 3.2 - TIME * 2.2));
		float hot = smoothstep(0.5 + progress * 0.25, 0.72 + progress * 0.25, n + rim * 0.12);
		color = mix(vec3(0.07, 0.03, 0.02), mix(mid_color.rgb * 1.4, core_color.rgb * 1.8, smoothstep(0.55, 1.0, hot)), hot);
		cover = max(hot, 0.62) * fade;
	} else {
		vec2 cell = voronoi(q * 4.2 + vec2(0.0, TIME * 0.1));
		float hot = 1.0 - smoothstep(0.03, mix(0.45, 0.12, progress), cell.x);
		color = mix(vec3(0.05, 0.02, 0.02), mix(mid_color.rgb * 1.6, core_color.rgb * 2.0, smoothstep(0.6, 1.0, hot)), hot);
		cover = 0.92 * fade;
	}
	float flash = 1.0 - smoothstep(0.0, 0.07, progress);
	COLOR = vec4(mix(color, mix(mid_color.rgb, core_color.rgb, 0.5) * 1.3, flash), clamp(max(cover, flash), 0.0, 1.0) * inside);
}
