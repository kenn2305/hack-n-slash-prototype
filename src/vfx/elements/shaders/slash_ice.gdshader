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
	float slot = along * 20.0 + seed + r * 2.5;
	float needle = pow(1.0 - abs(fract(slot) - 0.5) * 2.0, 2.0) * hash(vec2(floor(slot), seed));
	float outer = OUTER * 0.95 + 0.26 * needle * smoothstep(0.05, 0.4, u) * (1.0 - progress);
	float inner = OUTER * 0.95 - w * (0.5 + 0.7 * hash(vec2(floor(slot), seed + 4.0)));
	float band = (r - inner) / max(outer - inner, 0.001);
	float solid = step(0.0, band) * step(band, 1.0) * step(0.0, u) * step(u, 1.0);
	float white = 1.0 - smoothstep(0.25, 0.75, abs(band - 0.45) * 2.0 + progress * 0.5);
	vec3 albedo = mix(mid_color.rgb * 1.3, core_color.rgb * energy, white);
	COLOR = vec4(albedo, solid * step(progress * 1.1 - 0.2, hash(vec2(floor(slot), 8.0))));
}
