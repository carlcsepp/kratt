extends Control

const INK := Color(0.05, 0.04, 0.03)
const ORANGE := Color(0.9, 0.38, 0.08)
const EMBER_CORE := Color(1.0, 0.78, 0.42)
const HAY := Color(0.56, 0.48, 0.32)
const HAY_DARK := Color(0.31, 0.25, 0.16)
const BONE := Color(0.74, 0.68, 0.56)
const BONE_SHADE := Color(0.46, 0.41, 0.32)
const STAIN := Color(0.25, 0.08, 0.05)
const CLOTH := Color(0.27, 0.2, 0.14)
const SHROUD := Color(0.15, 0.115, 0.09)
const SHROUD_DARK := Color(0.075, 0.06, 0.05)
const SHROUD_EDGE := Color(0.32, 0.25, 0.18)
const WOOD := Color(0.32, 0.23, 0.16)
const WOOD_DARK := Color(0.1, 0.07, 0.05)
const LIMB := Color(0.2, 0.15, 0.11)
const IRON := Color(0.38, 0.37, 0.35)
const IRON_DARK := Color(0.2, 0.19, 0.18)
const IRON_LIGHT := Color(0.6, 0.58, 0.53)
const RUST := Color(0.4, 0.19, 0.08)
const ROPE := Color(0.42, 0.36, 0.26)
const TINE := Color(0.1, 0.07, 0.05)
const FELT := Color(0.12, 0.1, 0.08)
const SMOKE := Color(0.16, 0.14, 0.12)
const DUST := Color(0.4, 0.33, 0.25)

const SCALE := 0.70
const STEP_LENGTH := 15.0
const MAX_STRIDES := 3.2
const POSE_FPS := 12.0
const BOIL_FPS := 8.0
const IDLE_GLOW := 0.3

const TATTERS := [[33.0, 11.0], [28.5, 17.0], [24.0, 8.0], [19.5, 15.0], [15.0, 10.0], [10.5, 17.5],
	[6.0, 7.0], [1.5, 14.0], [-3.0, 10.0], [-7.5, 16.0], [-12.0, 8.5]]
const TOES := [[Vector2(0, 0), Vector2(-5, 2.6), Vector2(-10, 3.9), Vector2(-13.5, 3.2)],
	[Vector2(0, 0.5), Vector2(-3.5, 3.4), Vector2(-7.5, 4.3)],
	[Vector2(0, 0), Vector2(3, 2.8), Vector2(6, 3.8)]]

var mode := "normal"
var burning := false
var heat := 0.5
var working := false
var eye_point := Vector2.ZERO
var head_pivot := Vector2(24, 15)
var show_body := true
var show_head := true
var head_shift := Vector2.ZERO
var head_turn := 0.0
var lifeless := false
var shudder := 0.0
var step_sound := "kratt_step"
var _head_root := Transform2D.IDENTITY

var _t := 0.0
var _walk := 0.0
var _run := 0.0
var _stride := 0.0
var _step := 0
var _facing := -1.0
var _last_pos := Vector2.ZERO
var _last_parent: Node = null
var _base := Transform2D.IDENTITY
var _upper := Transform2D.IDENTITY
var _root := Transform2D.IDENTITY

var _shroud := PackedVector2Array([
	Vector2(-15, -20), Vector2(-18, -34), Vector2(-20, -50), Vector2(-21, -64),
	Vector2(-19, -75), Vector2(-14, -83), Vector2(-6, -90), Vector2(2, -97),
	Vector2(9, -104), Vector2(16, -107), Vector2(22, -103), Vector2(26, -95),
	Vector2(28, -83), Vector2(30, -70), Vector2(33, -56), Vector2(35.5, -42),
	Vector2(37, -29), Vector2(36, -20)])
var _shroud_shade := PackedVector2Array([
	Vector2(17, -105), Vector2(23, -100), Vector2(26.5, -90), Vector2(27.6, -78),
	Vector2(29.6, -65), Vector2(32.6, -52), Vector2(35.2, -39), Vector2(36.4, -27),
	Vector2(35, -21), Vector2(28, -21), Vector2(28.5, -36), Vector2(25.5, -52),
	Vector2(22, -68), Vector2(19.5, -84), Vector2(17.5, -97)])
