shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/elements/arc.gdshaderinc"

uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.5, 1.0, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;
uniform float strands = 34.0;

void fragment() {
	vec2 p = centered(UV);
	float r = length(p);
	float along = arc_along(p);
	float u = arc_u(along);
	float live = step(0.0, u) * step(u, 1.0);
	float moon = pow(clamp(u, 0.0, 1.0), 0.85) * pow(clamp((1.0 - u) / 0.3, 0.0, 1.0), 0.8);
	float w = max(width * 1.35 * OUTER * moon * (1.0 - 0.45 * progress), 0.003);
	float depth = (OUTER - r) / w;

	float row = floor(r * strands + along * 1.5);
	float across = abs(fract(r * strands + along * 1.5) - 0.5) * 2.0;
	float pick = hash(vec2(row, floor(seed)));
	float reach = smoothstep(pick * 0.75 * clamp(depth, 0.0, 1.0), pick * 0.75 * clamp(depth, 0.0, 1.0) + 0.2, u);
	float torn = step(progress * 1.15 - 0.2, noise(vec2(along * 9.0 + seed, row * 3.7)));
	float inside = step(0.0, depth) * step(depth, 1.0) * live;

	float body = inside * step(depth, 0.7 - progress * 0.6) * step(0.12, u);
	float strand = inside * step(across, 0.75 * reach * (1.0 - depth * 0.5)) * torn;
	float rim = live * step(abs(depth - 0.05) * w, 0.022 * moon) * torn;
	float gap = r - OUTER - 0.05 - 0.07 * noise(vec2(along * 3.0 + seed, 5.0));
	float wisp = live * step(abs(gap), 0.012 * moon) * step(0.5, noise(vec2(along * 6.0 + seed, 9.0)));

	vec3 color = mix(edge_color.rgb, mid_color.rgb, step(depth, 0.24) * step(0.3, u));
	color = mix(color, mid_color.rgb * 1.3, max(strand * step(0.35, pick), wisp));
	color = mix(color, core_color.rgb * energy, max(rim, strand * step(0.8, pick) * step(0.35, u)));
	COLOR = vec4(color, max(max(body, strand), max(rim, wisp)) * step(r, 0.99));
}
