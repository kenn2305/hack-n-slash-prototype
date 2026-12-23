shader_type canvas_item;
render_mode unshaded;

uniform vec4 white_color : source_color = vec4(1.0);
uniform vec4 cyan_color : source_color = vec4(0.36, 0.96, 1.0, 1.0);
uniform vec4 deep_color : source_color = vec4(0.16, 0.72, 0.92, 1.0);
uniform float white_energy = 1.5;
uniform float foot_glow = 0.35;

void fragment() {
	float white = UV.x;
	float height = 1.0 - UV.y;
	vec3 body = mix(cyan_color.rgb, deep_color.rgb, (1.0 - white) * smoothstep(0.9, 0.2, height) * 0.75);
	vec3 color = mix(body, white_color.rgb * white_energy, smoothstep(0.45, 0.75, white));
	float foot = (1.0 - smoothstep(0.0, 0.16, height)) * foot_glow;
	COLOR = vec4(mix(color, white_color.rgb * white_energy, foot), 1.0);
}
