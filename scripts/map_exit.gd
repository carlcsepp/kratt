extends TextureButton
## A picture on the map that leads to the other screen: the barn on the farmstead, the door in
## the barn. Click it to go there, or hover it while dragging a card (like the tabs). Only the
## drawn part of the picture counts, and it lights up under the mouse.

@export var map_id := "barn"      # the screen it leads to

var day: Node = null              # set by the day scene


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if texture_normal != null:
		var mask := BitMap.new()
		mask.create_from_image_alpha(texture_normal.get_image())
		texture_click_mask = mask
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))
	visibility_changed.connect(_light.bind(false))
	pressed.connect(_go)


func _go() -> void:
	if day != null:
		day.show_map(map_id)


func _light(on: bool) -> void:
	self_modulate = Color(1.35, 1.22, 1.05) if on else Color.WHITE


func _can_drop_data(_at_position: Vector2, _data: Variant) -> bool:
	if day != null:
		day.show_map(map_id)
	return false