var _shroud_folds := [
	PackedVector2Array([Vector2(-12, -78), Vector2(-15, -61), Vector2(-14, -47)]),
	PackedVector2Array([Vector2(-16, -38), Vector2(-15, -29), Vector2(-17, -22)]),
	PackedVector2Array([Vector2(1, -92), Vector2(-2, -74), Vector2(0, -58), Vector2(-2, -40)]),
	PackedVector2Array([Vector2(12, -100), Vector2(9, -80), Vector2(12, -61)]),
	PackedVector2Array([Vector2(10, -48), Vector2(12, -34), Vector2(10, -22)])]
var _tears := [
	PackedVector2Array([Vector2(-11, -47), Vector2(-8.5, -50), Vector2(-7, -45), Vector2(-9, -41.5), Vector2(-11.5, -43)]),
	PackedVector2Array([Vector2(13, -36), Vector2(15.5, -38.5), Vector2(16.5, -33), Vector2(14, -31)])]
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
var _skull := PackedVector2Array([
	Vector2(-6.5, 1.2), Vector2(-3.5, -0.4), Vector2(0, -0.8), Vector2(3.5, -0.4), Vector2(6.8, 1.4),
	Vector2(7.8, 5), Vector2(8.2, 9.5), Vector2(8.9, 12), Vector2(6.4, 17), Vector2(5.4, 21),
	Vector2(4.2, 25), Vector2(3.2, 30), Vector2(2.6, 34), Vector2(1.6, 37.2), Vector2(0, 38),
	Vector2(-1.6, 37.2), Vector2(-2.4, 34), Vector2(-3, 30), Vector2(-3.6, 25), Vector2(-4.4, 20),
	Vector2(-5.4, 16.5), Vector2(-8.6, 11), Vector2(-8, 8), Vector2(-7.6, 4.5)])
var _skull_shade := PackedVector2Array([
	Vector2(-7.4, 8), Vector2(-6.0, 14), Vector2(-4.3, 20), Vector2(-3.3, 25.5), Vector2(-2.6, 30.5),
	Vector2(-2.0, 35.5), Vector2(-1.4, 31), Vector2(-1.9, 25.5), Vector2(-2.8, 20.5),
	Vector2(-4.4, 14.5), Vector2(-5.8, 9.5)])
var _antlers := [
	[Vector2(-4.5, 0.5), Vector2(-8, -4), Vector2(-12, -9.5), Vector2(-16, -14.5), Vector2(-20, -20.5),
		Vector2(-22.5, -27), Vector2(-23, -33)],
	[Vector2(-13, -11), Vector2(-15, -17.5), Vector2(-14.6, -24), Vector2(-13, -29.5)],
	[Vector2(-9, -5.5), Vector2(-7.4, -11.5), Vector2(-5.6, -16)],
	[Vector2(-19.5, -19), Vector2(-25, -21.5), Vector2(-29, -26.5)],
	[Vector2(4, 0.5), Vector2(9, -3), Vector2(15, -5.2), Vector2(22, -6.4), Vector2(28, -9),
		Vector2(32.5, -14), Vector2(34.5, -21), Vector2(34, -27.5)],
	[Vector2(9.5, -3.4), Vector2(10.6, -10), Vector2(9.4, -16.5)],
	[Vector2(16, -5.4), Vector2(18.6, -11.5), Vector2(18.4, -19)],
	[Vector2(23, -6.6), Vector2(25.8, -12.5), Vector2(26.2, -18)],
	[Vector2(30, -11), Vector2(34.5, -12.5), Vector2(39, -12.5)]]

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
		if dist > 0.01 and dist < 40.0:
			speed = dist / delta
			moving = speed > 6.0
			_stride += minf(dist / (STEP_LENGTH * 2.0), MAX_STRIDES * delta) * TAU
			if absf(d.x) > absf(d.y) * 0.3:
				_facing = 1.0 if d.x > 0.0 else -1.0
	_last_pos = position
	_last_parent = get_parent()
	var step := floori(_stride / PI)
	if step != _step:
		_step = step
		if moving and step_sound != "" and is_visible_in_tree():
			Sfx.play(step_sound)
	_walk = move_toward(_walk, 1.0 if moving else 0.0, delta * 5.0)
	_run = move_toward(_run, clampf(speed / 300.0, 0.0, 1.0), delta * 4.0)
	queue_redraw()


