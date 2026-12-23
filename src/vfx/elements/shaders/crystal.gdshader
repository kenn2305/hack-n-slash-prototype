shader_type canvas_item;
render_mode unshaded;

uniform vec4 light_color : source_color = vec4(0.9, 1.0, 1.0, 1.0);
uniform vec4 shade_color : source_color = vec4(0.25, 0.8, 0.95, 1.0);
uniform vec4 base_color : source_color = vec4(1.0);
uniform float base_energy = 2.4;
uniform float base_reach = 0.35;

void fragment() {
	vec3 color = mix(shade_color.rgb, light_color.rgb, floor(UV.x * 3.99) / 3.0);
	float foot = 1.0 - smoothstep(0.0, base_reach, 1.0 - UV.y);
	COLOR = vec4(mix(color, base_color.rgb * base_energy, foot), 1.0);
}
