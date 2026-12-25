shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 core : source_color = vec4(1.0);
uniform vec4 mid : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.3, 0.95, 1.0);
uniform vec4 soot : source_color = vec4(0.03, 0.01, 0.015, 1.0);
uniform float energy = 2.2;
uniform float flow = 0.0;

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

vec4 line(vec2 at, float seed, float gone, float power) {
	float side = abs(at.y * 2.0 - 1.0);
	float run = 0.8 + 0.35 * noise(vec2(at.x * 5.0 - flow * 6.0, seed));
	float eaten = smoothstep(0.0, 0.1, cloud(vec2(at.x * 6.0 - flow, seed)) + 0.12 - gone * 1.05);
	float hot = smoothstep(0.42, 0.2, side) * run;
	float halo = pow(1.0 - side, 2.0) * 0.5 * run;
	vec3 paint = core.rgb * energy * hot + mix(mid.rgb, deep.rgb, 0.45) * halo * 1.5;
	return vec4(paint, hot * 0.8 + halo * 0.3) * eaten * power;
}

vec4 veil(vec2 at, float seed, float gone, float power) {
	float brush = noise(vec2(at.x * 2.2 - flow * 1.4 + seed, at.y * 11.0 + seed)) * 0.65 + noise(vec2(at.x * 4.5 - flow * 2.3, at.y * 25.0 + seed)) * 0.35;
	float wave = cloud(vec2(at.x * 2.4 - flow * 0.9 + seed, at.y * 1.7 + flow * 0.35));
	float ends = smoothstep(0.0, 0.16, at.x) * smoothstep(1.0, 0.8, at.x);
	float left = smoothstep(gone - 0.05, gone + 0.05, wave * 0.75 + at.x * 0.35 - 0.02);
	float lit = at.y * 0.75 + brush * 0.55 + wave * 0.25;
	float cover = smoothstep(0.32, 0.44, lit) * ends;
	vec3 paint = mix(deep.rgb * 0.8, mid.rgb, smoothstep(0.62, 0.74, lit));
	paint = mix(paint, core.rgb, smoothstep(0.98, 1.08, lit) * 0.85);
	float rim = smoothstep(0.84, 0.91, at.y) * ends;
	float solid = cover * mix(0.5, 0.88, smoothstep(0.55, 0.95, lit));
	vec3 done = paint * solid * (1.0 - rim) + core.rgb * rim * 1.5;
	return vec4(done, max(solid, rim)) * left * power;
}

vec4 cloth(vec2 at, float seed, float gone, float power) {
	float bend = (noise(vec2(at.x * 1.6 - flow * 1.8, seed)) - 0.5) * 0.9;
	float side = abs(at.y + bend);
	float body = cloud(vec2(at.x * 1.7 - flow * 1.6 + seed, at.y * 2.1 + flow * 0.4)) + 0.42 - side * mix(1.7, 0.75, smoothstep(-1.0, 0.3, at.x)) - smoothstep(0.35, 1.0, abs(at.x)) * 0.6;
	float level = 0.42 + gone * 0.6;
	float cover = smoothstep(level, level + 0.04, body);
	float shade = smoothstep(0.35, 0.65, cloud(at * 2.6 + seed + vec2(-flow, 0.0)));
	vec3 paint = mix(deep.rgb, mid.rgb, smoothstep(level, level + 0.35, body) * 0.75 + 0.2);
	paint = mix(paint, soot.rgb, shade * 0.75);
	return vec4(paint * cover, cover * 0.88) * power;
}

vec4 rift(vec2 at, float seed, float gone, float power) {
	float jag = noise(vec2(at.x * 26.0 + seed, floor(flow * 14.0) * 0.13)) * 0.34 + noise(vec2(at.x * 9.0 + seed, flow * 1.2)) * 0.3;
	float side = abs(at.y * 2.0 - 1.0);
	float room = 0.92 - jag - side;
	float soft = fwidth(side) + 0.015;
	float inside = smoothstep(0.0, soft, room);
	float rim = smoothstep(soft * 2.2, soft * 0.6, abs(room)) ;
	float glow = smoothstep(-0.36, 0.0, room) * (1.0 - inside);
	float haze = smoothstep(0.5, 0.85, cloud(vec2(at.x * 8.0 - flow * 1.5, at.y * 2.4 + flow * 0.5) + seed));
	float star = step(0.985, hash(floor(vec2(at.x * 150.0 - flow * 5.0, at.y * 11.0)))) * inside;
	vec3 paint = (soot.rgb * 0.4 + mid.rgb * haze * 0.55) * inside + mid.rgb * star * 1.4 + core.rgb * rim * energy + mid.rgb * glow * glow * 0.9;
	float torn = smoothstep(0.0, 0.07, cloud(vec2(at.x * 11.0 + seed, at.y * 1.6)) - (gone - 0.45) * 1.5);
	return vec4(paint, max(inside, rim * 0.8)) * torn * power;
}

vec4 plate(vec2 at, float seed, float gone, float power) {
	float haze = cloud(vec2(at.x * 5.0 - flow * 2.2 + seed, at.y * 2.0));
	float cover = smoothstep(gone - 0.1, gone + 0.1, haze + 0.1);
	vec3 paint = mix(soot.rgb, mid.rgb, smoothstep(0.52, 0.85, haze) * 0.6 + (1.0 - at.x) * 0.05);
	return vec4(paint, 1.0) * cover * power;
}

void fragment() {
	float mode = floor(UV.x / 10.0 + 0.0001);
	vec2 at = vec2(UV.x - mode * 10.0, UV.y);
	vec2 middle = at * 2.0 - 1.0;
	float seed = COLOR.r * 37.0;
	float gone = COLOR.g;
	float power = COLOR.a;
	if (mode < 0.5) {
		COLOR = line(at, seed, gone, power);
	} else if (mode < 1.5) {
		COLOR = veil(at, seed, gone, power);
	} else if (mode < 2.5) {
		float near = clamp(1.0 - length(middle), 0.0, 1.0);
		COLOR = vec4(mix(mid.rgb, core.rgb, near * near * near) * near * near * near * power * energy, 0.0);
	} else if (mode < 3.5) {
		COLOR = cloth(middle, seed, gone, power);
	} else if (mode < 4.5) {
		COLOR = rift(at, seed, gone, power);
	} else {
		COLOR = plate(at, seed, gone, power);
	}
}
