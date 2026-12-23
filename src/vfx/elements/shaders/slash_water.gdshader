shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/elements/arc.gdshaderinc"

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.1, 0.8, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.05, 0.2, 1.0, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = centered(UV);
	float r = length(p);
	float along = arc_along(p);
	float u = arc_u(along);
	float point = pow(clamp(u / 0.5, 0.0, 1.0), 1.1) * pow(clamp((1.0 - u) / 0.42, 0.0, 1.0), 1.25);
	float reach_in = mix(OUTER, OUTER * 0.2, point);
	float reach_out = OUTER + 0.09 * point;
	float drift = along - progress * 0.25;
	float brush = noise(vec2(drift * 16.0 + seed, r * 30.0)) * 0.55 + noise(vec2(drift * 38.0 + seed, r * 62.0)) * 0.3 + noise(vec2(drift * 90.0, r * 80.0)) * 0.15;
	float inward = smoothstep(OUTER * 0.25, OUTER, r);
	float outside = 1.0 - smoothstep(OUTER, OUTER + 0.09, r);
	float density = mix(0.2, 0.66, inward * inward) * outside * (1.0 - 0.75 * progress);
	float strokes = smoothstep(1.0 - density, 1.0 - density + 0.05, brush + 0.12);
	float rim = step(abs(r - OUTER), 0.032 * point * (1.0 - 0.6 * progress) * (0.5 + brush)) * step(progress * 0.9, brush + 0.25);
	float speck = step(0.93 + progress * 0.04, hash(floor(vec2(along * 150.0, r * 46.0)) + seed)) * outside * inward;
	float solid = max(max(strokes, rim), speck) * step(reach_in, r + (brush - 0.5) * 0.08) * step(r, reach_out) * step(0.0, u) * step(u, 1.0);
	float white = clamp(rim + smoothstep(0.55, 0.75, brush) * inward, 0.0, 1.0);
	vec3 albedo = mix(mix(edge_color.rgb, mid_color.rgb, inward) * 1.4, core_color.rgb * energy, white);
	COLOR = vec4(albedo, solid * step(r, 0.99) * (1.0 - smoothstep(0.8, 1.0, progress)));
}
