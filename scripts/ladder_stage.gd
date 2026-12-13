extends Control
## The last night, drawn. The loaves you baked become a ladder of bread up to the sky, rung by
## rung, and the kratt climbs it. With every loaf the ladder needs, it reaches the moon: the kratt
## blazes up at the top and falls across the sky like a star, behind the trees. With too few, the
## ladder stops short (the missing rungs show as ghosts), and the kratt climbs back down and goes
## looking for work, while the dark closes in on its glowing eye.
## Everything follows from `t`, the time since the order, so skipping just jumps `t` to the end.
## Positions are on the farm picture: this node sits in ladder_night's World, which the camera
## moves, and y goes below 0 above the picture's top edge. The bread is drawn like the game's
## props, ink outlines over muted colours; the climber is the same kratt as in the day.

const KrattScene = preload("res://scenes/kratt.tscn")

const INK := Color(0.05, 0.04, 0.03)
const CRUST := Color(0.47, 0.31, 0.16)
const CRUMB := Color(0.66, 0.48, 0.28)
const MOONLIT := Color(0.82, 0.82, 0.76)
const GHOST := Color(0.86, 0.8, 0.68)
const ORANGE := Color(0.91, 0.38, 0.08)
const EMBER := Color(1.0, 0.74, 0.38)
const FIRELIGHT := Color(1.0, 0.7, 0.4)

const BASE := Vector2(880, 640)        # the foot of the ladder
const RAIL_GAP := 84.0                 # between the two rails
const SPACING := 48.0                  # between rungs
const FIRST := 34.0                    # the lowest rung, above the ground
const STAND := Vector2(790, 640)       # where the kratt waits for the order
const HEAP := Vector2(968, 642)        # your loaves, waiting on the ground
const HOUSE_SIDE := 620.0              # where it walks after coming down with no more work
const FOCUS := 300.0                   # the camera keeps the climbing kratt's feet this far down the screen
const LANDING := Vector2(360, 462)     # where the falling star goes down behind the trees

const BUILD_EACH := 0.15               # seconds per rung going up
const POP := 0.22                      # a rung pops into place
const GHOSTS_IN := 0.8                 # the missing rungs fade in
const WALK := 0.7                      # over to the ladder
const CLIMB_EACH := 0.25
const AT_TOP := 0.5
const BLAZE := 1.1                     # it heats up at the top
const FALL := 3.6                      # the falling star crosses the sky
const AFTER_FALL := 1.6
const REACH := 1.5                     # it reaches for rungs that aren't there
const DOWN_EACH := 0.15
const PROWL := 2.4                     # it walks off towards the house
const CLOSE := 2.2                     # the dark closes in
const AFTER_CLOSE := 0.6
const SPARKS := 80
const TAIL := 36

var loaves := 0            # bread the player has
var loaves_needed := 18
var success := false
var playing := false
var finished := false
var t := 0.0
var kratt: Control = null
var fire: Control = null   # the flames, drawn with their light added on top of the night
var glow_texture: GradientTexture2D   # a soft round light, for the flames (and the eye in the dark)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kratt = KrattScene.instantiate()
	add_child(kratt)
	fire = Control.new()
	fire.name = "Fire"
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fire.material = glow
	fire.draw.connect(_draw_fire)
	add_child(fire)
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
	_update_kratt()


func start() -> void:
	playing = true
	finished = false
	t = 0.0
	_refresh()


func step(delta: float) -> void:
	if not playing:
		return
	t += delta
	if t >= end_time():
		finished = true
	_refresh()


## Jumps to the end.
func skip() -> void:
	if not playing:
		return
	t = maxf(t, end_time())
	finished = true
	_refresh()


func _process(delta: float) -> void:
	step(delta)


func _refresh() -> void:
	_update_kratt()
	queue_redraw()
	if fire != null:
		fire.queue_redraw()


# ---------------- the plan: rungs and times ----------------

## Rungs in the ladder: all of them with enough bread, otherwise one per loaf.
func built() -> int:
	return loaves_needed if success else clampi(loaves, 0, loaves_needed)


