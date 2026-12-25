shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 core : source_color = vec4(1.0);
uniform vec4 mid : source_color = vec4(0.45, 0.8, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.08, 0.3, 0.9, 1.0);
uniform vec4 soot : source_color = vec4(0.6, 0.75, 0.95, 1.0);
uniform float night = 0.0;
uniform float energy = 2.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 3.1) * 0.2;
}

vec4 swoosh(vec2 at, float seed, float gone, float power) {
	float strand = noise(vec2(at.x * 2.5 + seed, at.y * 11.0 + seed)) * 0.6 + noise(vec2(at.x * 5.0 - seed, at.y * 23.0)) * 0.4;
	float torn = cloud(vec2(at.x * 7.0 - gone * 4.0 + seed, at.y * 2.6 + seed));
	float keep = at.x * 0.75 + torn * 0.6 - gone * 1.35;
	float body = smoothstep(0.0, 0.22, at.y - (1.0 - at.x) * 0.25 * torn) * smoothstep(1.0, 0.82, at.y + (1.0 - at.x) * 0.5 * torn);
	float cover = body * smoothstep(0.12, 0.2, keep);
	float line = smoothstep(0.16, 0.0, abs(at.y - 0.72)) * smoothstep(0.1, 0.8, at.x);
	float heat = clamp(line + smoothstep(0.62, 0.85, strand) * at.x * 0.8 + smoothstep(0.3, 0.13, keep) * 0.35 * (1.0 - gone), 0.0, 1.0);
	vec3 paint = mix(mix(deep.rgb, soot.rgb, night * smoothstep(0.75, 0.3, strand)), mid.rgb, smoothstep(0.3, 0.75, strand + heat * 0.5 - night * 0.26));
	paint = mix(paint, core.rgb * energy, heat * heat);
	float solid = mix(0.45, 0.92, night) * (1.0 - heat * 0.6);
	return vec4(paint * cover * power, cover * solid * power);
}

vec4 line_light(vec2 at, float power) {
	float near = 1.0 - abs(at.y * 2.0 - 1.0);
	float heat = near * power;
	return vec4(mix(mid.rgb, core.rgb, heat) * heat * energy, heat * 0.25);
}

vec4 spike(vec2 at, float dark, float gone, float power) {
	float side = abs(at.y * 2.0 - 1.0);
	float reach = min((at.x - gone) / 0.2, (1.0 - at.x) / 0.8);
	float edge = fwidth(side) + 0.02;
	float cover = smoothstep(0.0, edge, reach - side) * power;
	float rim = smoothstep(edge * 2.5, 0.0, reach - side);
	vec3 bright = mix(mid.rgb, core.rgb, 1.0 - at.x * 0.7) * mix(energy, 0.9, at.x);
	vec3 paint = mix(bright, mix(soot.rgb * 0.8, mid.rgb, rim * 0.8), dark);
	return vec4(paint * cover, cover * mix(0.6, 0.95, dark));
}

vec4 bubble(vec2 at, float seed, float gone, float power) {
	float far = length(at);
	float ray = noise(vec2(atan(at.y, at.x) * 5.0 + seed, far * 2.0 - gone * 3.0));
	float rim = smoothstep(0.80, 0.94, far) * smoothstep(1.0, 0.95, far);
	float open = gone * 1.15;
	float inside = smoothstep(open - 0.25, open, far * 0.7 + ray * 0.35) * smoothstep(1.0, 0.9, far);
	float heat = smoothstep(1.0 - gone, 0.0, far);
	vec3 paint = mix(mix(mid.rgb, soot.rgb, night * 0.7 * smoothstep(0.35, 0.75, ray)), core.rgb * energy, heat * heat * (1.0 - gone));
	float cover = (inside * (0.35 + 0.6 * heat) + rim * smoothstep(0.35, 0.7, ray + 0.25)) * power * (1.0 - gone * gone);
	return vec4(paint * cover, cover * mix(0.3, 0.75, night));
}

vec4 wisp(vec2 at, float seed, float gone, float power) {
	float wave = (noise(vec2(at.x * 2.0 - gone * 3.0, seed)) - 0.5) * 0.7 * (1.0 - at.x);
	float side = abs(at.y + wave);
	float body = cloud(vec2(at.x * 1.6 - gone * 2.0 + seed, at.y * 2.4)) + 0.5 - side * mix(2.6, 0.8, smoothstep(-1.0, 0.45, at.x)) - smoothstep(0.4, 1.0, at.x);
	float level = 0.5 + gone * 0.5;
	float cover = smoothstep(level, level + 0.05, body);
	float inner = smoothstep(level + 0.12, level + 0.32, body);
	vec3 paint = mix(mix(mid.rgb, deep.rgb, gone * 0.7), mix(mix(mid.rgb, core.rgb, 0.75), soot.rgb, night), inner);
	return vec4(paint * cover * power, cover * power * mix(0.7, 0.95, night));
}

vec4 smoke(vec2 at, float seed, float gone, float power) {
	float body = cloud(at * 1.4 + seed) + 0.45 - dot(at, at) * 0.8;
	float cover = smoothstep(0.35 + gone * 0.5, 0.75 + gone * 0.5, body) * smoothstep(1.0, 0.7, length(at)) * power;
	vec3 paint = soot.rgb * mix(0.75, 1.0, noise(at * 3.0 + seed)) + mid.rgb * 0.12 * (1.0 - gone);
	return vec4(paint * cover, cover);
}

void fragment() {
	float mode = floor(UV.x / 10.0 + 0.0001);
	vec2 at = vec2(UV.x - mode * 10.0, UV.y);
	vec2 middle = at * 2.0 - 1.0;
	float seed = COLOR.r * 37.0;
	float gone = COLOR.g;
	float power = COLOR.a;
	if (mode < 0.5) {
		COLOR = swoosh(at, seed, gone, power);
	} else if (mode < 1.5) {
		COLOR = line_light(at, power);
	} else if (mode < 2.5) {
		COLOR = spike(at, COLOR.b, gone, power);
	} else if (mode < 3.5) {
		float near = clamp(1.0 - length(middle), 0.0, 1.0);
		COLOR = vec4(mix(mid.rgb, core.rgb, near * near * near) * near * near * near * power * energy, 0.0);
	} else if (mode < 4.5) {
		COLOR = bubble(middle, seed, gone, power);
	} else if (mode < 5.5) {
		COLOR = wisp(middle, seed, gone, power);
	} else {
		COLOR = smoke(middle, seed, gone, power);
	}
}
