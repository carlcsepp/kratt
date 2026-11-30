extends Control
## The kratt, redrawn from the concept sketch: a deer skull on a pole, a sackcloth
## cloak, stick legs on a sickle and a hoe blade, a shovel strapped to its back, a
## scythe blade at the shoulder, a walking staff and a hand cultivator for a claw.
## It is all drawn with shapes in _draw(), so it stays sharp at any window size and
## the colours below are easy to change.
## The day scene sets mode, burning, heat, working and progress every frame. Walking
## and which way it faces come from how the node moves.

const INK := Color(0.08, 0.07, 0.06)
const PAPER := Color(0.945, 0.925, 0.875)
const ORANGE := Color(0.91, 0.35, 0.05)
const HAY := Color(0.86, 0.80, 0.62)
const BONE := Color(0.96, 0.94, 0.89)
const BONE_SHADE := Color(0.80, 0.78, 0.74)
const CLOTH := Color(0.56, 0.39, 0.21)
const CLOTH_DARK := Color(0.43, 0.28, 0.14)
const WOOD := Color(0.52, 0.32, 0.21)
const WOOD_DARK := Color(0.30, 0.16, 0.10)
const IRON := Color(0.60, 0.61, 0.62)
const IRON_LIGHT := Color(0.88, 0.89, 0.89)
const ROPE := Color(0.32, 0.43, 0.58)
const TINE := Color(0.22, 0.12, 0.07)
const SMOKE := Color(0.30, 0.28, 0.26)
const DUST := Color(0.55, 0.45, 0.32)

const SCALE := 0.70          # figure units -> pixels; the figure is about 145 units tall
const STEP_LENGTH := 15.0    # pixels per step when walking slowly, so the feet don't slide
const MAX_STRIDES := 3.2     # stride cycles per second at most; faster trips become a scuttle

var mode := "normal"      # "normal" or "scarecrow"
var burning := false      # idle: its fuse burns, so it twitches, smokes and its eye glows
var heat := 0.5           # 0..1: how far the fuse has burned down (more smoke, more twitching)
var working := false
var progress := -1.0      # job progress 0..1, or -1 to hide the bar

var _t := 0.0
var _walk := 0.0          # 0..1 blend into the walk cycle
var _run := 0.0           # 0..1 how fast it is going (leans in and takes bigger steps)
var _stride := 0.0        # walk cycle phase, one cycle per two steps
var _facing := -1.0       # -1: faces left as drawn, 1: mirrored to face right
var _last_pos := Vector2.ZERO
var _last_parent: Node = null
var _base := Transform2D.IDENTITY    # figure units -> node: feet, flip and size; things on the ground
var _upper := Transform2D.IDENTITY   # the body's bob and lean, in figure units
var _root := Transform2D.IDENTITY    # _base * _upper: everything carried by the body

# Shapes in figure units: feet at (0, 0), y up is negative, facing left.
var _cloak := PackedVector2Array([
	Vector2(-19, -17), Vector2(-21.5, -30), Vector2(-21.5, -46), Vector2(-21, -60),
	Vector2(-19.5, -72), Vector2(-16, -82), Vector2(-10, -87), Vector2(-3, -90),
	Vector2(5, -93), Vector2(12, -94), Vector2(18, -91), Vector2(22, -84),
	Vector2(24, -74), Vector2(27, -62), Vector2(32, -50), Vector2(35, -38),
	Vector2(35.5, -26), Vector2(33, -17), Vector2(26, -13), Vector2(17, -15.5),
	Vector2(8, -12.5), Vector2(-1, -15.5), Vector2(-10, -12.5)])
var _cloak_shade := PackedVector2Array([
	Vector2(15, -91), Vector2(20.5, -85), Vector2(22.5, -74), Vector2(25.5, -62),
	Vector2(30.5, -50), Vector2(33.5, -38), Vector2(34, -26), Vector2(31.5, -17.5),
	Vector2(26, -18), Vector2(27, -32), Vector2(24.5, -47), Vector2(20, -62),
	Vector2(16.5, -76), Vector2(13.5, -86)])
