shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 mid_color : source_color = vec4(0.1, 0.8, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.05, 0.2, 1.0, 1.0);

void fragment() {
	vec4 body = texture(TEXTURE, UV);
	vec3 albedo = mix(mid_color.rgb * 1.5, edge_color.rgb, clamp(progress * 1.4, 0.0, 1.0)) * (0.65 + body.r * 0.9);
	COLOR = vec4(albedo, step(0.5, body.a) * 0.75 * pow(1.0 - progress, 1.3));
}
