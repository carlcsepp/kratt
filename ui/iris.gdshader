shader_type canvas_item;
// Darkness closing in on one point, the kratt's glowing eye, at the end of the last night when
// the bread ladder was too short (scenes/ladder_night.tscn).

uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 focus = vec2(640.0, 360.0);              // on screen
uniform float close : hint_range(0.0, 1.0) = 0.0;     // 0: no darkness, 1: only a small hole is left
uniform float hole = 12.0;                            // how much is left around the focus at the end

void fragment() {
	vec2 p = UV * rect_size;
	float r = mix(1500.0, hole, pow(close, 0.45));
	float dark = smoothstep(r * 0.5, r, length(p - focus));
	COLOR = vec4(0.0, 0.0, 0.0, dark * smoothstep(0.0, 0.05, close));
}
