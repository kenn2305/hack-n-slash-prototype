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

vec4 blade(vec2 at, float seed, float gone, float power) {
	float silk = noise(vec2(at.x * 2.2 - gone * 3.0 + seed, at.y * 7.0 + seed)) * 0.65 + noise(vec2(at.x * 3.5 - gone * 4.0, at.y * 15.0 - seed)) * 0.35;
	float tail = smoothstep(gone * 1.15 - 0.1, gone * 1.15 + 0.5, at.x + (silk - 0.5) * 0.3) * smoothstep(1.0, 0.82, at.x);
	float body = smoothstep(0.0, 0.6, at.y + (silk - 0.5) * 0.35 * (1.0 - at.x)) * smoothstep(1.0, 0.74, at.y);
	float cover = tail * body * (1.0 - gone * gone);
	float heat = smoothstep(0.35, 0.8, at.y + (silk - 0.5) * 0.3) * (0.35 + 0.65 * sin(at.x * 2.6)) * (1.0 - gone * 0.6);
	vec3 paint = mix(mix(deep.rgb, soot.rgb, night), mid.rgb, smoothstep(0.12 + 0.3 * night, 0.6 + 0.12 * night, heat));
	paint = mix(paint, core.rgb * energy, smoothstep(0.55 + 0.2 * night, 1.0 + 0.05 * night, heat));
	return vec4(paint * cover * power, cover * mix(0.92, 0.98, night) * power);
}

vec4 aura(vec2 at, float gone, float power) {
	float side = at.y * 2.0 - 1.0;
	float soft = exp(-side * side * 5.0) * (1.0 - side * side);
	float along = smoothstep(gone, gone + 0.7, at.x) * smoothstep(1.0, 0.8, at.x);
	return vec4(mix(deep.rgb, mid.rgb, soft) * soft * along * (1.0 - gone) * power, 0.0);
}

vec4 line_light(vec2 at, float power) {
	float near = 1.0 - abs(at.y * 2.0 - 1.0);
	float heat = near * power;
	return vec4(mix(mid.rgb, core.rgb, heat) * heat * energy, heat * 0.75);
}

vec4 spike(vec2 at, float dark, float gone, float power) {
	float side = abs(at.y * 2.0 - 1.0);
	float reach = min((at.x - gone) / 0.2, (1.0 - at.x) / 0.8);
	float edge = fwidth(side) + 0.02;
	float cover = smoothstep(0.0, edge, reach - side) * power;
	float rim = smoothstep(edge * 2.5, 0.0, reach - side);
	vec3 bright = mix(mid.rgb, core.rgb, 1.0 - at.x * 0.7) * mix(energy, 0.9, at.x);
	vec3 paint = mix(bright, mix(mix(deep.rgb, soot.rgb * 0.8, night), mid.rgb, rim * 0.6), dark);
	return vec4(paint * cover, cover * mix(0.9, 1.0, dark));
}

vec4 smoke(vec2 at, float seed, float gone, float power) {
	float body = cloud(at * 1.4 + seed) + 0.45 - dot(at, at) * 0.8;
	float cover = smoothstep(0.35 + gone * 0.5, 0.75 + gone * 0.5, body) * smoothstep(1.0, 0.7, length(at)) * power;
	vec3 paint = soot.rgb * mix(0.75, 1.0, noise(at * 3.0 + seed)) + mid.rgb * 0.12 * (1.0 - gone);
	return vec4(paint * cover, cover);
}

vec4 mote(float warm, float power) {
	return vec4(mix(mid.rgb, core.rgb, warm) * mix(1.1, energy, warm) * power, power);
}

void fragment() {
	float mode = floor(UV.x / 10.0 + 0.0001);
	vec2 at = vec2(UV.x - mode * 10.0, UV.y);
	vec2 middle = at * 2.0 - 1.0;
	float seed = COLOR.r * 37.0;
	float gone = COLOR.g;
	float power = COLOR.a;
	if (mode < 0.5) {
		COLOR = blade(at, seed, gone, power);
	} else if (mode < 1.5) {
		COLOR = line_light(at, power);
	} else if (mode < 2.5) {
		COLOR = spike(at, COLOR.b, gone, power);
	} else if (mode < 3.5) {
		float near = clamp(1.0 - length(middle), 0.0, 1.0);
		COLOR = vec4(mix(mid.rgb, core.rgb, near * near * near) * near * near * near * power * energy, 0.0);
	} else if (mode < 6.5) {
		COLOR = smoke(middle, seed, gone, power);
	} else if (mode > 7.5) {
		COLOR = aura(at, gone, power);
	} else {
		COLOR = mote(COLOR.r, power);
	}
}
