float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 second = turn * p * 2.1 + 7.3;
	vec2 third = turn * second * 2.05 + 3.1;
	return noise(p) * 0.5 + noise(second) * 0.31 + noise(third) * 0.19;
}

vec2 voronoi(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float first = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 key = cell + g;
			vec2 to = g + vec2(hash(key), hash(key + 19.7)) - local;
			float d = length(to);
			if (d < first) {
				second = first;
				first = d;
				id = hash(key + 5.3);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec2(second - first, id);
}