func work_phase() -> float:
	return floorf(_t * POSE_FPS) / POSE_FPS * 7.0


func twitch() -> float:
	var tp := floorf(_t * POSE_FPS) / POSE_FPS
	return pow(maxf(0.0, sin(tp * TAU * lerpf(0.8, 2.4, heat))), 20.0)


# --- pose ---

func _pose() -> Dictionary:
	var p := {"lean": 0.0, "bob": 0.0, "leg_f": 0.0, "leg_b": 0.0, "head": 0.0,
		"claw": 0.0, "staff": 0.0, "sway": 0.0, "jitter": Vector2.ZERO,
		"glow": 0.0, "smoke": 0.0}
	var tp := floorf(_t * POSE_FPS) / POSE_FPS
	if lifeless:
		p["lean"] = 0.2
		p["head"] = 0.32 + shudder * 0.14 * sin(tp * 40.0)
		p["claw"] = 0.35
		p["staff"] = 0.12
		p["jitter"] = Vector2(sin(tp * 61.0) * 2.0, cos(tp * 47.0) * 1.2) * shudder
		return p
	var stride := floorf(_stride / (TAU / 10.0)) * (TAU / 10.0)
	var s := sin(stride)
	if mode == "scarecrow":
		p["lean"] = sin(tp * 1.4) * 0.035
		p["bob"] = -absf(s) * 7.0 * _walk
		p["head"] = sin(tp * 1.1) * 0.05
		p["glow"] = 0.55 + 0.1 * sin(tp * 5.0)
		p["smoke"] = 0.15 * heat
		return p
	var swing := lerpf(0.5, 0.75, _run) * _walk
	p["leg_f"] = s * swing
	p["leg_b"] = -s * swing
	p["bob"] = -absf(cos(stride)) * lerpf(2.0, 3.5, _run) * _walk
	p["lean"] = lerpf(0.1, 0.26, _run) * _walk
	p["staff"] = sin(stride + 0.6) * 0.16 * _walk
	p["claw"] = -s * 0.25 * _walk
	p["head"] = sin(stride * 2.0) * 0.06 * _walk - 0.05 * _walk
	p["sway"] = s * 1.2 * _walk
	p["glow"] = IDLE_GLOW + 0.06 * sin(tp * 2.3)
	var still := 1.0 - _walk
	if working:
		var k := sin(tp * 7.0)
		p["lean"] += (0.12 + k * 0.07) * still
		p["claw"] += k * 0.7 * still
		p["head"] += k * 0.07 * still
		p["bob"] += -absf(k) * 1.0 * still
	elif burning:
		var rate := lerpf(0.8, 2.4, heat)
		var j := pow(maxf(0.0, sin(tp * TAU * rate)), 20.0)
		var side := 1.0 if int(floor(tp * rate)) % 2 == 0 else -1.0
		p["head"] += j * lerpf(0.25, 0.5, heat) * side
		p["claw"] += j * 0.9 * side
		p["lean"] += j * 0.06 * side
		p["bob"] += sin(tp * 2.2) * 0.6 * still
		p["jitter"] = Vector2(sin(tp * 61.0) * 0.6, cos(tp * 47.0) * 0.4) * heat
		p["glow"] = lerpf(0.45, 1.0, heat) * (0.85 + 0.15 * sin(tp * 13.0))
		p["smoke"] = lerpf(0.35, 1.0, heat)
	else:
		p["bob"] += sin(tp * 2.0) * 0.5 * still
		p["head"] += 0.04 * sin(tp * 0.7)
	return p


# --- drawing ---

