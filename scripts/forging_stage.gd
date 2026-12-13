extends Control
## The forging, drawn: the barn at night, lit only by a shaft of moonlight through the roof. Old
## farm things lie on the floor in it (a sack, a pitchfork, a scythe, a shovel, sticks and straw)
## and a skull on its pole lies at the edge of the light. The things lift, whirl together into a cloud of dust and straw, and a
## lifeless body stands where they were. The skull flies up onto it. Three drops of blood fall on
## the skull, each one making the body jerk; with the third its eyes catch fire and it comes alive.
## Everything follows from `t`, the time since it started, so skipping just jumps `t` to the end.
## The farm things are the game's own props; the kratt is the same kratt as in the day, drawn
## twice as big (kratt.gd has a few switches just for this: show_body, lifeless, head_shift...).

const KrattScene = preload("res://scenes/kratt.tscn")

const INK := Color(0.05, 0.04, 0.03)
const STRAW := Color(0.78, 0.64, 0.36)
const WOOD := Color(0.4, 0.29, 0.18)
const DUST := Color(0.46, 0.39, 0.31)
const BLOOD := Color(0.44, 0.03, 0.03)
const BLOOD_DARK := Color(0.3, 0.02, 0.02)
const BLOOD_SHINE := Color(0.82, 0.3, 0.26)
const ORANGE := Color(0.91, 0.38, 0.08)
const EMBER := Color(1.0, 0.74, 0.38)
const MOONLIGHT := Color(0.93, 0.9, 0.84)

const SCALE := 2.5                     # the kratt, drawn this much bigger than in the day
const FEET := Vector2(640, 642)        # where it will stand
const CORE := Vector2(640, 512)        # where the farm things whirl together
const BEAM_TOP := Vector2(560, -60)    # the shaft of moonlight, from the gap in the roof...
const BEAM_FLOOR := Vector2(640, 652)  # ...to the floor (the same as in ui/forging.gdshader)
const BEAM_TOP_HALF := 60.0            # half its width up there...
const BEAM_FLOOR_HALF := 250.0         # ...and on the floor
const SKULL_AT := Vector2(1000, 626)   # the skull, lying on the floor
const SKULL_TURN := 1.5

const ASSEMBLE := 2.2                  # the farm things start to lift, one after another
const ITEM_GAP := 0.16
const LIFT := 0.4
const SPIRAL := 1.5
const PUFF := 4.9                      # a cloud of dust where they meet...
const BODY_SHOW := 5.4                 # ...and a body standing in it
const SKULL := 6.2                     # the skull lifts, flies up and lands on the pole
const DROPS := [8.0, 9.1, 10.2]        # three drops of blood start to fall
const DROP_FALL := 0.55
const IGNITE := 11.1                   # its eyes catch fire
const CALM := 12.0                     # the fire in its eyes dies down...
const CALM_END := 12.8
const DIM := 13.0                      # the moonlight fades
const END := 13.8

@export var sack: Texture2D
@export var shovel: Texture2D
@export var scythe: Texture2D
@export var pitchfork: Texture2D

var t := 0.0
var playing := false
var finished := false
var kratt: Control = null
var over: Control = null       # dust, blood: in front of the kratt
var glow: Control = null       # sparks, dust in the moonlight, fire: light added on top
var glow_texture: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kratt = KrattScene.instantiate()
	add_child(kratt)
	kratt.scale = Vector2(SCALE, SCALE)
	kratt.position = FEET - Vector2(kratt.size.x * 0.5, kratt.size.y) * SCALE
	over = _layer("Over", false)
	over.draw.connect(_draw_over)
	glow = _layer("Glow", true)
	glow.draw.connect(_draw_glow)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.42))
	glow_texture = GradientTexture2D.new()
	glow_texture.gradient = fade
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(1.0, 0.5)
	glow_texture.width = 128
	glow_texture.height = 128
	_refresh()


func _layer(layer_name: String, additive: bool) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = mat
	add_child(layer)
	return layer


func start() -> void:
	playing = true
	finished = false
	t = 0.0
	_refresh()


