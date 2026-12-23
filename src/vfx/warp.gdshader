shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float progress : hint_range(0.0, 1.0) = 0.2;
uniform float strength = 0.035;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float front = 1.0 - pow(1.0 - progress, 2.5);
	float band = 1.0 - smoothstep(0.0, 0.2, abs(r - front * 0.8));
	vec2 push = normalize(p + vec2(0.0001)) * vec2(-1.0, -1.0) * band * strength * (1.0 - progress);
	vec3 albedo = textureLod(screen, SCREEN_UV + push, 0.0).rgb;
	COLOR = vec4(albedo, step(0.01, band));
}
