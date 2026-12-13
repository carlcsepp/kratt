shader_type canvas_item;
// The last night (scenes/ladder_night.tscn): the farm at night and the open sky above it, seen
// through a camera that rises with the bread ladder and comes back down. The farm picture moves
// with the camera; the moon and the stars are far away, so they hardly move. Firelight when the
// kratt bursts into flame. "Screen" is the rect's own pixels; "world" is the farm picture's
// pixels, with y below 0 above the picture's top edge.

uniform sampler2D night_tex : source_color, filter_linear;
uniform sampler2D moon_tex : source_color, filter_linear;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform float cam = 0.0;                      // world y at the top of the screen: 0 shows the farm, less looks up
uniform vec2 moon_pos = vec2(920.0, 130.0);   // where the moon is on screen while cam is 0
uniform float moon_size = 144.0;              // the moon picture's width on screen
uniform float far = 0.12;                     // how much the moon and the stars move with the camera
uniform float blend = 240.0;                  // the picture's own sky melts into the open sky over this
uniform vec4 sky_low : source_color = vec4(0.086, 0.079, 0.068, 1.0);   // the colour at the top of the picture
uniform vec4 sky_high : source_color = vec4(0.012, 0.011, 0.01, 1.0);   // high up, nearly black
uniform float sky_reach = 900.0;              // from sky_low to sky_high going up
uniform float stars = 1.0;
uniform vec4 moonlight : source_color = vec4(0.85, 0.86, 0.8, 1.0);
uniform float flash = 0.0;                    // 0..1: firelight over everything
uniform vec2 flash_pos = vec2(880.0, 0.0);    // world position the firelight comes from
uniform vec4 fire : source_color = vec4(1.0, 0.56, 0.22, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = UV * rect_size;                  // on screen
	vec2 w = p + vec2(0.0, cam);              // on the farm picture
	vec2 f = p + vec2(0.0, cam * far);        // far away: the moon and the stars

	// the open sky, darker the higher you look, with faint stars that slowly twinkle
	float up = clamp(-w.y / sky_reach, 0.0, 1.0);
	vec3 col = mix(sky_low.rgb, sky_high.rgb, smoothstep(0.0, 1.0, up));
	vec2 cell = floor(f / 5.0);
	float h = hash(cell);
	if (h > 0.9935) {
		vec2 c = (cell + 0.5 + (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.4) * 5.0;
		float twinkle = 0.65 + 0.35 * sin(TIME * (0.6 + 1.7 * hash(cell + 1.3)) + h * 50.0);
		float bright = (0.18 + 0.4 * hash(cell + 9.2)) * twinkle * smoothstep(120.0, -380.0, w.y) * stars;
		col += vec3(0.85, 0.82, 0.74) * (1.0 - smoothstep(0.3, 1.3, length(f - c))) * bright;
	}

	// the farm, its own sky melting into the open sky above it
	if (w.y > 0.0) {
		col = mix(col, texture(night_tex, w / rect_size).rgb, smoothstep(0.0, blend, w.y));
	}

	// the moon and its light in the haze
	float dm = length(f - moon_pos);
	col += moonlight.rgb * exp(-max(dm - moon_size * 0.45, 0.0) / 120.0) * 0.16;
	vec2 mq = (f - moon_pos) / moon_size + 0.5;
	if (mq.x > 0.0 && mq.x < 1.0 && mq.y > 0.0 && mq.y < 1.0) {
		vec4 moon = texture(moon_tex, mq);
		col = mix(col, moon.rgb, moon.a);
	}

	// firelight, strongest near the fire
	col += fire.rgb * flash * (0.55 * exp(-length(w - flash_pos) / 380.0) + 0.045);

	// a little noise against banding in the dark sky
	col += (hash(p) - 0.5) * 0.012;
	COLOR = vec4(col, 1.0) * tint;
}
