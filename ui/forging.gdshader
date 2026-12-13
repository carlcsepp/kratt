shader_type canvas_item;
// The forging that opens the game (scenes/forging.tscn): the dark of the barn at night, a shaft of
// moonlight through a gap in the roof, the pool of light it makes on the old floorboards, and the
// blood and fire that bring the kratt to life. Positions are in the rect's own pixels.

uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 beam_top = vec2(560.0, -60.0);          // the shaft of moonlight, from the roof...
uniform vec2 beam_floor = vec2(640.0, 652.0);        // ...to the floor (as in forging_stage.gd)
uniform vec2 beam_half = vec2(60.0, 250.0);          // half its width up there and on the floor
uniform float light : hint_range(0.0, 1.5) = 1.0;    // how bright it is
uniform float floor_y = 636.0;                       // where the floor starts
uniform vec2 pool = vec2(640.0, 664.0);              // the middle of the pool of light on the floor
uniform float red : hint_range(0.0, 1.0) = 0.0;      // a drop of blood: everything reddens for a moment
uniform vec2 ember_pos = vec2(640.0, 450.0);
uniform float ember : hint_range(0.0, 1.0) = 0.0;    // the kratt's eyes catching fire
uniform vec4 warm : source_color = vec4(1.0, 0.72, 0.42, 1.0);     // fire
uniform vec4 moon : source_color = vec4(0.86, 0.84, 0.79, 1.0);    // moonlight
uniform vec4 dark : source_color = vec4(0.022, 0.018, 0.015, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = UV * rect_size;
	float l = light;
	vec3 col = dark.rgb;

	// the shaft of moonlight in the dusty air, with faint streaks from the gaps between the boards
	vec2 axis = beam_floor - beam_top;
	float along = clamp(dot(p - beam_top, axis) / dot(axis, axis), 0.0, 1.0);
	vec2 middle = beam_top + axis * along;
	float half_width = mix(beam_half.x, beam_half.y, along);
	float side = (p.x - middle.x) / half_width;
	float across = length(p - middle) / half_width;
	float shaft = exp(-across * across * 2.0);
	float streaks = 0.78 + 0.22 * noise(vec2(side * 4.0 + 3.0, along * 1.2));
	float air = 1.0 - smoothstep(floor_y - 40.0, floor_y + 10.0, p.y);
	col += moon.rgb * l * shaft * streaks * air * (0.09 + 0.13 * along);
	col += moon.rgb * l * 0.035 * exp(-length((p - beam_floor) / vec2(520.0, 360.0)));

	// old boards on the floor, lit in a pool where the moonlight falls
	if (p.y > floor_y - 6.0) {
		vec2 q = (p - pool) / vec2(540.0, 80.0);
		float lit = exp(-dot(q, q)) * smoothstep(floor_y - 6.0, floor_y + 12.0, p.y);
		float row = (p.y - floor_y) / 24.0;
		float boards = 0.8 + 0.2 * noise(vec2(p.x * 0.015 + floor(row) * 7.1, row * 3.0));
		boards -= 0.18 * step(0.92, fract(row));                       // the gaps between boards
		boards *= 0.9 + 0.1 * noise(p * vec2(0.35, 2.2));              // grain
		col += vec3(0.34, 0.26, 0.17) * lit * l * boards;
	}

	// blood and fire
	col = mix(col, col * vec3(1.5, 0.45, 0.4) + vec3(0.05, 0.0, 0.0), red);
	col += warm.rgb * ember * (0.6 * exp(-length(p - ember_pos) / 150.0) + 0.04);

	// dark at the edges, and a little film grain
	vec2 v = (p - vec2(640.0, 480.0)) / rect_size;
	col *= 1.0 - 0.55 * smoothstep(0.22, 0.75, length(v * vec2(1.1, 1.5)));
	col += (hash(p + fract(TIME * 13.0)) - 0.5) * 0.014;
	COLOR = vec4(col, 1.0) * tint;
}