func rung_y(i: int) -> float:
	return BASE.y - FIRST - i * SPACING


## Where the kratt stands at the top: the highest rung, or the ground if there are none.
func top_y() -> float:
	return rung_y(built() - 1) if built() > 0 else BASE.y


func _times() -> Dictionary:
	var n := built()
	var d := {}
	d["build_end"] = n * BUILD_EACH + (POP if n > 0 else 0.0)
	d["walk"] = d["build_end"] + (0.25 if success else GHOSTS_IN)
	d["climb"] = d["walk"] + WALK
	d["top"] = d["climb"] + n * CLIMB_EACH
	d["blaze"] = d["top"] + AT_TOP
	if success:
		d["ignite"] = d["blaze"] + BLAZE
		d["end"] = d["ignite"] + FALL + AFTER_FALL
	else:
		d["down"] = d["blaze"] + REACH
		d["bottom"] = d["down"] + n * DOWN_EACH
		d["close"] = d["bottom"] + 0.5
		d["end"] = d["close"] + maxf(PROWL - 0.5, CLOSE) + AFTER_CLOSE
	return d


func end_time() -> float:
	return _times()["end"]


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _rand(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


# ---------------- where things are at time t ----------------

func kratt_feet() -> Vector2:
	var d := _times()
	if not playing or t < d["walk"]:
		return STAND
	if t < d["climb"]:
		return STAND.lerp(BASE, _ease((t - d["walk"]) / WALK))
	if t < d["top"]:
		var k := _ease((t - d["climb"]) / maxf(d["top"] - d["climb"], 0.001))
		return Vector2(BASE.x, lerpf(BASE.y, top_y(), k))
	if success:
		return Vector2(BASE.x, top_y())
	if t < d["down"]:
		var hop := 0.0
		var r: float = t - d["blaze"]
		if r > 0.0 and r < 0.8:                   # two little jumps for the next rung
			hop = -10.0 * absf(sin(r / 0.4 * PI))
		return Vector2(BASE.x, top_y() + hop)
	if t < d["bottom"]:
		var k := _ease((t - d["down"]) / maxf(d["bottom"] - d["down"], 0.001))
		return Vector2(BASE.x, lerpf(top_y(), BASE.y, k))
	return Vector2(lerpf(BASE.x, HOUSE_SIDE, _ease((t - d["bottom"]) / PROWL)), BASE.y)


## World y at the top of the screen: 0 shows the farm, less looks up the ladder.
func camera() -> float:
	if not playing:
		return 0.0
	var d := _times()
	if success and t >= d["ignite"]:
		var k: float = (t - d["ignite"] - 0.25) / FALL
		return lerpf(minf(0.0, top_y() - FOCUS), 0.0, _ease(k))
	return minf(0.0, kratt_feet().y - FOCUS)


func _fall_u(k: float) -> float:
	return pow(clampf(k, 0.0, 1.0), 1.55)     # slow at first, falling faster and faster


func _fire_point(u: float) -> Vector2:
	var p0 := Vector2(BASE.x, top_y() - 52.0)
	var p1 := p0 + Vector2(-300.0, -230.0)
	return p0.lerp(p1, u).lerp(p1.lerp(LANDING, u), u)


func _horizon_fade(p: Vector2) -> float:
	return 1.0 - smoothstep(432.0, 470.0, p.y)  # it goes down behind the trees and the fog


## 0..1: firelight on the night, from the kratt blazing up to the star going down.
func flash() -> float:
	if not (playing and success):
		return 0.0
	var d := _times()
	if t < d["blaze"]:
		return 0.0
	if t < d["ignite"]:
		return 0.12 * (t - d["blaze"]) / BLAZE
	var e: float = t - d["ignite"]
	if e < FALL:
		return (0.12 + 0.88 * exp(-e / 0.45)) * maxf(_horizon_fade(_fire_point(_fall_u(e / FALL))), 0.35)
	return 0.3 * (1.0 - clampf((e - FALL) / AFTER_FALL, 0.0, 1.0))


## World position the firelight comes from.
func flash_point() -> Vector2:
	if not (playing and success):
		return Vector2(BASE.x, top_y() - 52.0)
	var d := _times()
	if t < d["ignite"]:
		return Vector2(BASE.x, top_y() - 52.0)
	return _fire_point(_fall_u((t - d["ignite"]) / FALL))


## 0..1: how far the dark has closed in on the kratt (only when the ladder was too short).
func darkness() -> float:
	if not playing or success:
		return 0.0
	return _ease((t - _times()["close"]) / CLOSE)


## World position of the kratt's glowing eye.
func eye_point() -> Vector2:
	if kratt == null:
		return BASE
	var local: Vector2 = kratt.eye_point
	if local == Vector2.ZERO:
		local = Vector2(kratt.size.x * 0.5 - 9.0, kratt.size.y - 75.0)
	return kratt.position + local


func _update_kratt() -> void:
	if kratt == null:
		return
	var d := _times()
	kratt.position = kratt_feet() - Vector2(kratt.size.x * 0.5, kratt.size.y)
	kratt.visible = not (playing and success and t >= d["ignite"])
	var blazing: bool = playing and t >= d["blaze"]
	kratt.burning = blazing
	kratt.heat = 1.0 if blazing else 0.3


# ---------------- drawing ----------------

## Colours under the moon: darker and greyer, and warm again in firelight.
func _lit(c: Color, light: float) -> Color:
	var grey := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var moonlit := Color(grey, grey * 0.95, grey * 0.86).lerp(c, 0.5) * 0.68
	moonlit.a = 1.0
	return moonlit.lerp(c.lerp(FIRELIGHT, 0.35), clampf(light, 0.0, 1.0))


func _draw() -> void:
	var n := built()
	var light := flash() * 0.8
	var placed := clampf(t / BUILD_EACH, 0.0, float(n)) if playing else 0.0
	# your loaves on the ground, used up as the ladder goes up
	var heap := mini(loaves, 9)
	var left := heap
	if playing:
		left = int(ceil(heap * (1.0 - placed / maxf(n, 1.0))))
	_draw_heap(left, light)
	if not playing:
		return
	# the missing rungs, faint, all the way up to where the ladder should have reached
	if not success:
		var show := clampf((t - _times()["build_end"]) / GHOSTS_IN, 0.0, 1.0)
		if show > 0.0:
			_draw_ghosts(n, show)
	if placed <= 0.0:
		return
	# two braided loaves for rails, growing with the rungs
	var rail_top := BASE.y - FIRST - (placed - 1.0) * SPACING - 24.0
	rail_top = minf(rail_top, BASE.y - 14.0)
	for side in [-1.0, 1.0]:
		_draw_rail(BASE.x + side * RAIL_GAP * 0.5, BASE.y + 4.0, rail_top, side, light)
	# loaves for rungs, each popping into place
	for i in n:
		var p := clampf((t - i * BUILD_EACH) / POP, 0.0, 1.0)
		if p <= 0.0:
			break
		var x := p - 1.0
		var pop := 1.0 + 2.70158 * x * x * x + 1.70158 * x * x     # overshoots a little, then settles
		_draw_rung(i, pop, light)


func _draw_rail(x: float, bottom: float, top: float, side: float, light: float) -> void:
	var y := bottom
	var i := 0
	while y > top:
		var off := (2.4 if i % 2 == 0 else -2.4) * side
		var shade := CRUST.lerp(CRUMB, 0.2 + 0.15 * float(i % 3))
		_blob(Vector2(x + off, y), Vector2(6.4, 7.8), (0.45 if i % 2 == 0 else -0.45) * side, _lit(shade.darkened(0.08), light))
		y -= 8.5
		i += 1


## A knot of dough in the braided rails.
func _blob(c: Vector2, radius: Vector2, angle: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 14:
		var a := TAU * k / 14.0
		pts.append(c + Vector2(cos(a) * radius.x, sin(a) * radius.y).rotated(angle))
	draw_colored_polygon(pts, color)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, 1.3, true)
	draw_arc(c + Vector2(-1.0, -1.5), radius.x * 0.55, PI * 1.1, PI * 1.55, 5, Color(MOONLIT, 0.22), 1.2, true)


func _draw_rung(i: int, scale: float, light: float) -> void:
	var wob := _rand(i * 7 + 2) - 0.5
	var center := Vector2(BASE.x + wob * 3.0, rung_y(i))
	_draw_loaf(center, (RAIL_GAP * 0.5 + 9.0 + wob * 6.0) * scale, 10.5 * scale, (_rand(i * 7 + 5) - 0.5) * 0.08, i, light)


## A loaf of rye bread: domed on top, scored three times, moonlight along its back.
func _draw_loaf(c: Vector2, half_w: float, half_h: float, tilt: float, index: int, light: float) -> void:
	if half_w < 1.0:
		return
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var s := sin(a)
		pts.append(c + Vector2(cos(a) * half_w, s * half_h * (1.2 if s < 0.0 else 0.75)).rotated(tilt))
	draw_colored_polygon(pts, _lit(CRUST, light))
	var top := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		top.append(c + Vector2(cos(a) * half_w * 0.84, sin(a) * half_h * 1.05 - 1.0).rotated(tilt))
	draw_colored_polygon(top, _lit(CRUMB.lerp(CRUST, 0.25 + 0.15 * float(index % 3)), light))
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, 1.6, true)
	for s in 3:
		var x := -half_w * 0.5 + s * half_w * 0.5
		var a := c + Vector2(x - half_h * 0.33, -half_h * 0.7).rotated(tilt)
		var b := c + Vector2(x + half_h * 0.33, -half_h * 0.1).rotated(tilt)
		draw_line(a, b, Color(INK, 0.75), 1.3, true)
	var shine := PackedVector2Array()
	for k in 7:
		var a := PI + PI * (0.15 + 0.5 * k / 6.0)
		shine.append(c + Vector2(cos(a) * half_w * 0.8, sin(a) * half_h * 1.05 - 0.5).rotated(tilt))
	draw_polyline(shine, Color(MOONLIT, 0.28), 1.4, true)