func _draw() -> void:
	var feet := Vector2(size.x * 0.5, size.y)
	var p := _pose()
	if show_body:
		draw_set_transform(feet + Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 30.0, Color(0, 0, 0, 0.36), true, -1.0, true)
	var hop: float = p["bob"] if mode == "scarecrow" else 0.0
	var shift: Vector2 = Vector2(0.0, hop) + p["jitter"]
	_base = Transform2D(0.0, Vector2(-_facing * SCALE, SCALE), 0.0, feet + shift * SCALE)
	_upper = Transform2D(Vector2(1, 0), Vector2(p["lean"], 1), Vector2(0.0, p["bob"] - hop))
	_root = _base * _upper
	_head_root = _root
	var eye: Vector2
	if mode == "scarecrow":
		eye = _draw_scarecrow(p)
	else:
		eye = _draw_kratt(p)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	eye_point = _head_root * eye
	if p["smoke"] > 0.0:
		_draw_smoke(eye_point, p["smoke"])
	if working and mode == "normal":
		_draw_dust(_base * Vector2(12, -2))


func _draw_kratt(p: Dictionary) -> Vector2:
	if show_body:
		_draw_shank(Vector2(12, -30), Vector2(15, -4), p["leg_b"])
		_draw_shank(Vector2(-2, -34), Vector2(-8, -4), p["leg_f"])
		_draw_shroud(p["sway"])
		_draw_talons(Vector2(31, -47), p["claw"])
		_draw_scythe(Vector2(-31, -52), p["staff"])
	var body_root := _root
	head_pivot = _root * Vector2(-12.0, -116.0)
	if not show_head:
		return Vector2(-12.0, -108.0)
	if head_shift != Vector2.ZERO or head_turn != 0.0:
		_root = Transform2D(head_turn, head_pivot + head_shift) * Transform2D(0.0, -head_pivot) * _root
	_head_root = _root
	var eye := _draw_head(Vector2(-15, -122), Vector2(-9, -110), Vector2(0.4, 1.0).normalized(), 0.12 + p["head"], false, p["glow"])
	_root = body_root
	return eye


func _draw_scarecrow(p: Dictionary) -> Vector2:
	draw_set_transform_matrix(_base)
	_stick(_upper * Vector2(0, -50), Vector2(0, 0.5), 3.6, WOOD)
	_draw_leg(Vector2(4, -30), Vector2(6, -9), -0.06, false)
	_draw_leg(Vector2(-3, -30), Vector2(-5, -9), 0.06, true)
	_use()
	_stick(Vector2(-45, -80), Vector2(45, -78), 3.0, WOOD)
	_draw_cloak(_scare_cloak, _scare_folds)
	_use()
	for x in [-40.0, 40.0]:
		for i in 4:
			var a := Vector2(x, -73.5 + i * 1.6)
			draw_line(a, a + Vector2(signf(x) * (2.0 + i * 1.2), 3.5 + i * 1.3), HAY, 1.1, true)
	_draw_claw(Vector2(36, -72), 0.25 + sin(_t * 1.7) * 0.08)
	return _draw_head(Vector2(-4, -124), Vector2(1, -112), Vector2(0, 1), 0.06 + p["head"], true, p["glow"])


