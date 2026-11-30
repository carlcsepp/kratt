extends Control
## Draws the last night: a ladder of loaves going up, the kratt climbing it and,
## if the ladder is tall enough, a fireball streaking across the sky.
## The night sky itself is the backdrop picture behind this node; the climbing kratt
## is the same kratt as in the day scene.

const KrattScene = preload("res://scenes/kratt.tscn")

const ORANGE := Color(0.91, 0.35, 0.05)
const EMBER := Color(1.0, 0.72, 0.32)
const CRUST := Color(0.47, 0.3, 0.15)
const CRUMB := Color(0.71, 0.52, 0.3)
const INK := Color(0.12, 0.08, 0.05)
const BUILD_TIME := 3.0
const CLIMB_TIME := 2.0
const END_TIME := 2.5

var loaves := 0
var loaves_needed := 8
var success := false
var playing := false
var finished := false
var t := 0.0
var kratt: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kratt = KrattScene.instantiate()
	add_child(kratt)
	_place_kratt(Vector2(size.x * 0.5 + 64, size.y - 20.0))


func start() -> void:
	playing = true
	finished = false
	t = 0.0


func step(delta: float) -> void:
	if not playing:
		return
	t += delta
	if t >= BUILD_TIME + CLIMB_TIME + END_TIME:
		finished = true
	queue_redraw()


func _process(delta: float) -> void:
	step(delta)


func _place_kratt(feet: Vector2) -> void:
	if kratt != null:
		kratt.position = feet - Vector2(kratt.size.x * 0.5, kratt.size.y)


func _draw() -> void:
	var ground := size.y - 20.0
	var cx := size.x * 0.5
	# a low mound of earth where the ladder stands
	var mound := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		mound.append(Vector2(cx + cos(a) * 150.0, ground + 6.0 + sin(a) * 12.0))
	draw_colored_polygon(mound, Color(0.07, 0.06, 0.05, 0.9))
	var loaf_h := (ground - 30.0) / float(loaves_needed)
	var built: int = loaves_needed if success else mini(loaves, loaves_needed)
	var shown := 0
	if playing:
		shown = int(clampf(t / BUILD_TIME, 0.0, 1.0) * built)
	for i in shown:
		_draw_loaf(Vector2(cx, ground - (i + 0.5) * loaf_h), 33.0, loaf_h * 0.5 - 1.0, i)
	var climb := clampf((t - BUILD_TIME) / CLIMB_TIME, 0.0, 1.0) if playing else 0.0
	var top_y := ground - built * loaf_h
	var feet_y := lerpf(ground, top_y, climb)
	var fire := success and playing and t > BUILD_TIME + CLIMB_TIME
	if kratt != null:
		kratt.visible = not fire
		kratt.burning = playing and t > BUILD_TIME + CLIMB_TIME   # eyes blaze at the top
		kratt.heat = 1.0
		_place_kratt(Vector2(cx + 64, feet_y))
	if fire:
		var k := clampf((t - BUILD_TIME - CLIMB_TIME) / END_TIME, 0.0, 1.0)
		var start_at := Vector2(cx + 64, top_y - 60)
		var p := start_at.lerp(Vector2(size.x + 80, -260), k)
		for i in 10:                                     # fiery trail
			var q := start_at.lerp(p, float(i) / 10.0)
			draw_circle(q, 4.0 + i * 1.3, Color(ORANGE, 0.05 + i * 0.03), true, -1.0, true)
		draw_circle(p, 34.0 + 6.0 * sin(t * 20.0), Color(ORANGE, 0.25), true, -1.0, true)
		draw_circle(p, 20.0 + 4.0 * sin(t * 23.0), ORANGE, true, -1.0, true)
		draw_circle(p, 9.0, EMBER, true, -1.0, true)


## One loaf of rye bread, scored on top.
func _draw_loaf(center: Vector2, half_w: float, half_h: float, index: int) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var r := Vector2(cos(a) * half_w, sin(a) * half_h * (1.15 if sin(a) < 0.0 else 0.85))
		pts.append(center + r)
	draw_colored_polygon(pts, CRUST)
	var top := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		top.append(center + Vector2(cos(a) * half_w * 0.86, sin(a) * half_h * 0.95 - 1.0))
	top.append(center + Vector2(half_w * 0.86, 0.0))
	draw_colored_polygon(top, CRUMB.lerp(CRUST, 0.35 + 0.1 * (index % 3)))
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, 1.4, true)
	for s in 3:
		var x := center.x - half_w * 0.45 + s * half_w * 0.45
		draw_line(Vector2(x - 4.0, center.y - half_h * 0.55), Vector2(x + 4.0, center.y - half_h * 0.15), Color(INK, 0.7), 1.2, true)
