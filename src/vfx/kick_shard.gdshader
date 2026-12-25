shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 core : source_color = vec4(1.0);
uniform vec4 mid : source_color = vec4(0.96, 0.06, 0.05, 1.0);
uniform vec4 deep : source_color = vec4(0.22, 0.0, 0.01, 1.0);
uniform vec4 soot : source_color = vec4(0.03, 0.03, 0.03, 1.0);
uniform float energy = 2.4;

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
	return noise(p) * 0.5 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 3.1) * 0.15 + noise(p * 8.7) * 0.07;
}

vec4 smoke(vec2 at, float which, float lit, float power) {
	vec2 place = at * 1.3 + which * 5.7;
	float warp = cloud(place * 1.2 - vec2(TIME * 0.5, 0.0));
	float body = cloud(place * 1.5 + warp * 1.6) + 0.7 - dot(at, at) * 0.85;
	float cover = smoothstep(1.0 - power * 0.8, 1.45 - power * 0.8, body) * smoothstep(1.0, 0.6, length(at)) * 0.8;
	vec3 paint = mix(soot.rgb, deep.rgb, 0.1 + 0.4 * warp) + mid.rgb * lit * smoothstep(0.42, 0.75, warp) * 0.55;
	return vec4(paint * cover, cover);
}

vec4 shard(float along, float across, float kind, float seed, float gone, float power) {
	float offset = seed * 91.0;
	float chip = noise(vec2(along * 9.0, offset)) * 0.6 + noise(vec2(along * 27.0, offset + 5.0)) * 0.4;
	float reach = min(along / 0.42, (1.0 - along) / 0.58) * (0.62 + 0.5 * chip);
	float side = across * 2.0 - 1.0;
	float inside = reach - abs(side);
	float edge = fwidth(side) + 0.02;
	float cover = smoothstep(0.0, edge, inside);
	float ridge = (noise(vec2(along * 4.0, offset + 9.0)) - 0.5) * 0.7 * reach;
	float grain = noise(vec2(along * 5.0 + offset, across * 16.0)) * 0.6 + noise(vec2(along * 14.0 + offset, across * 37.0)) * 0.4;
	float facet = smoothstep(ridge + 0.12, ridge - 0.12, side);
	float rim = smoothstep(edge * 2.4, 0.0, inside) * smoothstep(0.15, 0.8, along);
	float eaten = noise(vec2(along * 7.0 + offset, across * 3.0)) * 0.6 + grain * 0.25 + along * 0.15;
	float left = smoothstep(gone * 1.1 - 0.08, gone * 1.1, eaten);
	float ember = gone > 0.001 ? smoothstep(gone * 1.1 + 0.13, gone * 1.1, eaten) * left : 0.0;
	vec3 paint;
	float solid = 0.95;
	if (kind < 0.5) {
		paint = soot.rgb * (0.2 + 0.9 * grain * facet) + deep.rgb * facet * grain * 0.5;
		paint += mid.rgb * rim * 1.1;
	} else if (kind < 1.5) {
		paint = mix(deep.rgb, mid.rgb, clamp(0.12 + 0.75 * facet * grain + 0.35 * along * grain, 0.0, 1.0));
		paint += mix(mid.rgb, core.rgb, 0.45) * rim * energy * 0.6;
		solid = 0.82;
	} else if (kind < 2.5) {
		paint = mix(mid.rgb, core.rgb, smoothstep(0.1, 0.7, facet * 0.4 + grain * 0.5)) * (0.45 + 0.75 * along) * (1.0 - 0.6 * gone);
		paint += core.rgb * rim * energy * 0.5;
		solid = 0.7;
	} else {
		paint = mix(soot.rgb, vec3(0.3, 0.27, 0.28), facet * grain);
		paint += mid.rgb * rim * 0.7;
	}
	paint += mid.rgb * ember * 0.7;
	float whole = cover * left * power * smoothstep(0.0, 0.3, along) * (1.0 - gone * 0.7);
	return vec4(paint * whole, whole * solid);
}

void fragment() {
	float power = COLOR.a;
	if (UV.x >= 100.0) {
		float which = floor((UV.x - 100.0) * 0.5);
		COLOR = smoke(vec2(UV.x - 100.0 - which * 2.0, UV.y) * 2.0 - 1.0, which, COLOR.r, power);
	} else if (UV.x >= 50.0) {
		float near = clamp(1.0 - length(vec2(UV.x - 50.0, UV.y) * 2.0 - 1.0), 0.0, 1.0);
		COLOR = vec4(mix(mid.rgb, core.rgb, near * near * power * 0.8) * near * near * power, 0.0);
	} else if (UV.x >= 20.0) {
		float near = 1.0 - abs(UV.y * 2.0 - 1.0);
		float heat = smoothstep(0.0, 0.8, near) * power;
		COLOR = vec4(mix(mid.rgb, core.rgb, smoothstep(0.5, 1.0, heat)) * heat * mix(0.6, energy, heat), 0.0);
	} else {
		COLOR = shard(UV.x, UV.y, floor(COLOR.r * 4.0 + 0.5), COLOR.g, COLOR.b, power);
	}
}
