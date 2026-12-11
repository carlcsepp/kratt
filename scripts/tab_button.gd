extends Button
## A screen tab (Barn / Farmstead). Hovering it while dragging a card switches the screen,
## so you can drop the card on a spot over there. While a card for a spot on its screen is
## dragged on the other one, it glows to show the way (the day calls set_hint()).

const EMBER := Color(1.0, 0.62, 0.22)

@export var map_id := "barn"

var day: Node = null
var hint := false
var _t := 0.0


func _ready() -> void:
	set_process(false)


func _can_drop_data(_at_position: Vector2, _data: Variant) -> bool:
	if day != null:
		day.show_map(map_id)
	return false


func set_hint(on: bool) -> void:
	if on == hint:
		return
	hint = on
	_t = 0.0
	set_process(on)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not hint:
		return
	var strength := 0.75 + 0.25 * sin(_t * 5.0)
	var r := Rect2(Vector2.ZERO, size)
	for i in 4:
		draw_rect(r.grow(1.0 + i * 2.0), Color(EMBER, (0.85 - i * 0.2) * strength), false, 2.0)
