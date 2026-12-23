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
	float w = width * OUTER * arc_body(u);
	float strands = noise(vec2(along * 9.0 - progress * 4.0 + seed, r * 26.0)) * 0.65 + noise(vec2(along * 22.0 - progress * 7.0 + seed, r * 44.0)) * 0.35;
	float band = (r - (OUTER - w)) / max(w, 0.015);
	float heat = 1.0 - abs(band - 0.7) / 0.62;
	heat += (strands - 0.5) * 1.5 - progress * 0.55;
	float lick = noise(vec2(along * 13.0 + seed, 2.0));
	float wisp = step(abs(r - OUTER - 0.05 - 0.1 * lick), 0.018 * sin(clamp(u, 0.0, 1.0) * 3.1416)) * step(0.55, noise(vec2(along * 8.0 + seed, 9.0)));
	heat = max(heat * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.92, 1.0, u)), wisp * 0.4);
	vec3 albedo = heat > 0.78 ? core_color.rgb * energy * 0.6 : (heat > 0.4 ? mid_color.rgb * 1.5 : edge_color.rgb * 1.2);
	COLOR = vec4(albedo, step(0.16, heat) * step(0.0, u) * step(u, 1.0) * step(r, 0.99));
}