func _draw_heap(count: int, light: float) -> void:
	var spots := [Vector2(-45, 0), Vector2(-15, 0), Vector2(15, 0), Vector2(45, 0),
		Vector2(-30, -14), Vector2(0, -14), Vector2(30, -14), Vector2(-15, -27), Vector2(15, -27)]
	for i in mini(count, spots.size()):
		_draw_loaf(HEAP + spots[i], 15.0, 8.0, (_rand(i + 40) - 0.5) * 0.2, i, light)


func _draw_ghosts(n: int, show: float) -> void:
	var from_y := rung_y(n - 1) - 24.0 if n > 0 else BASE.y
	var to_y := rung_y(loaves_needed - 1) - 24.0
	for side in [-1.0, 1.0]:
		var x: float = BASE.x + side * RAIL_GAP * 0.5
		var y := from_y
		while y > to_y:
			var a := show * (0.16 + 0.05 * sin(t * 2.2 + y * 0.05))
			draw_line(Vector2(x, y), Vector2(x, maxf(y - 7.0, to_y)), Color(GHOST, a), 1.4, true)
			y -= 13.0
	for i in range(n, loaves_needed):
		var c := Vector2(BASE.x, rung_y(i))
		var a := show * (0.18 + 0.07 * sin(t * 2.2 + i * 0.9))
		var pts := PackedVector2Array()
		for k in 25:
			var ang := TAU * k / 24.0
			var s := sin(ang)
			pts.append(c + Vector2(cos(ang) * (RAIL_GAP * 0.5 + 9.0), s * 10.5 * (1.2 if s < 0.0 else 0.75)))
		for k in range(0, 24, 2):                 # dashed: an outline of bread that isn't there
			draw_line(pts[k], pts[k + 1], Color(GHOST, a), 1.4, true)