var _cloak_folds := [
	PackedVector2Array([Vector2(-12, -80), Vector2(-16, -62), Vector2(-15, -42), Vector2(-17, -20)]),
	PackedVector2Array([Vector2(2, -86), Vector2(-1, -66), Vector2(1, -44), Vector2(-1, -18)]),
	PackedVector2Array([Vector2(13, -88), Vector2(10, -70), Vector2(13, -50), Vector2(11, -17)]),
	PackedVector2Array([Vector2(-8, -58), Vector2(6, -54), Vector2(20, -56), Vector2(29, -52)])]
var _scare_cloak := PackedVector2Array([
	Vector2(-16, -25), Vector2(-19, -40), Vector2(-22, -56), Vector2(-33, -66),
	Vector2(-41, -72), Vector2(-40, -80), Vector2(-28, -83), Vector2(-14, -84),
	Vector2(-4, -87), Vector2(8, -87), Vector2(18, -84), Vector2(30, -83),
	Vector2(41, -80), Vector2(41, -72), Vector2(33, -66), Vector2(22, -56),
	Vector2(19, -40), Vector2(16, -25), Vector2(6, -22), Vector2(-5, -23)])
var _scare_folds := [
	PackedVector2Array([Vector2(-30, -78), Vector2(-24, -66), Vector2(-14, -50), Vector2(-10, -26)]),
	PackedVector2Array([Vector2(1, -84), Vector2(-1, -62), Vector2(1, -42), Vector2(0, -23)]),
	PackedVector2Array([Vector2(30, -78), Vector2(23, -66), Vector2(13, -50), Vector2(9, -25)])]
# deer skull, upright: origin at the top of the cranium, snout pointing down (+y)
var _skull := PackedVector2Array([
	Vector2(-6.5, 1.2), Vector2(-3.5, -0.4), Vector2(0, -0.8), Vector2(3.5, -0.4), Vector2(6.8, 1.4),
	Vector2(7.6, 5), Vector2(7.4, 10), Vector2(6.8, 15), Vector2(5.6, 20), Vector2(4.2, 25),
	Vector2(3.2, 30), Vector2(2.6, 34), Vector2(1.6, 37.2), Vector2(0, 38), Vector2(-1.6, 37.2),
	Vector2(-2.4, 34), Vector2(-3, 30), Vector2(-3.6, 25), Vector2(-4.6, 20), Vector2(-6.4, 14),
	Vector2(-7.6, 9), Vector2(-7.6, 5)])
var _skull_shade := PackedVector2Array([
	Vector2(-7.2, 8), Vector2(-6.0, 14), Vector2(-4.3, 20), Vector2(-3.3, 25.5), Vector2(-2.6, 30.5),
	Vector2(-2.0, 35.5), Vector2(-1.4, 31), Vector2(-1.9, 25.5), Vector2(-2.8, 20.5),
	Vector2(-4.4, 14.5), Vector2(-5.8, 9.5)])
var _antlers := [
	# left antler: beam, then tines
	[Vector2(-4.5, 0.5), Vector2(-8, -4), Vector2(-12, -9), Vector2(-16, -13.5), Vector2(-20.5, -19), Vector2(-23.5, -25)],
	[Vector2(-13, -10.5), Vector2(-14.2, -17), Vector2(-13.6, -23.5), Vector2(-11.8, -28.5)],
	[Vector2(-9, -5.5), Vector2(-7.5, -11), Vector2(-6, -15)],
	# right antler: a wide beam sweeping out and up, tines rising from it
	[Vector2(4, 0.5), Vector2(9, -3), Vector2(15, -5), Vector2(22, -6), Vector2(28, -8.5),
		Vector2(32, -13), Vector2(33.5, -19)],
	[Vector2(9.5, -3.4), Vector2(10.5, -9.5), Vector2(9.5, -15)],
	[Vector2(16, -5.2), Vector2(18.5, -11), Vector2(18.5, -17)],
	[Vector2(23, -6.3), Vector2(25.5, -11), Vector2(25.8, -15)]]

