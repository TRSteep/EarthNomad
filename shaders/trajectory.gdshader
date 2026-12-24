shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Only the live endpoint moves between history rebuilds. The rest of the
// curve is translated as one instance in the floating render frame.
uniform vec3 tip_position = vec3(0.0);

void vertex() {
	if (UV.x > 0.5) {
		VERTEX = tip_position;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