func _draw_fire() -> void:
	if not (playing and success):
		return
	var d := _times()
	var chest := Vector2(BASE.x, top_y() - 52.0)
	if t >= d["blaze"] and t < d["ignite"]:        # heating up at the top
		var h: float = (t - d["blaze"]) / BLAZE
		_light(chest, 40.0 + 70.0 * h, Color(ORANGE, 0.2 + 0.4 * h * h))
	if t < d["ignite"]:
		return
	var e: float = t - d["ignite"]
	if e < 0.8:                                    # it bursts into flame
		var b := e / 0.8
		_light(chest, 70.0 + 330.0 * b, Color(ORANGE, 0.95 * (1.0 - b) * (1.0 - b)))
		_light(chest, 30.0 + 90.0 * b, Color(EMBER, 1.0 - b))
	var k := e / FALL
	for j in SPARKS:                               # sparks shed along the way, falling and dying
		var k0 := float(j) / SPARKS * 0.95
		var age := e - k0 * FALL
		var life := 0.5 + 0.9 * _rand(j * 3 + 3)
		if age < 0.0 or age > life:
			continue
		var ang := TAU * _rand(j * 3 + 1)
		var vel := Vector2(cos(ang), sin(ang)) * (25.0 + 70.0 * _rand(j * 3 + 2))
		var p := _fire_point(_fall_u(k0)) + vel * age + Vector2(0.0, 40.0) * age * age
		var f := (1.0 - age / life) * _horizon_fade(p)
		fire.draw_circle(p, 0.9 + 1.0 * f, Color(EMBER.lerp(ORANGE, 1.0 - f), 0.9 * f), true, -1.0, true)
	_draw_tail(minf(k, 1.0 + TAIL * 0.011))
	if k <= 1.0:                                   # the star itself
		var p := _fire_point(_fall_u(k))
		var f := _horizon_fade(p)
		var flick := 1.0 + 0.1 * sin(t * 31.0) + 0.07 * sin(t * 17.0)
		_light(p, 90.0 * flick, Color(ORANGE, 0.4 * f))
		_light(p, 34.0 * flick, Color(ORANGE, 0.9 * f))
		_light(p, 14.0, Color(EMBER, f))
		fire.draw_circle(p, 3.6, Color(1.0, 0.95, 0.85, f), true, -1.0, true)
	else:                                          # gone down far off: a glow behind the trees
		var g := clampf((e - FALL) / AFTER_FALL, 0.0, 1.0)
		_light(LANDING + Vector2(0.0, -6.0), 190.0, Color(ORANGE, 0.42 * (1.0 - g) * minf(1.0, (e - FALL) * 6.0)))