func _use(xf: Transform2D = Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(_root * xf)


static func _turn(pivot: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, pivot) * Transform2D(0.0, -pivot)


func _draw_shank(hip: Vector2, ankle: Vector2, angle: float) -> void:
	var a := _turn(hip, angle) * ankle
	var top := _upper * hip
	draw_set_transform_matrix(_base)
	_stick(top, a, 2.3, LIMB)
	var knee := top.lerp(a, 0.45)
	var n := (a - top).normalized().orthogonal()
	draw_line(knee - n * 2.2, knee + n * 2.2, ROPE, 1.6, true)
	draw_line(knee - n * 1.6 + Vector2(0, 1.8), knee + n * 1.6 + Vector2(0, 1.8), ROPE, 1.2, true)
	draw_set_transform_matrix(_base * Transform2D(angle * 0.3, a))
	for toe in TOES:
		var claw := _taper(_smooth(PackedVector2Array(toe), false), 2.2, 0.35)
		draw_colored_polygon(claw, TINE)
		_outline(claw, INK, 0.6)


func _draw_leg(hip: Vector2, ankle: Vector2, angle: float, front: bool) -> void:
	var a := _turn(hip, angle) * ankle
	draw_set_transform_matrix(_root)
	_stick(hip, a, 3.2, WOOD)
	if front:
		var band := hip.lerp(a, 0.55)
		var n := (a - hip).normalized().orthogonal()
		draw_line(band - n * 2.4, band + n * 2.4, ROPE, 2.2, true)
	draw_set_transform_matrix(_root * Transform2D(angle * 0.3, a))
	if front:
		_blade(PackedVector2Array([Vector2(3, -2.0), Vector2(-4, -1.0), Vector2(-11, -0.8),
				Vector2(-18, -1.8), Vector2(-24, -4.4)]),
			PackedVector2Array([Vector2(-24, -4.4), Vector2(-19, 0.9), Vector2(-12, 2.9),
				Vector2(-4, 3.1), Vector2(3.5, 1.4)]))
	else:
		var hoe := PackedVector2Array([Vector2(-4, -2.0), Vector2(10, -3.0), Vector2(12.5, 2.4), Vector2(-4, 2.8)])
		_poly(hoe, IRON, INK, 1.1)
		draw_line(Vector2(-2.5, 1.4), Vector2(10.5, 1.0), IRON_LIGHT, 0.9, true)


func _draw_shroud(sway: float) -> void:
	_use()
	var tp := floorf(_t * POSE_FPS) / POSE_FPS
	var body := _smooth(_shroud, false)
	var shape := body.duplicate()
	for k in TATTERS.size():
		var x: float = TATTERS[k][0]
		var length: float = TATTERS[k][1]
		var top := -20.0 - (1.5 if k % 2 == 0 else 0.0)
		var wave := sway * length / 10.0 + sin(tp * 2.3 + k * 1.9) * 0.5
		shape.append(Vector2(x + 2.2, top))
		shape.append(Vector2(x + 1.6 + wave * 0.5, top + length * 0.55))
		shape.append(Vector2(x + 0.4 + wave, top + length))
		shape.append(Vector2(x - 1.2 + wave * 0.6, top + length * 0.6))
		shape.append(Vector2(x - 2.0, top))
	draw_colored_polygon(shape, SHROUD)
	var dark := _smooth(_shroud_shade, true)
	draw_colored_polygon(dark, SHROUD_DARK)
	for fold in _shroud_folds:
		draw_polyline(_smooth(fold, false), Color(INK, 0.7), 1.0, true)
	for tear in _tears:
		var hole := _smooth(tear, true)
		draw_colored_polygon(hole, SHROUD_DARK)
		_outline(hole, Color(SHROUD_EDGE, 0.7), 0.6)
	var rim := body.slice(16, 50)
	for i in rim.size():
		rim[i] = rim[i] + Vector2(0.6, 1.0)
	draw_polyline(rim, Color(SHROUD_EDGE, 0.75), 0.9, true)
	_outline(shape, INK, 1.1)
	for i in 6:
		var a := Vector2(-8.0 + i * 2.6, -94.0 + absf(i - 2.5) * 1.2)
		draw_line(a, a + Vector2(-2.5 + i * 1.1, -5.0 + absf(i - 2.5)), HAY_DARK, 0.9, true)


func _draw_cloak(outline: PackedVector2Array, folds: Array) -> void:
	_use()
	var smooth := _smooth(outline, true)
	var even := smooth.duplicate()
	var n := even.size()
	for i in n:
		var v := even[i]
		var along := even[(i + 1) % n] - even[(i - 1 + n) % n]
		if v.y > -24.0 and absf(along.x) > absf(along.y) * 1.5:
			v.y += (float((i * 37) % 7) / 6.0) * 4.0
			smooth[i] = v
	draw_colored_polygon(smooth, CLOTH)
	for fold in folds:
		draw_polyline(_smooth(fold, false), Color(INK, 0.55), 0.9, true)
	for i in 6:
		var x := -16.0 + i * 8.5
		var y := _hem_y(smooth, x)
		var tip := Vector2(x + (i % 2) * 1.5 - 0.7, y + 6.0 + (i * 5) % 5)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.6, y - 2.0), Vector2(x + 1.6, y - 2.0), tip]), CLOTH)
		draw_polyline(PackedVector2Array([Vector2(x - 1.6, y - 1.0), tip, Vector2(x + 1.6, y - 1.0)]), INK, 0.6, true)
	_outline(smooth, INK, 1.1)
	for i in 5:
		var a := Vector2(-6, -85) + Vector2(i * 3.5, -i * 0.8)
		draw_line(a, a + Vector2(-3.0 + i * 1.5, -4.5 + absf(i - 2.0)), HAY, 0.9, true)


