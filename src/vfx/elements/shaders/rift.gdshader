shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.0, 0.02, 1.0);
uniform vec4 dark_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 size = vec2(160.0, 160.0);
uniform vec2 angles = vec2(-0.9, -0.9);
uniform float reach = 60.0;
uniform float wide = 11.0;
uniform float seed = 0.0;

float zigzag(float x, float key) {
	float i = floor(x);
	return mix(hash(vec2(i, key)), hash(vec2(i + 1.0, key)), fract(x)) - 0.5;
}

float tear(vec2 p, float angle, float open) {
	vec2 way = vec2(cos(angle), sin(angle));
	float along = dot(p, way) / reach;
	float across = dot(p, vec2(-way.y, way.x)) + zigzag(along * reach * 0.069 + seed, 3.0 + angle) * 7.0;
	float body = max(1.0 - abs(along), 0.0);
	float side = across > 0.0 ? 1.0 : 5.0;
	float edge = pow(body, 0.75) * wide * open * (1.0 + zigzag(along * reach * 0.155 + seed, side) * 1.1);
	return body > 0.0 ? abs(across) - edge : 40.0;
}

void fragment() {
	vec2 p = floor((UV - 0.5) * size) + 0.5;
	float grow = 1.0 - pow(1.0 - clamp(progress / 0.07, 0.0, 1.0), 3.0);
	float shut = smoothstep(0.72, 1.0, progress);
	float open = grow * (1.0 + 0.5 * exp(-progress * 22.0)) * (1.0 - shut) * (1.0 + 0.08 * sin(progress * 70.0));
	float d = min(tear(p, angles.x, open), tear(p, angles.y, open));
	float alive = step(0.03, open);
	float line = mix(1.0, 2.2, exp(-progress * 9.0));
	vec2 spin = mat2(vec2(cos(progress), sin(progress)), vec2(-sin(progress), cos(progress))) * p;
	float mist = fbm(spin * 0.07 + vec2(seed, -progress * 3.0));
	vec2 cell = floor(p / 5.0);
	float star = step(0.93, hash(cell + seed)) * step(length(p - (cell + 0.5) * 5.0), 0.8);
	float crack = voronoi(p * 0.045 + seed).x;
	float near = 1.0 - smoothstep(0.0, 17.0 * open + 1.0, d);
	vec4 color = vec4(0.0);
	if (d < 0.0) {
		color = dark_color;
		if (mist > 0.65 && d < -2.0) {
			color = vec4(mid_color.rgb, 1.0);
		}
		if (star > 0.5 && d < -2.0) {
			color = vec4(core_color.rgb * 1.6, 1.0);
		}
	} else if (d < line) {
		color = vec4(core_color.rgb * 2.0, 1.0);
	} else if (d < line + 1.6) {
		color = vec4(mid_color.rgb * 1.6, 1.0);
	} else if (crack < 0.035 && near > 0.25) {
		color = vec4(near > 0.6 ? mid_color.rgb * 1.3 : dark_color.rgb, 1.0);
	}
	COLOR = vec4(color.rgb, color.a * alive);
}
