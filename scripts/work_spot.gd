@tool
extends Panel
## A place where the kratt works. Drop a task card on it if the card names this spot.
## With `art` set, the spot is its hand-drawn picture and only the drawn part takes the card
## (a warm glow traces the picture while a card that fits is dragged). With `background` set, the
## spot is part of the backdrop (the forest) and its whole rectangle takes the card. With neither,
## it is a plain white box. The spot's name shows as a tooltip.
## @tool: the pictures show in the editor too, so the spots can be placed by eye.

const Balance = preload("res://scripts/balance.gd")
const FireTexture = preload("res://art/handdrawn/icon_fire.png")
const GroundShadow = preload("res://scripts/ground_shadow.gd")

const INK := Color(0.08, 0.07, 0.06)
const PAPER := Color(0.945, 0.925, 0.875)
const ORANGE := Color(0.91, 0.35, 0.05)
const EMBER := Color(1.0, 0.62, 0.22)
const GREY := Color(0.55, 0.53, 0.5)
const DROP_SLACK := 4      # pixels around the drawn part that still take a card

@export var spot_id := ""
## The spot's picture, fitted into the rectangle standing on its bottom edge.
@export var art: Texture2D:
	set(value):
		art = value
		queue_redraw()
## Other pictures by state name, shown by set_state() (the rye field: "half", "cut").
@export var art_states := {}
## The spot is part of the backdrop (the forest): nothing is drawn, the whole rectangle takes cards.
@export var background := false
## How dark the soft shadow under the picture is (0 for flat things on the ground, like the field).
@export var shadow := 1.0
## Where the kratt stands while working here, inside the rectangle. (-1, -1): near the bottom right.
@export var stand_at := Vector2(-1, -1)

var day: Node = null      # set by the day scene
var smashed := false
var hover := false        # a card that fits is being dragged over this spot
var hint := false         # a card that fits this spot is being dragged somewhere
var state := ""           # which picture of art_states is shown ("" for art)
var info := ""            # what the spot is doing ("#1 working"), shown in the tooltip
var _t := 0.0

static var _masks := {}         # texture -> BitMap of its drawn pixels (shared by all spots)
static var _silhouettes := {}   # texture -> white silhouette for the glow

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


## Where the kratt stands (its feet) while working here, in the map's coordinates.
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


## Shows another picture from art_states ("" for the normal one).
func set_state(value: String) -> void:
	if value != state:
		state = value
		queue_redraw()


func current_texture() -> Texture2D:
	if state != "" and art_states.has(state):
		return art_states[state]
	return art


func _process(delta: float) -> void:
	if smashed or hover or hint:
		_t += delta
		queue_redraw()


## Only the drawn part of the picture takes a card (or the whole rectangle for the backdrop's forest).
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


## The picture's rectangle: as big as fits, standing on the bottom edge.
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
		# the forest is the backdrop itself: a warm wash and a glowing edge while a card fits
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
	if glow > 0.0:
		# a glow that follows the picture's outline
		var silhouette := _silhouette_for(tex)
		var reach := 4.0 if hover else 3.0
		for k in 12:
			var a := TAU * (k + 0.5) / 12.0
			draw_texture_rect(silhouette, Rect2(r.position + Vector2(cos(a), sin(a)) * reach * 2.4, r.size), false, Color(EMBER, 0.14 * glow))
		for k in 12:
			var a := TAU * k / 12.0
			draw_texture_rect(silhouette, Rect2(r.position + Vector2(cos(a), sin(a)) * reach, r.size), false, Color(EMBER, 0.5 * glow))
	draw_texture_rect(tex, r, false, Color(0.36, 0.3, 0.27) if smashed else Color.WHITE)
	if smashed:
		# smashed: the picture is charred and a fire still flickers on it
		var flicker := 0.85 + 0.15 * sin(_t * 11.0) * sin(_t * 7.3)
		var fire_size := FireTexture.get_size() * clampf(r.size.y / 150.0, 0.6, 1.1) * flicker
		draw_texture_rect(FireTexture, Rect2(r.get_center() - Vector2(fire_size.x * 0.5, fire_size.y * 0.75), fire_size),
			false, Color(1, 1, 1, 0.92))


## Which pixels of a picture are drawn (grown a little, so a card dropped on an edge still counts).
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


## The picture in plain white, keeping its outline: drawn tinted around it for the glow.
static func _silhouette_for(tex: Texture2D) -> Texture2D:
	if not _silhouettes.has(tex):
		var image := tex.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var white := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		var silhouette := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		silhouette.blit_rect_mask(white, image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		_silhouettes[tex] = ImageTexture.create_from_image(silhouette)
	return _silhouettes[tex]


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