static func _hem_y(pts: PackedVector2Array, x: float) -> float:
	var best := -1e9
	for v in pts:
		if absf(v.x - x) < 1.5 and v.y > best:
			best = v.y
	return best if best > -1e8 else -19.0


func _draw_claw(wrist: Vector2, angle: float) -> void:
	_use(_turn(wrist, angle))
	_stick(wrist + Vector2(1.5, -7.0), wrist + Vector2(0.5, 2.0), 2.2, LIMB)
	draw_line(wrist + Vector2(-5.6, 2.2), wrist + Vector2(5.6, 1.6), TINE, 2.2, true)
	for i in 4:
		var x0 := -4.5 + i * 3.0
		var tine := PackedVector2Array([wrist + Vector2(x0, 2.0), wrist + Vector2(x0 - 0.2, 9.0),
			wrist + Vector2(x0 - 1.0, 15.5), wrist + Vector2(x0 - 2.8, 20.5), wrist + Vector2(x0 - 5.8, 22.6)])
		draw_colored_polygon(_taper(_smooth(tine, false), 2.0, 0.3), TINE)


func _draw_talons(wrist: Vector2, angle: float) -> void:
	_use(_turn(wrist, angle))
	_stick(wrist + Vector2(-1.5, -9.0), wrist + Vector2(0.5, 2.0), 2.2, LIMB)
	draw_line(wrist + Vector2(-5.0, 2.4), wrist + Vector2(6.0, 1.6), IRON_DARK, 2.4, true)
	for i in 4:
		var x0 := -3.8 + i * 3.0
		var tine := PackedVector2Array([wrist + Vector2(x0, 2.2), wrist + Vector2(x0 + 0.4, 9.0),
			wrist + Vector2(x0 + 1.4, 15.5), wrist + Vector2(x0 + 3.4, 20.6), wrist + Vector2(x0 + 6.4, 22.8)])
		var poly := _taper(_smooth(tine, false), 2.1, 0.3)
		draw_colored_polygon(poly, IRON_DARK)
		_outline(poly, INK, 0.7)
		draw_line(wrist + Vector2(x0 - 0.2, 4.0), wrist + Vector2(x0 + 0.5, 12.0), Color(IRON_LIGHT, 0.55), 0.6, true)


