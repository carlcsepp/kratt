shader_type canvas_item;
// The dawn between days (scenes/dawn.tscn): the farm at night turns into the farm in the morning.
// The moon sinks into the fog, the sun comes up out of it, and the morning light spreads out from
// the sun over the land. Before the first day the view comes down onto the farm out of black space
// (pan), through a gray haze. Positions are in the picture's own pixels (rect_size).

uniform sampler2D night_tex : source_color, filter_linear;
uniform sampler2D morning_tex : source_color, filter_linear;
uniform sampler2D moon_tex : source_color, filter_linear;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 moon_pos = vec2(600.0, 150.0);
uniform float moon_size = 144.0;           // the moon picture's width on screen
uniform vec2 sun_pos = vec2(820.0, 520.0);
uniform float sun_radius = 30.0;
uniform float horizon = 420.0;             // the moon and the sun sink into the fog below this line
uniform float horizon_soft = 70.0;
uniform float light : hint_range(0.0, 1.0) = 0.0;   // 0: night, 1: morning
uniform float glow : hint_range(0.0, 1.0) = 0.0;    // the warm sunrise glow
uniform float pan = 0.0;                   // the picture is this far down the screen: the view comes down to it
uniform float space = 700.0;               // above the picture, from the gray haze up to black space
uniform vec4 haze : source_color = vec4(0.058, 0.055, 0.051, 1.0);
uniform float haze_reach = 280.0;          // how far down into the picture's sky the haze reaches
uniform float haze_amount : hint_range(0.0, 1.0) = 0.0;   // 1 while the view comes down, then it lifts
uniform vec4 moonlight : source_color = vec4(0.85, 0.86, 0.8, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.93, 0.76, 1.0);
uniform vec4 sunrise : source_color = vec4(1.0, 0.56, 0.22, 1.0);

// a little noise against banding in the dark gradient
float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

// 1 in the open sky, fading to 0 down into the fog
float in_sky(float y) {
	return 1.0 - smoothstep(horizon - horizon_soft * 0.5, horizon + horizon_soft * 0.5, y);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = UV * rect_size - vec2(0.0, pan);
	vec2 uv = p / rect_size;
	float sky = in_sky(p.y);

	// the morning light reaches the places near the sun first
	float reach = clamp(length((p - sun_pos) * vec2(0.85, 1.3)) / 1400.0, 0.0, 1.0);
	float lit = smoothstep(0.0, 1.0, light * 1.9 - reach * 0.9);
	vec3 col = mix(texture(night_tex, uv).rgb * 0.92, texture(morning_tex, uv).rgb, lit);

	// the moon and the moonlight around it in the fog
	float dm = length(p - moon_pos);
	col += moonlight.rgb * exp(-max(dm - moon_size * 0.45, 0.0) / 120.0) * 0.16 * sky * (1.0 - light);
	vec2 mq = (p - moon_pos) / moon_size + 0.5;
	if (mq.x > 0.0 && mq.x < 1.0 && mq.y > 0.0 && mq.y < 1.0) {
		vec4 moon = texture(moon_tex, mq);
		col = mix(col, moon.rgb, moon.a * sky * (1.0 - 0.7 * light));
	}

	// the sun: a warm glow over the fog and the sky, and the disc itself
	float ds = length((p - sun_pos) * vec2(1.0, 1.15));
	float halo = exp(-ds / 200.0) * (0.3 * glow + 0.07 * light);
	float band = exp(-abs(p.y - horizon) / 70.0) * exp(-abs(p.x - sun_pos.x) / 420.0) * 0.18 * glow;
	col += sunrise.rgb * (halo * (0.55 + 0.45 * sky) + band);
	float disc = 1.0 - smoothstep(sun_radius - 1.5, sun_radius + 1.5, length(p - sun_pos));
	col = mix(col, sun_color.rgb, disc * sky);

	// coming down out of space: black, then a gray haze over the top of the sky, then the farm
	col = mix(col, haze.rgb, (1.0 - smoothstep(0.0, haze_reach, p.y)) * haze_amount);
	if (p.y < 0.0) {
		float k = 1.0 - smoothstep(0.0, space, -p.y);
		col = haze.rgb * k + grain(UV * rect_size) * 0.012 * k;
	}

	COLOR = vec4(col, 1.0) * tint;
}
