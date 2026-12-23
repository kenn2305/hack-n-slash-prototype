shader_type canvas_item;

uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform float look = 0.0;
uniform float energy_glow = 1.4;
uniform float cloth_glow = 1.7;

void fragment() {
	float stored = texture(TEXTURE, UV).r;
	stored = stored <= 0.0031308 ? stored * 12.92 : 1.055 * pow(stored, 1.0 / 2.4) - 0.055;
	int tone = int(stored * 25.5);
	int last = textureSize(palette, 0).y - 1;
	int row = clamp(int(look), 0, last);
	vec4 from = texelFetch(palette, ivec2(tone, row), 0);
	vec4 to = texelFetch(palette, ivec2(tone, min(row + 1, last)), 0);
	vec4 color = mix(from, to, fract(look));
	COLOR.rgb = color.rgb * (tone == 24 ? energy_glow : 1.0 + (1.0 - color.a) * cloth_glow);
}
