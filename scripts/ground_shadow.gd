@tool
extends RefCounted
## A soft ground shadow (a blurred dark ellipse) under things standing on the floor or the
## ground, so they don't look like they float. Same idea as the kratt's own shadow.


## Draws the shadow on `canvas`, centred on `center`, `width` x `height` pixels across.
static func draw(canvas: CanvasItem, center: Vector2, width: float, height: float, strength := 1.0) -> void:
	if strength <= 0.0 or width <= 0.0 or height <= 0.0:
		return
	var rx := width * 0.5
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, height / width))
	for i in 7:
		var t := float(i) / 6.0
		canvas.draw_circle(Vector2.ZERO, rx * (1.0 - 0.55 * t), Color(0, 0, 0, 0.075 * strength), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