func step(delta: float) -> void:
	if not playing:
		return
	t += delta
	if t >= END:
		finished = true
	_refresh()


## Jumps to the end.
func skip() -> void:
	t = maxf(t, END)
	finished = true
	_refresh()


func _refresh() -> void:
	_update_kratt()
	queue_redraw()
	if over != null:
		over.queue_redraw()
		glow.queue_redraw()


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _rand(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


static func _after(start: float, now: float, fade: float) -> float:
	return exp(-(now - start) / fade) if now >= start else 0.0


# ---------------- light, blood and fire ----------------

## How bright the light is: the moonlight comes slowly out of the dark, the kratt's eyes add a
## flare when they catch fire, and it all fades at the end.
func light_level() -> float:
	if t < 0.25:
		return 0.0
	var on := _ease((t - 0.25) / 1.3)
	var out := 1.0 - _ease((t - DIM) / (END - DIM - 0.1))
	return (on + 0.35 * _after(IGNITE, t, 0.6)) * out


## 0..1: how much of the shaft of moonlight falls on a point (1 in its middle, less to the sides).
func beam_at(at: Vector2) -> float:
	var axis := BEAM_FLOOR - BEAM_TOP
	var along := clampf((at - BEAM_TOP).dot(axis) / axis.length_squared(), 0.0, 1.0)
	var middle := BEAM_TOP + axis * along
	var across := at.distance_to(middle) / lerpf(BEAM_TOP_HALF, BEAM_FLOOR_HALF, along)
	return exp(-across * across * 1.6)


## 0..1: how red everything turns for a moment when a drop of blood lands.
func red() -> float:
	var r := 0.0
	for start in DROPS:
		r += 0.55 * _after(start + DROP_FALL, t, 0.3)
	return minf(r, 1.0)


## 0..1: the light of the kratt's eyes catching fire.
func ember() -> float:
	return _after(IGNITE, t, 0.5)


## 0..1: the black over everything, at the very start and the very end.
func blackness() -> float:
	return maxf(1.0 - _ease(t / 0.5), _ease((t - DIM - 0.2) / (END - DIM - 0.2)))


func drops_landed() -> int:
	var n := 0
	for start in DROPS:
		if t >= start + DROP_FALL:
			n += 1
	return n


## Where things are on screen, from the kratt's own drawing.
func eye_screen() -> Vector2:
	return kratt.position + kratt.eye_point * SCALE


func _crown() -> Vector2:
	return eye_screen() + Vector2(-7.0, -27.0)


func _light_tint(at: Vector2) -> Color:
	var k := (0.42 + 0.58 * beam_at(at)) * light_level()
	var c := Color(MOONLIGHT.r * k, MOONLIGHT.g * k, MOONLIGHT.b * k)
	var r := red()
	return Color(c.r * (1.0 + 0.3 * r), c.g * (1.0 - 0.5 * r), c.b * (1.0 - 0.55 * r))


# ---------------- the kratt ----------------

func _update_kratt() -> void:
	if kratt == null:
		return
	kratt.show_body = t >= BODY_SHOW
	kratt.lifeless = t < IGNITE
	kratt.burning = t >= IGNITE and t < CALM_END
	kratt.heat = 1.0 - _ease((t - CALM) / (CALM_END - CALM))
	var jolt := 0.6 * _after(SKULL + 1.2, t, 0.2)
	for start in DROPS:
		jolt += _after(start + DROP_FALL, t, 0.25)
	kratt.shudder = minf(jolt, 1.0)
	var pose := _skull_pose()
	kratt.head_shift = pose[0]
	kratt.head_turn = pose[1]
	var lit := _light_tint(SKULL_AT if t < SKULL + 0.6 else CORE)
	kratt.modulate = Color(lit.r + 0.4 * ember(), lit.g + 0.25 * ember(), lit.b + 0.1 * ember(), 1.0)


## The skull's shift (in the kratt's own pixels) and turn: lying on the floor, lifting, flying
## up in an arc onto the pole and landing with a little bounce.
func _skull_pose() -> Array:
	var on_floor: Vector2 = (SKULL_AT - kratt.position) / SCALE - kratt.head_pivot
	if t < SKULL:
		return [on_floor, SKULL_TURN]
	var lifted := on_floor + Vector2(0.0, -18.0 / SCALE)
	var lift := _ease((t - SKULL) / 0.4)
	if t < SKULL + 0.4:
		return [on_floor.lerp(lifted, lift), lerpf(SKULL_TURN, 1.0, lift)]
	if t < SKULL + 1.2:
		var u := _ease((t - SKULL - 0.4) / 0.8)
		var top := lifted * 0.5 + Vector2(0.0, -120.0 / SCALE)
		return [lifted.lerp(top, u).lerp(top.lerp(Vector2.ZERO, u), u), lerpf(1.0, 0.0, u)]
	var land := t - SKULL - 1.2
	if land < 0.2:
		return [Vector2(0.0, -3.0 / SCALE * sin(PI * land / 0.2)), 0.0]
	return [Vector2.ZERO, 0.0]


# ---------------- the farm things ----------------

func _items() -> Array:
	return [
		{"tex": pitchfork, "at": Vector2(440, 656), "turn": -1.52, "size": 1.8},
		{"tex": sack, "at": Vector2(548, 624), "turn": 0.1, "size": 2.1},
		{"stick": 82.0, "at": Vector2(628, 668), "turn": 0.12},
		{"straw": 0, "at": Vector2(690, 650), "turn": 0.0},
		{"tex": scythe, "at": Vector2(770, 644), "turn": -1.42, "size": 1.85},
		{"stick": 66.0, "at": Vector2(722, 676), "turn": -0.3},
		{"tex": shovel, "at": Vector2(890, 660), "turn": 1.55, "size": 1.85},
		{"straw": 1, "at": Vector2(580, 680), "turn": 0.4},
		{"stick": 88.0, "at": Vector2(830, 684), "turn": 2.95},
	]


## Where a farm thing is: lying, lifting and wobbling, then whirling in to the middle.
func _item_state(k: int, item: Dictionary) -> Dictionary:
	var at: Vector2 = item["at"]
	var turn: float = item.get("turn", 0.0)
	var start := ASSEMBLE + k * ITEM_GAP
	var lift := _ease((t - start) / LIFT)
	var pos := at + Vector2(0.0, -22.0 * lift + sin(t * 9.0 + k) * 2.0 * lift)
	turn += sin(t * 6.0 + k) * 0.08 * lift
	var u := clampf((t - start - LIFT) / SPIRAL, 0.0, 1.0)
	if u > 0.0:
		var rel := at + Vector2(0.0, -22.0) - CORE
		var flat := Vector2(rel.x, rel.y / 0.55)
		var r := flat.length() * (1.0 - _ease(u))
		var a := flat.angle() + u * u * TAU * 1.4
		pos = CORE + Vector2(cos(a), sin(a) * 0.55) * r
		turn += u * u * TAU * 1.2
	return {"pos": pos, "turn": turn, "size": 1.0 - 0.75 * _ease(u), "alpha": 1.0 - smoothstep(0.7, 1.0, u)}


func _draw() -> void:
	if not playing:
		return
	# straw scattered over the floor in the moonlight
	for j in 70:
		var at := Vector2(200.0 + 860.0 * _rand(j * 5 + 1), 646.0 + 70.0 * _rand(j * 5 + 2))
		var ang := (_rand(j * 5 + 3) - 0.5) * 1.2
		var length := 6.0 + 9.0 * _rand(j * 5 + 4)
		var dir := Vector2(cos(ang), sin(ang) * 0.4) * length * 0.5
		draw_line(at - dir, at + dir, STRAW * _light_tint(at), 1.3, true)
	# the farm things, until they vanish into the whirl
	var items := _items()
	for k in items.size():
		var item: Dictionary = items[k]
		var state := _item_state(k, item)
		if state["alpha"] <= 0.0:
			continue
		var tint := _light_tint(state["pos"])
		tint.a = state["alpha"]
		draw_set_transform(state["pos"], state["turn"], Vector2.ONE * state["size"])
		if item.has("tex") and item["tex"] != null:
			var tex: Texture2D = item["tex"]
			var size: Vector2 = tex.get_size() * float(item["size"])
			draw_texture_rect(tex, Rect2(-size * 0.5, size), false, tint)
		elif item.has("stick"):
			var half: float = item["stick"] * 0.5
			draw_line(Vector2(-half, 0), Vector2(half, 0), INK * Color(1, 1, 1, tint.a), 6.0, true)
			draw_line(Vector2(-half + 1.5, 0), Vector2(half - 1.5, 0), WOOD * tint, 3.6, true)
			draw_line(Vector2(half * 0.3, 0), Vector2(half * 0.55, -7.0), WOOD * tint, 2.2, true)
		else:
			for s in 9:
				var a := -0.5 + s * 0.12 + float(item["straw"]) * 0.3
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a) * 0.5) * (16.0 + 8.0 * _rand(s + 30)), STRAW * tint, 1.6, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# the whirl of straw
	var whirl := clampf((t - ASSEMBLE - 0.2) / 3.0, 0.0, 1.0)
	if whirl > 0.0 and t < BODY_SHOW + 0.3:
		var fade := _ease((t - ASSEMBLE - 0.2) / 0.4) * (1.0 - _ease((t - BODY_SHOW + 0.2) / 0.5))
		for j in 70:
			var a := TAU * _rand(j * 3 + 11) + (3.5 + 2.5 * _rand(j * 3 + 12)) * (t - ASSEMBLE) * (1.0 + 0.5 * whirl)
			var r := (70.0 + 200.0 * _rand(j * 3 + 13)) * (1.0 - 0.6 * whirl)
			var p := CORE + Vector2(cos(a), sin(a) * 0.5) * r + Vector2(0.0, -30.0 * whirl)
			var along := Vector2(-sin(a), cos(a) * 0.5).normalized() * (6.0 + 5.0 * _rand(j))
			var c := STRAW * _light_tint(p)
			c.a = fade
			draw_line(p - along, p + along, c, 1.5, true)


