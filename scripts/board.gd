extends Panel
## A board in the bottom bar, made like the task cards (card.gd): a dark wooden frame with a nail
## in each corner around a parchment face (the Face child). The kratt panel and the deck panel are
## boards; a ribbon (ribbon.gd) carries each one's name, like a card's.

const INK := Color(0.07, 0.05, 0.035)
const WOOD := Color(0.23, 0.155, 0.1)
const WOOD_LIGHT := Color(0.5, 0.36, 0.22)
const NAIL := Color(0.4, 0.38, 0.35)
const NAIL_IN := 7.5            # the nails sit this far in from the corners, on the frame

var _frame := StyleBoxFlat.new()
var _bevel := StyleBoxFlat.new()


func _ready() -> void:
	_frame.bg_color = WOOD
	_frame.set_corner_radius_all(11)
	_frame.set_border_width_all(2)
	_frame.border_color = INK
	_frame.shadow_color = Color(0, 0, 0, 0.5)
	_frame.shadow_size = 7
	_frame.shadow_offset = Vector2(2, 4)
	_frame.anti_aliasing = true
	_bevel.draw_center = false
	_bevel.set_corner_radius_all(8)
	_bevel.set_border_width_all(1)
	_bevel.border_color = WOOD_LIGHT
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_frame, rect)
	draw_style_box(_bevel, rect.grow(-4.0))
	for at in [Vector2(NAIL_IN, NAIL_IN), Vector2(size.x - NAIL_IN, NAIL_IN),
			Vector2(NAIL_IN, size.y - NAIL_IN), size - Vector2(NAIL_IN, NAIL_IN)]:
		draw_circle(at, 2.4, INK, true, -1.0, true)
		draw_circle(at + Vector2(-0.5, -0.5), 1.6, NAIL, true, -1.0, true)
