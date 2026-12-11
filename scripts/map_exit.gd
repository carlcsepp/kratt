extends TextureButton
## A picture on the map that leads to the other screen: the barn on the farmstead, the door in
## the barn. Click it to go there, or hover it while dragging a card (like the tabs). Only the
## drawn part of the picture counts, and it lights up under the mouse.
## While the player drags a card whose work spot is on the other screen, it shows the way: it
## glows like a work spot that takes the card, and a tag under it says where it leads
## (the day turns this on and off with set_hint()).

const OutlineGlow = preload("res://scripts/outline_glow.gd")
const FolkTheme = preload("res://ui/folk_theme.tres")

@export var map_id := "barn"      # the screen it leads to
@export var tag_text := ""        # shown under the picture while it shows the way

var day: Node = null              # set by the day scene
var hint := false                 # showing the way: the dragged card's work spot is through here
var _t := 0.0

@onready var _glow := Control.new()   # draws the glow behind the picture
@onready var _tag := Label.new()


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if texture_normal != null:
		var mask := BitMap.new()
		mask.create_from_image_alpha(texture_normal.get_image())
		texture_click_mask = mask
	_glow.name = "Glow"
	_glow.show_behind_parent = true
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	_glow.draw.connect(_draw_glow)
	_tag.name = "Tag"
	_tag.theme = FolkTheme
	_tag.theme_type_variation = &"ParchmentStrip"
	_tag.add_theme_font_size_override("font_size", 19)
	_tag.text = tag_text
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.z_index = 1
	_tag.visible = false
	add_child(_tag)
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))
	visibility_changed.connect(_light.bind(false))
	pressed.connect(_go)
	set_process(false)


func _go() -> void:
	if day != null:
		day.show_map(map_id)


func _light(on: bool) -> void:
	self_modulate = Color(1.35, 1.22, 1.05) if on else Color.WHITE


func _can_drop_data(_at_position: Vector2, _data: Variant) -> bool:
	if day != null:
		day.show_map(map_id)
	return false


## Shows the way to the other screen (or stops).
func set_hint(on: bool) -> void:
	if on == hint:
		return
	hint = on
	_t = 0.0
	_tag.visible = on and tag_text != ""
	if _tag.visible:
		_place_tag()
	set_process(on)
	_glow.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_tag.position.y = _tag_y() + roundf(2.0 * sin(_t * 4.0))
	_glow.queue_redraw()


## The tag hangs just under the picture, kept inside the screen.
func _place_tag() -> void:
	_tag.reset_size()
	var screen_left := -position.x                      # the map fills the screen's width
	var screen_right := screen_left + get_parent_area_size().x
	var x := (size.x - _tag.size.x) * 0.5
	_tag.position = Vector2(clampf(x, screen_left + 6.0, screen_right - _tag.size.x - 6.0), _tag_y()).round()


func _tag_y() -> float:
	return size.y + 4.0


func _draw_glow() -> void:
	if hint and texture_normal != null:
		var strength := 0.8 + 0.2 * sin(_t * 5.0)
		OutlineGlow.draw(_glow, texture_normal, Rect2(Vector2.ZERO, texture_normal.get_size()), strength, 4.5)