func _draw_over() -> void:
	if not playing:
		return
	# the cloud of dust where the farm things meet, and the little puff when the skull lands
	var cloud := _ease((t - PUFF) / 0.45) * (1.0 - _ease((t - BODY_SHOW - 0.2) / 0.7))
	if cloud > 0.0:
		var spread := 0.5 + 0.8 * _ease((t - PUFF) / 1.4)
		for j in 14:
			var ang := j * 2.4 + t * (0.3 + 0.2 * _rand(j + 60))
			var off := Vector2(cos(ang) * 70.0, sin(ang) * 48.0 - 20.0) * spread * (0.4 + 0.6 * _rand(j + 70))
			var c := (DUST * 0.62 * _light_tint(CORE + off)).lerp(Color(0.08, 0.07, 0.06), 0.25)
			c.a = (0.42 + 0.3 * _rand(j + 80)) * cloud
			_soft(over, CORE + off, 55.0 + 45.0 * _rand(j + 50), c)
	var landed := t - SKULL - 1.2
	if landed > 0.0 and landed < 0.7:
		var c := DUST * _light_tint(CORE)
		c.a = 0.5 * (1.0 - landed / 0.7)
		_soft(over, eye_screen() + Vector2(10.0, 30.0), 30.0 + 50.0 * landed, c)
	# three drops of blood
	var crown := _crown()
	var offsets := [-5.0, 3.0, -1.0]
	for i in DROPS.size():
		var start: float = DROPS[i]
		var hit := crown + Vector2(offsets[i], 0.0)
		if t >= start and t < start + DROP_FALL:
			var u := (t - start) / DROP_FALL
			_draw_drop(Vector2(hit.x, lerpf(-30.0, hit.y, u * u)), u)
		var since := t - start - DROP_FALL
		if since >= 0.0:
			if since < 0.4:                              # a little splash
				for s in 6:
					var ang := PI + PI * (0.1 + 0.8 * _rand(i * 10 + s))
					var vel := Vector2(cos(ang), sin(ang)) * (70.0 + 70.0 * _rand(i * 10 + s + 5))
					var p := hit + vel * since + Vector2(0.0, 600.0) * since * since
					over.draw_circle(p, 1.7, Color(BLOOD, 1.0 - since / 0.4), true, -1.0, true)
			var stain := 2.4 + 2.2 * _ease(since / 0.15)   # it soaks into the bone and stays
			over.draw_circle(hit + Vector2(0.0, 2.0), stain, Color(BLOOD_DARK, 0.9), true, -1.0, true)
			over.draw_circle(hit + Vector2(0.6, 6.0), stain * 0.45, Color(BLOOD_DARK, 0.8), true, -1.0, true)


