shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/elements/arc.gdshaderinc"

uniform vec4 core_color : source_color = vec4(1.0, 0.9, 0.42, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.42, 0.03, 1.0);
uniform vec4 edge_color : source_color = vec4(0.8, 0.09, 0.01, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = centered(UV);
	float r = length(p);
	float along = arc_along(p);
	float drawn = 1.0 - pow(1.0 - clamp(progress / 0.2, 0.0, 1.0), 2.0);
	float t = clamp(along / max(drawn, 0.001), 0.0, 1.0);
	float moon = pow(max(sin(t * 3.14159), 0.0), 1.15) * mix(0.8, 1.15, t);
	float w = max(width * OUTER * moon, 0.004);
	float depth = (OUTER - r) / w;

	float drag = along + max(depth, -0.6) * 0.13;
	float big = fbm(vec2(drag * 7.0 + seed - progress * 1.2, depth * 1.1 + seed));
	float fine = fbm(vec2(drag * 21.0 + seed - progress * 3.0, depth * 2.6 - TIME * 1.5));
	float lick = noise(vec2((along + (r - OUTER) * 1.6) * 24.0 + seed, 2.0 + progress * 2.0));

	float burn = progress * 1.1 - 0.12 + (1.0 - along) * 0.35 * progress;
	float inside = 1.0 - smoothstep(0.35, 1.05, depth);
	float heat = inside * (0.62 + big * 0.75) + (fine - 0.5) * 0.7 * smoothstep(1.35, 0.8, depth) - max(burn, 0.0) - smoothstep(1.0, 1.35, depth);
	float outside = -depth * w;
	float tongue = pow(lick, 2.2) * 0.2 * moon * (1.0 - progress * 0.5);
	heat = depth < 0.0 ? (1.0 - outside / max(tongue, 0.003)) * 0.62 - burn * 0.8 : heat;

	float blade = 1.0 - smoothstep(0.6, 1.0, abs(depth - 0.12) * w / max(0.034 * moon * (1.0 - smoothstep(0.35, 0.75, progress)), 0.0001));
	vec3 color = mix(edge_color.rgb, mid_color.rgb * 1.5, smoothstep(0.1, 0.34, heat));
	color = mix(color, core_color.rgb * energy, smoothstep(0.42, 0.75, heat));
	vec3 albedo = mix(color, vec3(1.0) * energy, blade);
	COLOR = vec4(albedo, max(smoothstep(0.06, 0.14, heat), blade) * step(0.0, along) * step(along, min(drawn, 1.0)) * step(r, 0.99));
}
