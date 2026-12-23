shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.4;
uniform vec4 core_color : source_color = vec4(1.0);
uniform vec4 mid_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.5, 1.0, 1.0);
uniform vec4 dark_color : source_color = vec4(0.2, 0.4, 0.7, 1.0);
uniform float energy = 2.0;
uniform float seed = 0.0;

const float HEAD_TIME = 0.16;

varying float slot;

void vertex() {
	slot = COLOR.r * 2.0;
}

void fragment() {
	float along = UV.x;
	float head = 1.0 - pow(1.0 - clamp(progress / HEAD_TIME, 0.0, 1.0), 2.0);
	float fade = smoothstep(0.2, 1.0, progress);
	float body = pow(clamp(along, 0.0, 1.0), 1.0) * pow(clamp(1.0 - along, 0.0, 1.0), 0.85) * 3.05;
	float into = UV.y / max(body * 0.8, 0.004);
	vec2 flow = vec2(along * 6.0 - progress * 2.2 + seed, into * 2.0 + slot * 7.0);
	float smoke = fbm(flow);
	float thread = 1.0 - abs(noise(flow * vec2(2.2, 2.6) + 11.0) - 0.5) * 9.0;
	float rim = 1.0 - into / mix(0.3, 0.12, fade);
	float heat = max(rim, -0.4) * 0.8 + (smoke - 0.3) * 1.5 * (1.2 - into * 0.8) + 0.34 * max(thread, 0.0) + 0.24 - fade * 0.5;
	float torn = smoke * 1.45 + 0.4 * max(rim, 0.0) - max(into - 0.25, 0.0) * 0.62 - fade * 0.55 - (1.0 - along) * fade * 0.35;
	vec4 color = dark_color;
	if (heat > 0.72) {
		color = vec4(core_color.rgb * energy, 1.0);
	} else if (heat > 0.4) {
		color = vec4(mid_color.rgb * mix(1.7, 1.1, fade), 1.0);
	} else if (heat > 0.16) {
		color = vec4(edge_color.rgb, 1.0);
	}
	float shown = step(along, head) * step(into, 1.5) * step(0.01, body) * max(step(0.12, torn), step(fade * 1.2, rim));
	COLOR = vec4(color.rgb, color.a * shown);
}
