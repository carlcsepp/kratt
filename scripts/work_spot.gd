@tool
extends Panel

const Balance = preload("res://scripts/balance.gd")
const GroundShadow = preload("res://scripts/ground_shadow.gd")
const OutlineGlow = preload("res://scripts/outline_glow.gd")

const INK := Color(0.08, 0.07, 0.06)
const PAPER := Color(0.945, 0.925, 0.875)
const ORANGE := Color(0.91, 0.35, 0.05)
const EMBER := Color(1.0, 0.62, 0.22)
const GREY := Color(0.55, 0.53, 0.5)
const DROP_SLACK := 4

@export var spot_id := ""
@export var art: Texture2D:
	set(value):
		art = value
		queue_redraw()
@export var art_states := {}
@export var background := false
@export var shadow := 1.0
@export var stand_at := Vector2(-1, -1)

var day: Node = null
var smashed := false
var hover := false
var hint := false
var state := ""
var info := ""
var _t := 0.0

static var _masks := {}

@onready var name_label: Label = $Name
@onready var info_label: Label = $Info


func is_work_spot() -> bool:
	return true


func _ready() -> void:
	if art != null or background:
		name_label.visible = false
		info_label.visible = false
	if Engine.is_editor_hint():
		_update_style()
		return
	mouse_exited.connect(_on_mouse_exited)
	_update_style()


func work_point() -> Vector2:
	if stand_at.x >= 0.0:
		return position + stand_at
	return position + Vector2(size.x - 44.0, size.y - 6.0)


func set_info(text: String) -> void:
	if info != text:
		info = text
		info_label.text = text
		_update_tooltip()


func set_smashed(value: bool) -> void:
	smashed = value
	_update_style()


func set_state(value: String) -> void:
	if value != state:
		state = value
		queue_redraw()


func current_texture() -> Texture2D:
	if state != "" and art_states.has(state):
		return art_states[state]
	return art


func _process(delta: float) -> void:
	if hover or hint:
		_t += delta
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	if art == null or background:
		return Rect2(Vector2.ZERO, size).has_point(point)
	var r := art_rect()
	if not r.grow(DROP_SLACK).has_point(point):
		return false
	var mask := _mask_for(current_texture())
	var mask_size := mask.get_size()
	var at := (point - r.position) / r.size * Vector2(mask_size)
	return mask.get_bitv(Vector2i(clampi(int(at.x), 0, mask_size.x - 1), clampi(int(at.y), 0, mask_size.y - 1)))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var ok := false
	if day != null and data is Dictionary and data.get("type", "") == "card":
		ok = day.can_play_card(data["card"], self)
	if ok != hover:
		hover = ok
		_update_style()
	return ok


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	hover = false
	_update_style()
	day.play_card(data["card"], self)


func _on_mouse_exited() -> void:
	if hover:
		hover = false
		_update_style()


func _notification(what: int) -> void:
	if Engine.is_editor_hint():
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		hint = data is Dictionary and data.get("type", "") == "card" \
			and Balance.JOBS[data["job"]]["spot"] == spot_id
		_update_style()
	elif what == NOTIFICATION_DRAG_END:
		hint = false
		hover = false
		_update_style()


func art_rect() -> Rect2:
	var tex := current_texture()
	if tex == null:
		return Rect2(Vector2.ZERO, size)
	var scale := minf(size.x / tex.get_width(), size.y / tex.get_height())
	var art_size := tex.get_size() * scale
	return Rect2(Vector2((size.x - art_size.x) * 0.5, size.y - art_size.y), art_size)


func _draw() -> void:
	var glow := 0.0
	if hover:
		glow = 1.0
	elif hint:
		glow = 0.6 + 0.25 * sin(_t * 5.0)
	if background:
		if glow > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(EMBER, 0.1 * glow))
			for i in 5:
				draw_line(Vector2(0, size.y - 2.0 - i * 2.0), Vector2(size.x, size.y - 2.0 - i * 2.0),
					Color(EMBER, (0.6 - i * 0.12) * glow), 2.0)
		return
	var tex := current_texture()
	if tex == null:
		return
	var r := art_rect()
	GroundShadow.draw(self, Vector2(r.get_center().x, r.end.y - 3.0), r.size.x * 0.92, clampf(r.size.x * 0.13, 8.0, 28.0), shadow)
	OutlineGlow.draw(self, tex, r, glow, 4.0 if hover else 3.0)
	draw_texture_rect(tex, r, false, Color(0.36, 0.3, 0.27) if smashed else Color.WHITE)


static func _mask_for(tex: Texture2D) -> BitMap:
	if not _masks.has(tex):
		var image := tex.get_image()
		if image.is_compressed():
			image.decompress()
		var mask := BitMap.new()
		mask.create_from_image_alpha(image, 0.2)
		mask.grow_mask(DROP_SLACK, Rect2i(Vector2i.ZERO, mask.get_size()))
		_masks[tex] = mask
	return _masks[tex]


func _update_tooltip() -> void:
	var spot_name: String = Balance.SPOTS[spot_id]["name"] if Balance.SPOTS.has(spot_id) else spot_id
	tooltip_text = spot_name + (" (smashed)" if smashed else "") + ("\n" + info if info != "" else "")


func _update_style() -> void:
	if art != null or background:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		var box := StyleBoxFlat.new()
		box.bg_color = PAPER
		box.border_color = INK
		box.set_border_width_all(2)
		if smashed:
			box.bg_color = Color(0.78, 0.76, 0.72)
			box.border_color = GREY
		elif hover:
			box.border_color = ORANGE
			box.set_border_width_all(6)
		elif hint:
			box.border_color = ORANGE
			box.set_border_width_all(3)
		add_theme_stylebox_override("panel", box)
		if is_node_ready() and not Engine.is_editor_hint():
			var spot_name: String = Balance.SPOTS[spot_id]["name"] if Balance.SPOTS.has(spot_id) else spot_id
			name_label.text = spot_name + (" (smashed)" if smashed else "")
	if not Engine.is_editor_hint():
		_update_tooltip()
	queue_redraw()
