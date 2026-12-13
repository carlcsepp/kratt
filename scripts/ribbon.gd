extends Control
## A ribbon banner like the one with the name on each task card (card.gd): notched ends, a soft
## shadow, a light edge along the top and an ink outline. A label on top of it carries the words.

const INK := Color(0.07, 0.05, 0.035)
const RIBBON := Color(0.8, 0.69, 0.5)
const NOTCH := 7.0              # how deep the notches in the ends are


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ribbon := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - NOTCH, h * 0.5),
		Vector2(w, h), Vector2(0, h), Vector2(NOTCH, h * 0.5)])
	var below := PackedVector2Array()
	for p in ribbon:
		below.append(p + Vector2(0, 2.5))
	draw_colored_polygon(below, Color(0, 0, 0, 0.35))
	draw_colored_polygon(ribbon, RIBBON)
	draw_line(Vector2(NOTCH + 1.0, 2.5), Vector2(w - NOTCH - 1.0, 2.5), Color(1, 0.96, 0.86, 0.45), 1.2, true)
	var loop := ribbon.duplicate()
	loop.append(ribbon[0])
	draw_polyline(loop, INK, 1.5, true)