func _draw_drop(at: Vector2, u: float) -> void:
	var r := 5.4
	var tail := at + Vector2(0.0, -r * (2.0 + 3.5 * u))
	over.draw_colored_polygon(PackedVector2Array([tail, at + Vector2(r * 0.96, -r * 0.25), at + Vector2(-r * 0.96, -r * 0.25)]), BLOOD)
	over.draw_circle(at, r, BLOOD, true, -1.0, true)
	over.draw_circle(at + Vector2(-1.4, -1.3), 1.2, BLOOD_SHINE, true, -1.0, true)


func _draw_glow() -> void:
	if not playing:
		return
	var light := light_level()
	# dust drifting down through the shaft of moonlight
	for j in 46:
		var along := fposmod(_rand(j * 7 + 2) + t * (0.012 + 0.01 * _rand(j * 7 + 3)), 1.0)
		var middle := BEAM_TOP.lerp(BEAM_FLOOR, along)
		var half := lerpf(BEAM_TOP_HALF, BEAM_FLOOR_HALF, along)
		var p := middle + Vector2((_rand(j * 7 + 1) - 0.5) * 1.6 * half + sin(t * 0.7 + j) * 6.0, 0.0)
		var a := 0.5 * beam_at(p) * light * smoothstep(0.0, 0.08, along) * (1.0 - smoothstep(0.9, 1.0, along))
		glow.draw_circle(p, 1.1 + 0.6 * _rand(j * 7 + 4), Color(0.95, 0.93, 0.86, a), true, -1.0, true)
	# sparks in the whirl
	var whirl := clampf((t - ASSEMBLE - 0.4) / 2.8, 0.0, 1.0)
	if whirl > 0.0 and t < BODY_SHOW:
		for j in 26:
			var a := TAU * _rand(j * 3 + 71) + (4.0 + 3.0 * _rand(j * 3 + 72)) * (t - ASSEMBLE)
			var r := (40.0 + 120.0 * _rand(j * 3 + 73)) * (1.0 - 0.6 * whirl)
			var p := CORE + Vector2(cos(a), sin(a) * 0.5) * r + Vector2(0.0, -30.0 * whirl)
			var flick := 0.5 + 0.5 * sin(t * 23.0 + j * 1.7)
			glow.draw_circle(p, 1.4, Color(EMBER, 0.8 * flick * (1.0 - _ease((t - BODY_SHOW + 0.4) / 0.4))), true, -1.0, true)
	# its eyes catch fire
	if t >= IGNITE:
		var eye := eye_screen()
		var b := (t - IGNITE) / 0.8
		if b < 1.0:
			_soft(glow, eye, 40.0 + 260.0 * b, Color(ORANGE, 0.9 * (1.0 - b) * (1.0 - b)))
			_soft(glow, eye, 18.0 + 50.0 * b, Color(EMBER, 1.0 - b))
		var burn := 1.0 - _ease((t - CALM) / (CALM_END - CALM))
		_soft(glow, eye, 34.0, Color(ORANGE, 0.35 * burn * light))


func _soft(layer: Control, at: Vector2, radius: float, color: Color) -> void:
	if color.a > 0.002:
		layer.draw_texture_rect(glow_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)
