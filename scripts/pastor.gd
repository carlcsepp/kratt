extends Control
## The pastor: a gaunt, stooped figure in a long black coat and a wide hat, a pale face
## with shadowed eyes, a book clutched to his chest. He sways a little while he watches,
## and now and then cranes his head towards the farm.

const INK := Color(0.05, 0.045, 0.04)
const COAT := Color(0.09, 0.08, 0.075)
const COAT_EDGE := Color(0.22, 0.2, 0.18)
const SKIN := Color(0.74, 0.69, 0.6)
const SKIN_SHADE := Color(0.5, 0.45, 0.38)
const COLLAR := Color(0.84, 0.8, 0.72)

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var feet := Vector2(w * 0.5, h)
	draw_set_transform(feet + Vector2(0, -2), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, w * 0.48, Color(0, 0, 0, 0.3), true, -1.0, true)
	var sway := sin(_t * 0.9) * 0.025
	draw_set_transform(feet, sway, Vector2.ONE)
	# long coat, flaring at the hem
	var coat := PackedVector2Array([Vector2(-8, -64), Vector2(9, -63), Vector2(12, -40),
		Vector2(15, -16), Vector2(20, -2), Vector2(11, -4), Vector2(4, -1), Vector2(-4, -3),
		Vector2(-12, -1), Vector2(-20, -2), Vector2(-15, -18), Vector2(-12, -42)])
	draw_colored_polygon(coat, COAT)
	draw_polyline(_closed(coat), COAT_EDGE, 1.0, true)
	draw_line(Vector2(0, -60), Vector2(1, -4), Color(COAT_EDGE, 0.6), 1.0, true)   # coat opening
	# stooped shoulders and a thin arm holding the book
	draw_line(Vector2(-10, -60), Vector2(11, -61), INK, 4.0, true)
	draw_polyline(PackedVector2Array([Vector2(10, -59), Vector2(13, -46), Vector2(4, -42)]), COAT, 4.0, true)
	draw_rect(Rect2(-9, -50, 11, 14), INK)
	draw_line(Vector2(-3.5, -48), Vector2(-3.5, -39), Color(COLLAR, 0.55), 1.0, true)  # the cross
	draw_line(Vector2(-6, -45.5), Vector2(-1, -45.5), Color(COLLAR, 0.55), 1.0, true)
	draw_circle(Vector2(4, -43), 2.2, SKIN, true, -1.0, true)                           # bony hand
	draw_line(Vector2(4, -43), Vector2(-1, -41), SKIN, 1.0, true)
	# collar tabs
	draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -63), Vector2(-0.5, -63), Vector2(-1, -56), Vector2(-3, -57)]), COLLAR)
	draw_colored_polygon(PackedVector2Array([Vector2(0.5, -63), Vector2(2.5, -63), Vector2(3, -57), Vector2(1, -56)]), COLLAR)
	# head craning now and then
	var crane := pow(maxf(0.0, sin(_t * 0.6)), 8.0) * 0.35
	draw_set_transform(feet + Vector2(0, -64).rotated(sway), sway + crane, Vector2.ONE)
	var face := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		face.append(Vector2(cos(a) * 5.6, -8.5 + sin(a) * (8.2 if sin(a) > 0.0 else 7.0)))
	draw_colored_polygon(face, SKIN)
	draw_polyline(_closed(face), INK, 1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-5.4, -9), Vector2(-2, -12), Vector2(-1, -4), Vector2(-4.6, -3)]), SKIN_SHADE)
	draw_circle(Vector2(-2.4, -10.5), 1.7, INK, true, -1.0, true)    # hollow eyes
	draw_circle(Vector2(2.4, -10.5), 1.7, INK, true, -1.0, true)
	draw_line(Vector2(-1.6, -4.2), Vector2(1.8, -4.4), Color(INK, 0.8), 0.8, true)  # thin mouth
	# wide hat
	draw_colored_polygon(PackedVector2Array([Vector2(-6.5, -15), Vector2(-5.5, -24), Vector2(5.5, -24.5), Vector2(6.5, -15)]), INK)
	var brim := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		brim.append(Vector2(cos(a) * 15.0, -15.0 + sin(a) * 3.0))
	draw_colored_polygon(brim, INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var loop := pts.duplicate()
	loop.append(pts[0])
	return loop
