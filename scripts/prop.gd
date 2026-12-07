@tool
extends Control
## A decoration on a map (barrel, sack, lantern...). The picture fills the rectangle keeping its
## shape, standing on the bottom edge, with a soft shadow under it. Without a picture it is just
## the shadow (under the barn on the farmstead, which is a button).

const GroundShadow = preload("res://scripts/ground_shadow.gd")

@export var texture: Texture2D
## How dark the shadow under it is (0 for none, e.g. a lantern on the wall).
@export var shadow := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func picture_rect() -> Rect2:
	if texture == null:
		return Rect2(Vector2.ZERO, size)
	var scale := minf(size.x / texture.get_width(), size.y / texture.get_height())
	var art := texture.get_size() * scale
	return Rect2(Vector2((size.x - art.x) * 0.5, size.y - art.y), art)


func _draw() -> void:
	var r := picture_rect()
	GroundShadow.draw(self, Vector2(r.get_center().x, r.end.y - 2.0), r.size.x * 0.95, clampf(r.size.x * 0.16, 6.0, 26.0), shadow)
	if texture != null:
		draw_texture_rect(texture, r, false)