@onready var tag: Label = $Tag


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last_pos = position
	_last_parent = get_parent()


func _process(delta: float) -> void:
	_t += delta
	var moving := false
	var speed := 0.0
	if get_parent() == _last_parent and delta > 0.0:
		var d := position - _last_pos
		var dist := d.length()
		# big jumps are the day scene placing it (or moving it through the barn door)
		if dist > 0.01 and dist < 40.0:
			speed = dist / delta
			moving = speed > 6.0
			_stride += minf(dist / (STEP_LENGTH * 2.0), MAX_STRIDES * delta) * TAU
			if absf(d.x) > absf(d.y) * 0.3:
				_facing = 1.0 if d.x > 0.0 else -1.0
	_last_pos = position
	_last_parent = get_parent()
	_walk = move_toward(_walk, 1.0 if moving else 0.0, delta * 5.0)
	_run = move_toward(_run, clampf(speed / 300.0, 0.0, 1.0), delta * 4.0)
	queue_redraw()


func set_tag(text: String) -> void:
	if tag.text != text:
		tag.text = text


# ---------------- pose ----------------

func _pose() -> Dictionary:
	var p := {"lean": 0.0, "bob": 0.0, "leg_f": 0.0, "leg_b": 0.0, "head": 0.0,
		"claw": 0.0, "staff": 0.0, "sway": 0.0, "jitter": Vector2.ZERO,
		"glow": 0.0, "smoke": 0.0}
	var s := sin(_stride)
	if mode == "scarecrow":
		p["lean"] = sin(_t * 1.4) * 0.035
		p["bob"] = -absf(s) * 7.0 * _walk          # hops along on its post
		p["head"] = sin(_t * 1.1) * 0.05
		p["glow"] = 0.55 + 0.1 * sin(_t * 5.0)
		p["smoke"] = 0.15 * heat
		return p
	# walking, or scuttling when it's in a hurry
	var swing := lerpf(0.5, 0.75, _run) * _walk
	p["leg_f"] = s * swing
	p["leg_b"] = -s * swing
	p["bob"] = -absf(cos(_stride)) * lerpf(2.0, 3.5, _run) * _walk
	p["lean"] = lerpf(0.07, 0.22, _run) * _walk
	p["staff"] = sin(_stride + 0.6) * 0.16 * _walk
	p["claw"] = -s * 0.25 * _walk
	p["head"] = sin(_stride * 2.0) * 0.04 * _walk
	p["sway"] = s * 1.2 * _walk
	var still := 1.0 - _walk
	if working:
		# rakes with the cultivator claw
		var k := sin(_t * 7.0)
		p["lean"] += (0.12 + k * 0.07) * still
		p["claw"] += k * 0.7 * still
		p["head"] += k * 0.07 * still
		p["bob"] += -absf(k) * 1.0 * still
	elif burning:
		# twitches in sharp jerks, more often and harder as the fuse burns down
		var rate := lerpf(0.8, 2.4, heat)
		var j := pow(maxf(0.0, sin(_t * TAU * rate)), 20.0)
		var side := 1.0 if int(floor(_t * rate)) % 2 == 0 else -1.0
		p["head"] += j * lerpf(0.2, 0.4, heat) * side
		p["claw"] += j * 0.9 * side
		p["lean"] += j * 0.06 * side
		p["bob"] += sin(_t * 2.2) * 0.6 * still
		p["jitter"] = Vector2(sin(_t * 61.0) * 0.5, cos(_t * 47.0) * 0.35) * heat
		p["glow"] = lerpf(0.45, 1.0, heat) * (0.85 + 0.15 * sin(_t * 13.0))
		p["smoke"] = lerpf(0.35, 1.0, heat)
	else:
		p["bob"] += sin(_t * 2.0) * 0.5 * still
	return p


