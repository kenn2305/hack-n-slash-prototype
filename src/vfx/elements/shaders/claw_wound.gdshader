shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.5, 1.0, 1.0);
uniform vec2 center = vec2(0.5);
uniform vec2 size = vec2(48.0, 80.0);
uniform float angle = -0.9;
uniform float reach = 24.0;
uniform float gap = 8.0;
uniform float seed = 0.0;
uniform bool fuse = false;

void fragment() {
	vec2 p = floor((UV - center) * size) + 0.5;
	vec2 way = vec2(cos(angle), -sin(angle));
	float along = dot(p, way) / reach;
	float across = dot(p, vec2(-way.y, way.x)) + 3.0 * along * along;
	float slot = clamp(round(across / gap), -1.0, 1.0);
	along += slot * 0.12;
	float open = fuse ? 1.0 + 0.5 * smoothstep(0.7, 1.0, progress) : 1.0 - smoothstep(0.55, 1.0, progress);
	float wide = (1.0 - along * along) * 2.6 * open + (noise(vec2(along * 7.0 + seed, slot * 9.0)) - 0.5) * 1.6;
	float away = abs(across - slot * gap);
	float cut = step(abs(along), 1.0) * step(away, wide) * step(0.05, open);
	float hot = 1.0 - away / max(wide, 0.5) - (fuse ? 0.9 - step(0.5, fract(progress * progress * 6.0)) * progress * 1.4 : progress * 1.5);
	vec3 color = hot > 0.25 ? core_color.rgb * 2.2 : (hot > -0.35 ? mid_color.rgb * 1.5 : edge_color.rgb);
	COLOR = vec4(color, cut * step(0.5, texture(TEXTURE, UV).a));
}
