shader_type canvas_item;
render_mode unshaded;

uniform vec4 core : source_color = vec4(1.0);
uniform vec4 mid : source_color = vec4(0.43, 0.76, 0.95, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.25, 0.65, 1.0);
uniform float flow = 0.0;
uniform float gone = 0.0;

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

void fragment() {
	if (UV.x >= 50.0) {
		vec2 from = vec2(UV.x - 50.0, UV.y) * 2.0 - 1.0;
		float near = clamp(1.0 - length(from), 0.0, 1.0);
		COLOR.a *= near * near * (1.0 + near);
	} else if (UV.x > 0.0 || UV.y > 0.0) {
		float along = fract(UV.x);
		float seed = floor(UV.x) * 17.0;
		float across = UV.y;
		float bend = across + 0.3 * noise(vec2(along * 2.5 - flow * 2.0 + seed, across * 2.0));
		float wide = noise(vec2(along * 2.2 - flow * 3.5, bend * 8.0 + seed));
		float fine = noise(vec2(along * 3.5 - flow * 6.0, bend * 19.0 + seed));
		float streak = smoothstep(0.3, 0.75, wide * 0.65 + fine * 0.35);
		float body = smoothstep(0.0, 0.6, along) * smoothstep(0.0, 0.5, across);
		float rim = smoothstep(0.76, 0.92, across) * smoothstep(0.05, 0.75, along);
		float inner = smoothstep(0.045, 0.0, abs(across - 0.62 - 0.05 * wide)) * smoothstep(0.2, 0.9, along);
		float lines = smoothstep(0.7, 0.9, fine) * body;
		vec3 paint = mix(deep.rgb, mid.rgb, streak);
		paint = mix(paint, core.rgb, clamp(max(max(rim, inner * 0.8), lines * 0.8) + smoothstep(0.75, 1.0, along) * 0.5, 0.0, 1.0));
		float cover = max(max(body * (0.5 + 0.5 * streak), rim), inner * 0.7);
		float left = smoothstep(gone * 1.3 - 0.3, gone * 1.3, wide * 0.5 + along * 0.5);
		COLOR = vec4(paint, cover * left * COLOR.a);
	}
}