## A soft round light (the flames draw with their light added to the night).
func _light(at: Vector2, radius: float, color: Color) -> void:
	if color.a > 0.002:
		fire.draw_texture_rect(glow_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## The falling star's tail: a ribbon that thins and fades behind it, with a soft glow along it.
func _draw_tail(k: float) -> void:
	var pts: Array[Vector2] = []
	for i in TAIL + 1:
		var ki := k - i * 0.011
		if ki < 0.0:
			break
		pts.append(_fire_point(_fall_u(minf(ki, 1.0))))
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.distance_to(b) < 0.5:
			continue
		var side := (b - a).normalized().orthogonal()
		var s0 := 1.0 - float(i) / TAIL
		var s1 := 1.0 - float(i + 1) / TAIL
		var f0 := _horizon_fade(a) * s0
		var f1 := _horizon_fade(b) * s1
		var w0 := 1.0 + 8.0 * s0
		var w1 := 1.0 + 8.0 * s1
		fire.draw_polygon(PackedVector2Array([a + side * w0, b + side * w1, b - side * w1, a - side * w0]),
			PackedColorArray([Color(ORANGE, 0.6 * f0 * f0), Color(ORANGE, 0.6 * f1 * f1),
				Color(ORANGE, 0.6 * f1 * f1), Color(ORANGE, 0.6 * f0 * f0)]))
		if i % 5 == 0:
			_light(a, 10.0 + 22.0 * s0, Color(ORANGE, 0.22 * f0))
