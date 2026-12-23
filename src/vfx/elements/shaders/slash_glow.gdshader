shader_type canvas_item;
render_mode unshaded, blend_add;

#include "res://src/vfx/elements/arc.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.25, 1.0);
uniform float strength = 0.9;

void fragment() {
	vec2 p = centered(UV);
	float r = length(p);
	float u = arc_u(arc_along(p));
	float ends = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.88, 1.04, u));
	float spread = 0.07 + width * 0.3;
	float falloff = exp(-pow(abs(r - OUTER * (1.0 - width * 0.3)) / spread, 2.0));
	vec3 albedo = color.rgb;
	COLOR = vec4(albedo, falloff * ends * (1.0 - smoothstep(0.85, 1.0, r)) * strength * pow(1.0 - progress, 1.5));
}
