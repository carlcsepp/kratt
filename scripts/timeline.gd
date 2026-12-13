extends Control

const PAPER := Color(0.88, 0.8, 0.66)
const ORANGE := Color(0.88, 0.42, 0.1)
const ICON := 22.0
const GAP := 6.0

@export var sun_icon: Texture2D
@export var moon_icon: Texture2D

var now := 0.0
var visit_at := -1.0
var visit_text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func x_at(f: float) -> float:
	var start := ICON + GAP
	return start + (size.x - 2.0 * start) * f


func _draw() -> void:
	var font := get_theme_default_font()
	var y := 16.0
	if sun_icon != null:
		draw_texture_rect(sun_icon, Rect2(0.0, y - ICON * 0.5, ICON, ICON), false, Color(PAPER, 1.0 - 0.45 * now))
	if moon_icon != null:
		draw_texture_rect(moon_icon, Rect2(size.x - ICON, y - ICON * 0.5, ICON, ICON), false, Color(PAPER, 0.55 + 0.45 * now))
	draw_line(Vector2(x_at(0.0), y), Vector2(x_at(1.0), y), Color(PAPER, 0.4), 2.0)
	draw_line(Vector2(x_at(0.0), y), Vector2(x_at(now), y), PAPER, 4.0)
	for i in range(5):
		var x := x_at(i / 4.0)
		draw_line(Vector2(x, y - 5), Vector2(x, y + 5), PAPER, 2.0)
	if visit_at >= 0.0:
		var vx := x_at(visit_at)
		draw_circle(Vector2(vx, y), 7.0, ORANGE)
		draw_string(font, Vector2(vx - 70, y + 23), visit_text, HORIZONTAL_ALIGNMENT_CENTER, 140, 14, ORANGE)
	var nx := x_at(now)
	draw_colored_polygon(PackedVector2Array([
		Vector2(nx - 6, y - 14), Vector2(nx + 6, y - 14), Vector2(nx, y - 4)]), PAPER)