func _draw_scythe(hand: Vector2, angle: float) -> void:
	var swing := _turn(hand, angle)
	var grip := _upper * hand
	var bottom := swing * Vector2(-46, -1)
	var dir := (grip - bottom).normalized()
	var top := grip + dir * 20.0
	_use()
	_stick(Vector2(-13, -82), Vector2(-28, -71), 2.1, LIMB)
	_stick(Vector2(-28, -71), hand + Vector2(1.5, -2.0), 1.9, LIMB)
	draw_set_transform_matrix(_base)
	_stick(bottom, top, 2.5, WOOD)
	var side := dir.orthogonal()
	_stick(grip + dir * 9.0, grip + dir * 9.0 + side * 5.5, 1.6, WOOD)
	for i in 3:
		var f := grip + dir * (1.8 - i * 2.2)
		draw_line(f - side * 2.6, f + side * 2.4 + dir * 0.6, LIMB, 1.5, true)
	_blade(PackedVector2Array([top + Vector2(1.5, -1.2), top + Vector2(-9, -4.4), top + Vector2(-19, -5.2),
			top + Vector2(-28, -3.4), top + Vector2(-34, 0.6), top + Vector2(-36.5, 5.0)]),
		PackedVector2Array([top + Vector2(-36.5, 5.0), top + Vector2(-31, 0.8), top + Vector2(-24, -0.8),
			top + Vector2(-16, -0.8), top + Vector2(-8, 0.4), top + Vector2(0.5, 2.6)]))
	draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -2.2), top + Vector2(-11, -3.1), top + Vector2(-12.5, -1.0),
		top + Vector2(-8, -0.2)]), Color(RUST, 0.75))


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
		var beam: bool = c == 0 or c == 4
		var pts := _smooth(PackedVector2Array(_antlers[c]), false, 4)
		polys.append(_taper(pts, 3.6 if beam else 2.4, 0.5 if beam else 0.3))
	for poly in polys:
		_outline(poly, INK, 1.4)
	for poly in polys:
		draw_colored_polygon(poly, BONE)
	draw_line(Vector2(-9, -5), Vector2(-14, -11.5), Color(BONE_SHADE, 0.8), 1.0, true)
	draw_line(Vector2(14, -4.8), Vector2(22, -5.8), Color(BONE_SHADE, 0.8), 1.0, true)
	draw_line(Vector2(29.5, -10), Vector2(32, -14.5), Color(BONE_SHADE, 0.8), 0.9, true)
	draw_line(Vector2(-17, -16), Vector2(-20.5, -22), Color(BONE_SHADE, 0.8), 0.9, true)


func _draw_skull(glow: float) -> void:
	var pts := _smooth(_skull, true)
	draw_colored_polygon(pts, BONE)
	draw_colored_polygon(_skull_shade, BONE_SHADE)
	_hatch(_skull_shade, Color(INK, 0.4), 1.6)
	draw_colored_polygon(PackedVector2Array([Vector2(2.2, 19.0), Vector2(4.6, 19.2), Vector2(3.6, 25.0),
		Vector2(3.0, 31.5), Vector2(2.4, 25.5)]), Color(STAIN, 0.6))
	draw_colored_polygon(PackedVector2Array([Vector2(-6.4, 16.0), Vector2(-4.8, 16.2), Vector2(-4.6, 21.5),
		Vector2(-5.4, 24.5)]), Color(STAIN, 0.55))
	draw_polyline(PackedVector2Array([Vector2(-1.5, 1.5), Vector2(-0.6, 4.5), Vector2(-2.2, 7.5), Vector2(-1.4, 10)]), Color(INK, 0.65), 0.6, true)
	draw_polyline(PackedVector2Array([Vector2(-1.0, 18), Vector2(0.4, 24), Vector2(-0.2, 29)]), Color(INK, 0.45), 0.6, true)
	draw_polyline(PackedVector2Array([Vector2(5.5, 3), Vector2(4.2, 6), Vector2(5.2, 8), Vector2(4.4, 9.5)]), Color(INK, 0.55), 0.5, true)
	draw_polyline(PackedVector2Array([Vector2(2.0, 0.0), Vector2(1.4, 2.6), Vector2(2.4, 4.4)]), Color(INK, 0.5), 0.5, true)
	_outline(pts, INK, 1.1)
	draw_polyline(PackedVector2Array([Vector2(-0.4, 8.6), Vector2(3.0, 8.0), Vector2(7.4, 9.4)]), INK, 1.0, true)
	draw_polyline(PackedVector2Array([Vector2(-8.0, 9.2), Vector2(-5.6, 9.0), Vector2(-3.8, 9.8)]), INK, 0.8, true)
	_ellipse(Vector2(-5.6, 13.5), Vector2(1.5, 3.0), INK, INK)
	_ellipse(Vector2(3.4, 14.5), Vector2(3.7, 5.3), INK, INK)
	if glow > 0.0:
		var c := Vector2(3.4, 15.2)
		draw_circle(c, 9.0, Color(ORANGE, 0.08 * glow), true, -1.0, true)
		draw_circle(c, 4.2, Color(ORANGE, 0.25 * glow), true, -1.0, true)
		draw_circle(c, 1.7, Color(ORANGE, minf(1.0, 0.45 + glow)), true, -1.0, true)
		draw_circle(c, 0.75, Color(EMBER_CORE, glow), true, -1.0, true)
		draw_circle(Vector2(-5.6, 13.8), 0.85, Color(ORANGE, minf(1.0, 0.35 + glow * 0.7)), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0.4, 21.0), Vector2(1.5, 25.0), Vector2(0.9, 30.5),
		Vector2(-0.4, 30.5), Vector2(-0.7, 25.0)]), INK)
	var jaw := PackedVector2Array()
	for i in 7:
		var x := -2.3 + i * 0.75
		jaw.append(Vector2(x, 33.6 if i % 2 == 0 else 35.4))
	draw_polyline(jaw, INK, 0.7, true)