# ---------------- drawing ----------------

func _draw() -> void:
	var feet := Vector2(size.x * 0.5, size.y)
	var p := _pose()
	# ground shadow (doesn't bob or lean)
	draw_set_transform(feet + Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.16), true, -1.0, true)
	# The body leans with a shear, so anything standing on the ground stays on it.
	# The scarecrow hops as a whole; otherwise only the body bobs over planted feet.
	var hop: float = p["bob"] if mode == "scarecrow" else 0.0
	var shift: Vector2 = Vector2(0.0, hop) + p["jitter"]
	_base = Transform2D(0.0, Vector2(-_facing * SCALE, SCALE), 0.0, feet + shift * SCALE)
	_upper = Transform2D(Vector2(1, 0), Vector2(p["lean"], 1), Vector2(0.0, p["bob"] - hop))
	_root = _base * _upper
	var eye: Vector2
	if mode == "scarecrow":
		eye = _draw_scarecrow(p)
	else:
		eye = _draw_kratt(p)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if p["smoke"] > 0.0:
		_draw_smoke(_root * eye, p["smoke"])
	if working and mode == "normal":
		_draw_dust(_base * Vector2(12, -2))
	# job progress bar above the antlers
	if progress >= 0.0:
		var cx := size.x * 0.5
		draw_rect(Rect2(cx - 26, -22, 52, 7), PAPER)
		draw_rect(Rect2(cx - 26, -22, 52.0 * clampf(progress, 0.0, 1.0), 7), INK)
		draw_rect(Rect2(cx - 26, -22, 52, 7), INK, false, 1.0)


## Returns the eye socket position in figure units (for the smoke).
func _draw_kratt(p: Dictionary) -> Vector2:
	_draw_leg(Vector2(13, -26), Vector2(15, -4), p["leg_b"], false)
	_draw_cloak(_cloak, _cloak_shade, _cloak_folds, p["sway"])
	_draw_leg(Vector2(-3, -38), Vector2(-9, -4), p["leg_f"], true)   # front leg over the cloak
	_draw_claw(Vector2(17, -46), p["claw"])
	_draw_shovel(Vector2(15, -100), Vector2(21, -70), Vector2(0.5, 0.87))
	_draw_staff(Vector2(-30, -58), p["staff"])
	_draw_scythe()
	return _draw_head(Vector2(-15, -122), Vector2(-9, -110), Vector2(0.4, 1.0).normalized(), 0.12 + p["head"], false, p["glow"])


func _draw_scarecrow(p: Dictionary) -> Vector2:
	draw_set_transform_matrix(_base)
	_stick(_upper * Vector2(0, -50), Vector2(0, 0.5), 3.6, WOOD)  # the post
	_draw_leg(Vector2(4, -30), Vector2(6, -9), -0.06, false, false)   # legs dangle
	_draw_leg(Vector2(-3, -30), Vector2(-5, -9), 0.06, true, false)
	_use()
	_stick(Vector2(-45, -80), Vector2(45, -78), 3.0, WOOD)       # staff as the crossbar
	_draw_cloak(_scare_cloak, PackedVector2Array(), _scare_folds, 0.0)
	_use()
	for x in [-40.0, 40.0]:                                       # straw out of the sleeves
		for i in 4:
			var a := Vector2(x, -73.5 + i * 1.6)
			draw_line(a, a + Vector2(signf(x) * (2.0 + i * 1.2), 3.5 + i * 1.3), HAY, 1.1, true)
	_draw_claw(Vector2(36, -72), 0.25 + sin(_t * 1.7) * 0.08)
	return _draw_head(Vector2(-4, -124), Vector2(1, -112), Vector2(0, 1), 0.06 + p["head"], true, p["glow"])


