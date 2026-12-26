shader_type canvas_item;

#include "res://src/vfx/noise.gdshaderinc"

uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform float look = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.16, 0.14);
uniform vec3 turn_color : source_color = vec3(1.0, 0.06, 0.05);
uniform bool turning_back = false;
uniform float hem = 18.0;
uniform float tall = 50.0;
uniform float soak = 0.22;
uniform int first_tone = 0;
uniform vec4 outline : source_color = vec4(0.0);
uniform float energy_glow = 1.4;
uniform float cloth_glow = 1.7;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

int tone_of(float stored) {
	stored = stored <= 0.0031308 ? stored * 12.92 : 1.055 * pow(stored, 1.0 / 2.4) - 0.055;
	return int(stored * 25.5);
}

void fragment() {
	int tone = tone_of(texture(TEXTURE, UV).r);
	int last = textureSize(palette, 0).y - 1;
	int row = clamp(int(look), 0, last);
	vec4 from = texelFetch(palette, ivec2(tone, row), 0);
	vec4 to = texelFetch(palette, ivec2(tone, min(row + 1, last)), 0);
	vec2 dot_at = floor(at);
	float share = fract(look);
	float turn = (turning_back ? 1.0 - share : share) * (1.0 + soak);
	float blot = noise(dot_at / vec2(5.0, 11.0)) * 0.7 + noise(dot_at / 3.0 + 9.0) * 0.3;
	float line = clamp((-at.y - hem) / tall, 0.0, 1.0) * 0.62 + blot * 0.38;
	float wet = floor(clamp((turn - line) / soak, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
	wet = share == 0.0 ? 0.0 : (turning_back ? 1.0 - wet : wet);
	vec4 color = mix(from, to, wet);
	COLOR.rgb = color.rgb * (tone == 24 ? energy_glow : 1.0 + (1.0 - color.a) * cloth_glow);
	COLOR.rgb = mix(COLOR.rgb, turn_color, 2.4 * wet * (1.0 - wet) * step(0.3, distance(from.rgb, to.rgb)));
	COLOR.rgb = mix(COLOR.rgb, flash_color * 1.6, flash);
	if (first_tone > 0 && (tone < first_tone || COLOR.a < 0.5)) {
		float beside = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 way = i < 2 ? vec2(float(i) * 2.0 - 1.0, 0.0) : vec2(0.0, float(i) * 2.0 - 5.0);
			vec4 near = texture(TEXTURE, UV + way * TEXTURE_PIXEL_SIZE);
			beside = max(beside, near.a > 0.5 && tone_of(near.r) >= first_tone ? 1.0 : 0.0);
		}
		COLOR = vec4(outline.rgb, beside);
	}
}
