shader_type canvas_item;
// Tutorial spotlight: darkens the screen except for up to four highlighted rectangles and draws
// a pulsing ember glow around them. Rectangles are in the ColorRect's own pixels
// (x, y, width, height); a width of 0 or less switches a slot off.

uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec4 hole0 = vec4(-1.0);
uniform vec4 hole1 = vec4(-1.0);
uniform vec4 hole2 = vec4(-1.0);
uniform vec4 hole3 = vec4(-1.0);
uniform float dim : hint_range(0.0, 1.0) = 0.62;
uniform vec4 dim_color : source_color = vec4(0.03, 0.02, 0.015, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.64, 0.24, 1.0);
uniform float glow_width = 13.0;
uniform float radius = 8.0;
uniform float pulse = 1.0;

// Signed distance to a rounded rectangle: negative inside, positive outside.
float box_distance(vec2 p, vec4 r) {
	if (r.z <= 0.0) {
		return 100000.0;
	}
	vec2 half_size = r.zw * 0.5;
	vec2 q = abs(p - (r.xy + half_size)) - half_size + vec2(radius);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 p = UV * rect_size;
	float d = min(min(box_distance(p, hole0), box_distance(p, hole1)),
			min(box_distance(p, hole2), box_distance(p, hole3)));
	float dim_alpha = dim * smoothstep(0.0, 1.5, d);
	float glow = 0.0;
	if (d < 50000.0) {
		float edge = 1.0 - smoothstep(1.0, 3.0, abs(d - 1.0));
		float halo = exp(-max(d, 0.0) / glow_width) * step(0.0, d) * 0.8;
		glow = clamp(max(edge, halo) * pulse, 0.0, 1.0) * glow_color.a;
	}
	// the glow sits on top of the dimming
	float alpha = glow + dim_alpha * (1.0 - glow);
	vec3 rgb = dim_color.rgb;
	if (alpha > 0.0) {
		rgb = (glow_color.rgb * glow + dim_color.rgb * dim_alpha * (1.0 - glow)) / alpha;
	}
	COLOR = vec4(rgb, alpha);
}