func _use(xf: Transform2D = Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(_root * xf)


## Rotation by `angle` around `pivot`.
static func _turn(pivot: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, pivot) * Transform2D(0.0, -pivot)


## A stick leg swung by `angle` around the hip. Grounded legs keep the foot in the
## ground frame (the swing lifts it a little) while the hip rides along with the body.
func _draw_leg(hip: Vector2, ankle: Vector2, angle: float, front: bool, grounded: bool = true) -> void:
	var a := _turn(hip, angle) * ankle
	var frame := _base if grounded else _root
	var top := _upper * hip if grounded else hip
	draw_set_transform_matrix(frame)
	_stick(top, a, 3.2, WOOD)
	if front:
		var band := top.lerp(a, 0.55)
		var n := (a - top).normalized().orthogonal()
		draw_line(band - n * 2.4, band + n * 2.4, ROPE, 2.2, true)
	draw_set_transform_matrix(frame * Transform2D(angle * 0.3, a))   # the foot stays nearly level
	if front:
		_blade(PackedVector2Array([Vector2(3, -2.0), Vector2(-4, -1.0), Vector2(-11, -0.8),
				Vector2(-18, -1.8), Vector2(-24, -4.4)]),
			PackedVector2Array([Vector2(-24, -4.4), Vector2(-19, 0.9), Vector2(-12, 2.9),
				Vector2(-4, 3.1), Vector2(3.5, 1.4)]))
	else:
		var hoe := PackedVector2Array([Vector2(-4, -2.0), Vector2(10, -3.0), Vector2(12.5, 2.4), Vector2(-4, 2.8)])
		_poly(hoe, IRON, INK, 1.1)
		draw_line(Vector2(-2.5, 1.4), Vector2(10.5, 1.0), IRON_LIGHT, 0.9, true)


func _draw_cloak(outline: PackedVector2Array, shade: PackedVector2Array, folds: Array, sway: float) -> void:
	_use()
	var shape := outline.duplicate()
	for i in shape.size():
		var v := shape[i]
		if v.y > -26.0:
			v.x += sway
			shape[i] = v
	var smooth := _smooth(shape, true)
	draw_colored_polygon(smooth, CLOTH)
	if not shade.is_empty():
		draw_colored_polygon(_smooth(shade, true), CLOTH_DARK)
	for fold in folds:
		draw_polyline(_smooth(fold, false), CLOTH_DARK, 1.1, true)
	_outline(smooth, WOOD_DARK, 1.5)
	# frayed hem
	for i in 7:
		var x := -18.0 + i * 6.0 + sway
		var y := _hem_y(smooth, x)
		draw_line(Vector2(x, y - 0.5), Vector2(x + 0.8 * sin(i * 2.3), y + 2.5 + (i % 3)), WOOD_DARK, 0.8, true)
	# straw poking out of the collar
	var collar := Vector2(-8, -87) if outline == _cloak else Vector2(-6, -85)
	for i in 5:
		var a := collar + Vector2(i * 3.5, -i * 0.8)
		draw_line(a, a + Vector2(-3.0 + i * 1.5, -4.5 + absf(i - 2.0)), HAY, 1.0, true)


## Lowest point of a shape near x (to hang the frayed threads from the hem).
static func _hem_y(pts: PackedVector2Array, x: float) -> float:
	var best := -1e9
	for v in pts:
		if absf(v.x - x) < 1.5 and v.y > best:
			best = v.y
	return best if best > -1e8 else -19.0


func _draw_claw(wrist: Vector2, angle: float) -> void:
	_use(_turn(wrist, angle))
	_stick(wrist + Vector2(1.0, -4.0), wrist + Vector2(0.5, 2.0), 2.4, WOOD)   # handle out of the sleeve
	draw_line(wrist + Vector2(-5.2, 2.2), wrist + Vector2(5.4, 1.6), TINE, 2.0, true)
	for i in 4:
		var x0 := -4.2 + i * 3.0
		var tine := PackedVector2Array([wrist + Vector2(x0, 2.0), wrist + Vector2(x0 - 0.3, 7.5),
			wrist + Vector2(x0 - 1.2, 12.0), wrist + Vector2(x0 - 3.0, 15.0), wrist + Vector2(x0 - 5.2, 15.6)])
		draw_polyline(_smooth(tine, false), TINE, 1.6, true)


func _draw_shovel(top: Vector2, end: Vector2, blade_dir: Vector2) -> void:
	_use()
	var h := (end - top).normalized().orthogonal()
	_stick(top, end, 2.4, WOOD)
	_stick(top - h * 3.2, top + h * 3.2, 2.0, WOOD)   # T grip
	var u := blade_dir.normalized()
	var v := u.orthogonal()
	var blade := PackedVector2Array([end + v * 4.2, end + v * 5.6 + u * 4.0, end + v * 5.0 + u * 10.0,
		end + v * 2.0 + u * 14.0, end + u * 15.5, end - v * 2.0 + u * 14.0, end - v * 5.0 + u * 10.0,
		end - v * 5.6 + u * 4.0, end - v * 4.2])
	_shape(blade, IRON, INK, 1.2)
	draw_line(end + v * 2.6 + u * 4.5, end + v * 3.0 + u * 11.0, IRON_LIGHT, 1.2, true)
	draw_line(end + v * 4.8 + u * 0.6, end - v * 4.8 + u * 0.6, ROPE, 2.4, true)


## The walking staff: its top is held by the body, its foot is planted on the ground.
func _draw_staff(hand: Vector2, angle: float) -> void:
	var swing := _turn(hand, angle)
	var top := _upper * (swing * Vector2(-28, -66))
	var bottom := swing * Vector2(-47, -1)
	draw_set_transform_matrix(_base)
	_stick(top, bottom, 2.6, WOOD)
	_stick(top + Vector2(-5.5, -1.5), top + Vector2(5.0, 1.5), 2.4, WOOD)
	var band := top.lerp(bottom, 0.14)
	draw_line(band + Vector2(-2.6, -0.7), band + Vector2(2.6, 0.7), ROPE, 2.0, true)


func _draw_scythe() -> void:
	_use()
	_stick(Vector2(-4, -86), Vector2(-13, -89), 2.2, WOOD)
	_blade(PackedVector2Array([Vector2(-11, -91.2), Vector2(-20, -93.2), Vector2(-30, -93.4),
			Vector2(-39, -91.2), Vector2(-45, -87)]),
		PackedVector2Array([Vector2(-45, -87), Vector2(-38, -88.6), Vector2(-29, -89.8),
			Vector2(-20, -89.4), Vector2(-11, -87.2)]))


## Pole, antlers and skull. `top` is the top of the cranium, `mount` where the skull is
## tied to its pole (it tilts around that). Returns the eye socket in figure units.
func _draw_head(top: Vector2, mount: Vector2, pole: Vector2, tilt: float, hat: bool, glow: float) -> Vector2:
	var xf := Transform2D(tilt, mount) * Transform2D(0.0, top - mount)
	var base := mount + pole * 24.0
	var pole_top := mount - pole * 19.0
	_use()
	_stick(base, pole_top, 2.6, WOOD)
	_stick(pole_top + Vector2(0.4, 3.0), pole_top + Vector2(-5.5, -4.5), 1.5, WOOD)
	_stick(pole_top + Vector2(0.6, 1.0), pole_top + Vector2(4.0, -6.0), 1.3, WOOD)
	_use(xf)
	_draw_antlers()
	_draw_skull(glow)
	if hat:
		_draw_hat()
	_use()
	if not hat:
		var knot := mount + pole * 13.0
		var across := pole.orthogonal() * 3.0
		draw_line(knot - across, knot + across, ROPE, 2.4, true)
	return xf * Vector2(3.4, 14.5)


func _draw_antlers() -> void:
	var polys: Array = []
	for c in _antlers.size():
		var beam: bool = c == 0 or c == 3
		var pts := _smooth(PackedVector2Array(_antlers[c]), false, 4)
		polys.append(_taper(pts, 3.6 if beam else 2.4, 0.7 if beam else 0.6))
	# all outlines first, then all fills, so tines join the beams without seams
	for poly in polys:
		_outline(poly, INK, 2.4)
	for poly in polys:
		draw_colored_polygon(poly, BONE)
	# streaks of dirt along the beams, like the sketch
	draw_line(Vector2(-9, -5), Vector2(-14, -11.5), Color(WOOD, 0.55), 1.0, true)
	draw_line(Vector2(14, -4.8), Vector2(22, -5.8), Color(WOOD, 0.55), 1.0, true)
	draw_line(Vector2(29.5, -10), Vector2(32, -14.5), Color(WOOD, 0.55), 0.9, true)


func _draw_skull(glow: float) -> void:
	_shape(_skull, BONE, INK, 1.3)
	draw_colored_polygon(_skull_shade, BONE_SHADE)
	draw_polyline(PackedVector2Array([Vector2(-1.5, 1.5), Vector2(-0.6, 4.5), Vector2(-2.2, 7.5)]), BONE_SHADE, 0.7, true)
	draw_polyline(PackedVector2Array([Vector2(-1.0, 18), Vector2(0.4, 24), Vector2(-0.2, 29)]), BONE_SHADE, 0.7, true)
	# far eye socket, near eye socket with its grille of bone
	_ellipse(Vector2(-5.6, 13.5), Vector2(1.2, 2.6), INK, INK)
	_ellipse(Vector2(3.4, 14.5), Vector2(3.3, 5.0), Color(0.20, 0.18, 0.17), INK)
	for i in 3:
		draw_line(Vector2(2.2 + i * 1.2, 11.0), Vector2(2.2 + i * 1.2, 18.0), Color(0.45, 0.43, 0.41), 0.6, true)
	if glow > 0.0:
		var c := Vector2(3.4, 14.8)
		draw_circle(c, 8.0, Color(ORANGE, 0.10 * glow), true, -1.0, true)
		draw_circle(c, 5.0, Color(ORANGE, 0.22 * glow), true, -1.0, true)
		draw_circle(c, 2.4, Color(ORANGE, glow), true, -1.0, true)
		draw_circle(c, 1.0, Color(1.0, 0.85, 0.5, glow), true, -1.0, true)
	# teeth along the jaw and the nostrils
	for i in 4:
		var y := 22.5 + i * 3.0
		draw_line(Vector2(4.4 - i * 0.55, y), Vector2(3.2 - i * 0.55, y + 1.2), INK, 0.7, true)
	draw_line(Vector2(-0.9, 31.5), Vector2(-1.1, 35.5), INK, 0.9, true)
	draw_line(Vector2(0.9, 31.5), Vector2(1.0, 35.5), INK, 0.9, true)


func _draw_hat() -> void:
	_shape(PackedVector2Array([Vector2(-8, 1.0), Vector2(-7, -7.5), Vector2(-2.5, -11),
		Vector2(3, -11), Vector2(7.2, -7.5), Vector2(8.4, 1.0)]), HAY, INK, 1.2)
	draw_line(Vector2(-7.8, -1.6), Vector2(8.2, -1.6), WOOD_DARK, 2.2, true)
	_ellipse(Vector2(0.2, 1.4), Vector2(16.5, 3.2), HAY, INK)
	for i in 5:
		var x := -13.0 + i * 6.5
		draw_line(Vector2(x, 3.6), Vector2(x - 0.8, 6.0), HAY.darkened(0.25), 0.8, true)


func _draw_smoke(origin: Vector2, amount: float) -> void:
	for i in 6:
		var ph := fposmod(_t * 0.55 + i / 6.0, 1.0)
		var pos := origin + Vector2(sin(ph * 6.0 + i * 1.7) * 3.0 * ph, -ph * 30.0)
		var a := (1.0 - ph) * minf(ph * 6.0, 1.0) * 0.35 * amount
		draw_circle(pos, 1.5 + ph * 5.5, Color(SMOKE, a), true, -1.0, true)
	if amount > 0.6:
		for i in 3:
			var ph := fposmod(_t * 0.9 + i / 3.0, 1.0)
			var pos := origin + Vector2(sin(ph * 9.0 + i * 2.0) * 4.0, -ph * 22.0)
			draw_circle(pos, 0.9, Color(ORANGE, (1.0 - ph) * amount), true, -1.0, true)


func _draw_dust(origin: Vector2) -> void:
	var ph := fposmod(_t * 7.0 / TAU, 1.0)
	for i in 2:
		var q := fposmod(ph + i * 0.5, 1.0)
		var pos := origin + Vector2((i * 2 - 1) * q * 5.0, -q * 4.0)
		draw_circle(pos, 1.0 + q * 4.0, Color(DUST, (1.0 - q) * 0.3), true, -1.0, true)


# ---------------- shape helpers (figure units) ----------------

## A wooden stick with round ends and a dark edge.
func _stick(a: Vector2, b: Vector2, w: float, fill: Color) -> void:
	for pass_i in 2:
		var width := w + 1.6 if pass_i == 0 else w
		var col := WOOD_DARK if pass_i == 0 else fill
		draw_line(a, b, col, width, true)
		draw_circle(a, width * 0.5, col, true, -1.0, true)
		draw_circle(b, width * 0.5, col, true, -1.0, true)


## A curved iron blade from its two edges (each a list of points, tip to tip).
func _blade(top: PackedVector2Array, bottom: PackedVector2Array) -> void:
	var a := _smooth(top, false)
	var b := _smooth(bottom, false)
	var shape := PackedVector2Array()
	shape.append_array(a)
	shape.append_array(b.slice(1, b.size() - 1))
	draw_colored_polygon(shape, IRON)
	_outline(shape, INK, 1.1)
	var edge := b.slice(2, b.size() - 2)
	for i in edge.size():
		edge[i] = edge[i] + Vector2(0, -0.9)
	if edge.size() >= 2:
		draw_polyline(edge, IRON_LIGHT, 0.9, true)


func _shape(points: PackedVector2Array, fill: Color, line: Color, width: float) -> void:
	var pts := _smooth(points, true)
	draw_colored_polygon(pts, fill)
	_outline(pts, line, width)


func _poly(points: PackedVector2Array, fill: Color, line: Color, width: float) -> void:
	draw_colored_polygon(points, fill)
	_outline(points, line, width)


func _ellipse(center: Vector2, radius: Vector2, fill: Color, line: Color) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	_poly(pts, fill, line, 0.9)


func _outline(pts: PackedVector2Array, color: Color, width: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, color, width, true)


## A stroke along `pts` that narrows from width w0 to w1, as a polygon.
static func _taper(pts: PackedVector2Array, w0: float, w1: float) -> PackedVector2Array:
	var n := pts.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var normal := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal()
		var half := lerpf(w0, w1, float(i) / (n - 1)) * 0.5
		left.append(pts[i] + normal * half)
		right.append(pts[i] - normal * half)
	right.reverse()
	left.append_array(right)
	return left


## Catmull-Rom smoothing through the given points.
static func _smooth(points: PackedVector2Array, closed: bool, steps: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	var segments := n if closed else n - 1
	for i in segments:
		var p0: Vector2 = points[(i - 1 + n) % n] if closed else points[maxi(i - 1, 0)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[(i + 1) % n]
		var p3: Vector2 = points[(i + 2) % n] if closed else points[mini(i + 2, n - 1)]
		for s in steps:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(s) / steps))
	if not closed:
		out.append(points[n - 1])
	return out