func _draw_hat() -> void:
	_shape(PackedVector2Array([Vector2(-8, 1.0), Vector2(-7.5, -6.5), Vector2(-3.5, -9.5), Vector2(-1, -7.5),
		Vector2(2.5, -10.5), Vector2(7.2, -7.0), Vector2(8.4, 1.0)]), FELT, INK, 1.0)
	draw_line(Vector2(-7.8, -1.6), Vector2(8.2, -1.6), ROPE, 1.6, true)
	var brim := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		var torn := 2.2 if i == 3 or i == 4 else (0.8 if i % 5 == 0 else 0.0)
		brim.append(Vector2(0.2 + cos(a) * (16.5 - torn), 1.4 + sin(a) * 3.2))
	_poly(brim, FELT, INK, 0.9)
	for i in 4:
		var x := -12.0 + i * 7.5
		draw_line(Vector2(x, 3.8), Vector2(x - 0.6, 6.4), HAY, 0.8, true)


func _draw_smoke(origin: Vector2, amount: float) -> void:
	for i in 6:
		var ph := fposmod(_t * 0.55 + i / 6.0, 1.0)
		var pos := origin + Vector2(sin(ph * 6.0 + i * 1.7) * 3.0 * ph, -ph * 30.0)
		var a := (1.0 - ph) * minf(ph * 6.0, 1.0) * 0.5 * amount
		draw_circle(pos, 1.8 + ph * 6.5, Color(SMOKE, a), true, -1.0, true)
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


# --- shape helpers ---

func _stick(a: Vector2, b: Vector2, w: float, fill: Color) -> void:
	for pass_i in 2:
		var width := w + 1.3 if pass_i == 0 else w
		var col := WOOD_DARK if pass_i == 0 else fill
		draw_line(a, b, col, width, true)
		draw_circle(a, width * 0.5, col, true, -1.0, true)
		draw_circle(b, width * 0.5, col, true, -1.0, true)


func _blade(top: PackedVector2Array, bottom: PackedVector2Array) -> void:
	var a := _smooth(top, false)
	var b := _smooth(bottom, false)
	var shape := PackedVector2Array()
	shape.append_array(a)
	shape.append_array(b.slice(1, b.size() - 1))
	draw_colored_polygon(shape, IRON)
	_outline(shape, INK, 0.9)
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
	var boil := int(_t * BOIL_FPS)
	var loop := PackedVector2Array()
	for i in pts.size():
		var h := float((i * 73 + boil * 151) % 97) / 97.0
		var k := float((i * 41 + boil * 89) % 89) / 89.0
		loop.append(pts[i] + Vector2(h - 0.5, k - 0.5) * 0.7)
	loop.append(loop[0])
	draw_polyline(loop, color, width, true)


func _hatch(shape: PackedVector2Array, color: Color, gap: float) -> void:
	var lo := shape[0]
	var hi := shape[0]
	for v in shape:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	var x := lo.x - (hi.y - lo.y)
	while x < hi.x:
		var line := PackedVector2Array([Vector2(x, hi.y), Vector2(x + (hi.y - lo.y), lo.y)])
		for piece in Geometry2D.intersect_polyline_with_polygon(line, shape):
			draw_polyline(piece, color, 0.55, true)
		x += gap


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
