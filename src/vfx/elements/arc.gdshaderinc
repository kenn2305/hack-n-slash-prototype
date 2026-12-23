#include "res://src/vfx/noise.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.3;
uniform float arc_from = 2.4;
uniform float arc_to = -1.2;
uniform float width = 0.4;

const float OUTER = 0.72;

vec2 centered(vec2 uv) {
	return vec2(uv.x - 0.5, 0.5 - uv.y) * 2.0;
}

float arc_along(vec2 p) {
	float span = arc_to - arc_from;
	return mod((atan(p.y, p.x) - arc_from) * sign(span), 6.2831853) / abs(span);
}

float arc_u(float along) {
	float head = 1.0 - pow(1.0 - clamp(progress / 0.28, 0.0, 1.0), 2.0);
	float tail = pow(clamp((progress - 0.12) / 0.88, 0.0, 1.0), 1.4);
	return (along - tail) / max(head - tail, 0.001);
}

float arc_body(float u) {
	return pow(clamp(u, 0.0, 1.0), 0.7) * (1.0 - smoothstep(0.86, 1.0, u)) * (1.0 - 0.6 * progress);
}
