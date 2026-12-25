shader_type canvas_item;
render_mode unshaded;

#include "res://src/vfx/noise.gdshaderinc"

uniform float shown = 1.0;
uniform float floor_y = 1000.0;
uniform float head_y = -130.0;
uniform vec4 rim : source_color = vec4(1.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 cell = floor(at);
	if (cell.y >= floor_y) {
		COLOR.a = 0.0;
	}
	if (shown < 1.0) {
		float left = noise(vec2(cell.x / 5.0, cell.y / 9.0 + TIME * 8.0)) * 0.75 + 0.25 * clamp((cell.y - head_y) / 90.0, 0.0, 1.0);
		float edge = shown * 1.1;
		if (left > edge) {
			COLOR.a = 0.0;
		} else if (left > edge - 0.1) {
			COLOR.rgb = rim.rgb;
		}
	}
}
