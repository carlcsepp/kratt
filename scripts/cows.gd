extends Control

const BOX_WIDTH := 260.0
const PART_OFFSET := Vector2(20, 10)
const HEAD_PIVOT := Vector2(62, 58)
const TAIL_PIVOT := Vector2(220, 52)
const SIZE := 0.5

@export var parts := {}

var cows := [
	{"coat": "brown", "at": Vector2(150, 26), "flip": false, "every": 7.0, "phase": 1.5},
	{"coat": "patched", "at": Vector2(260, 26), "flip": true, "every": 9.5, "phase": 5.0},
]
var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	queue_redraw()


func grazing(cow: Dictionary) -> float:
	if _being_fed():
		return 1.0
	var every: float = cow["every"]
	var u := fposmod(t + float(cow["phase"]), every) / every
	return smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.42, 0.56, u))


func _being_fed() -> bool:
	var spot := get_parent()
	if spot == null or not ("day" in spot) or spot.day == null:
		return false
	var current: Dictionary = spot.day.current
	return not current.is_empty() and current["job"] == "feed" and current.get("phase", "") == "work"


func _draw() -> void:
	var spot := get_parent()
	var dim: bool = spot != null and "smashed" in spot and spot.smashed
	var tint := Color(0.42, 0.4, 0.38) if dim else Color.WHITE
	for cow in cows:
		var base := Transform2D(0.0, Vector2(SIZE, SIZE), 0.0, cow["at"])
		if cow["flip"]:
			base = base * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(BOX_WIDTH, 0))
		var g := grazing(cow)
		var phase: float = cow["phase"]
		var chew := sin(t * 7.0 + phase) * 0.02 * g
		var head := lerpf(-0.04, -0.44, g) + sin(t * 1.7 + phase) * 0.03 * (1.0 - g) + chew
		var tail := sin(t * 2.1 + phase) * 0.13 + sin(t * 5.3 + phase * 2.0) * 0.04
		_part(cow["coat"] + "_tail", base, tail, TAIL_PIVOT, tint)
		_part(cow["coat"] + "_body", base, 0.0, Vector2.ZERO, tint)
		_part(cow["coat"] + "_head", base, head, HEAD_PIVOT, tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _part(name: String, base: Transform2D, angle: float, pivot: Vector2, tint: Color) -> void:
	var texture: Texture2D = parts.get(name)
	if texture == null:
		return
	var xform := base * Transform2D(angle, pivot) * Transform2D(0.0, -pivot)
	draw_set_transform_matrix(xform)
	draw_texture_rect(texture, Rect2(-PART_OFFSET, texture.get_size()), false, tint)
