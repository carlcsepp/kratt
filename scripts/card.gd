extends Control
## A task card in the hand, drawn like a small playing card in the game's folk style: a dark
## wooden frame with nail heads, a parchment face, a picture of the work spot it sends the kratt
## to, the job's name on a ribbon, how many seconds it takes on a wax seal (its colour says what
## kind of job it is), whether it is in the barn, the yard or far off, what it pays and how good
## the kratt already is at it.
## Drag it onto the work spot in its picture to give the kratt an order. The hand (hand.gd) fans
## the cards out and lifts the one under the mouse; it sets `lifted` so the card glows.

const Balance = preload("res://scripts/balance.gd")

const SIZE := Vector2(150, 210)
const INK := Color(0.07, 0.05, 0.035)
const WOOD := Color(0.23, 0.155, 0.1)
const WOOD_LIGHT := Color(0.5, 0.36, 0.22)
const NAIL := Color(0.4, 0.38, 0.35)
const RIBBON := Color(0.8, 0.69, 0.5)
const PAPER_INK := Color(0.2, 0.13, 0.07)
const CREAM := Color(0.97, 0.91, 0.79)
const EMBER := Color(1.0, 0.6, 0.22)
const WINDOW := Rect2(14, 15, 122, 90)      # the picture
const SEAL := Vector2(23, 23)               # the wax seal with the time on it
const KIND_COLORS := {
	"Chore": Color(0.45, 0.31, 0.16), "Bake": Color(0.66, 0.3, 0.09), "Busywork": Color(0.4, 0.38, 0.35),
	"Far chore": Color(0.25, 0.36, 0.24), "Theft": Color(0.52, 0.08, 0.06),
}

@export var spot_art: Dictionary = {}       # work spot -> its picture (set in card.tscn)
@export var job_art: Dictionary = {}        # job -> a picture of its own instead of its spot's
@export var coin_icon: Texture2D
@export var bread_icon: Texture2D
@export var eye_icon: Texture2D

var job := ""
var extra := false   # not from the deck (the cows' cards, the bread mown rye brings): used up when played
var lifted := 0.0:                          # 0..1: the card under the mouse glows
	set(value):
		if not is_equal_approx(value, lifted):
			lifted = value
			queue_redraw()

@onready var window: Control = $Window
@onready var art: TextureRect = $Art
@onready var front: Control = $Front
@onready var title_label: Label = $Title
@onready var where_label: Label = $Where
@onready var time_label: Label = $Time
@onready var reward_box: HBoxContainer = $Rewards
@onready var skill_label: Label = $Skill

var _frame := StyleBoxFlat.new()
var _bevel := StyleBoxFlat.new()
var _window := StyleBoxFlat.new()
var _window_line := StyleBoxFlat.new()
var _light: GradientTexture2D
static var _thumbs := {}                    # picture -> a card-sized copy, made once


func setup(job_id: String) -> void:
	job = job_id
	if is_node_ready():
		refresh()


func _ready() -> void:
	size = SIZE
	pivot_offset = Vector2(SIZE.x * 0.5, SIZE.y)
	_frame.bg_color = WOOD
	_frame.set_corner_radius_all(11)
	_frame.set_border_width_all(2)
	_frame.border_color = INK
	_frame.anti_aliasing = true
	_bevel.draw_center = false
	_bevel.set_corner_radius_all(8)
	_bevel.set_border_width_all(1)
	_bevel.border_color = WOOD_LIGHT
	_window.bg_color = Color(0.13, 0.1, 0.075)
	_window.corner_radius_top_left = 16
	_window.corner_radius_top_right = 16
	_window.corner_radius_bottom_left = 4
	_window.corner_radius_bottom_right = 4
	_window_line.draw_center = false
	_window_line.corner_radius_top_left = 16
	_window_line.corner_radius_top_right = 16
	_window_line.corner_radius_bottom_left = 4
	_window_line.corner_radius_bottom_right = 4
	_window_line.set_border_width_all(2)
	_window_line.border_color = INK
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	_light = GradientTexture2D.new()
	_light.gradient = fade
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1.0, 0.5)
	window.draw.connect(_draw_window)
	front.draw.connect(_draw_front)
	refresh()


## Updates the card, e.g. after the kratt has learned the job and it got faster.
func refresh() -> void:
	if job == "" or not is_node_ready():
		return
	var data: Dictionary = Balance.JOBS[job]
	var level: int = Run.skill.get(job, 0)
	title_label.text = data["title"]
	_fit(title_label, 17, 12, WINDOW.size.x)
	where_label.text = _place(data["spot"])
	time_label.text = "%.1f" % Run.job_time(job)   # seconds
	skill_label.text = "Kratt skill %d" % level
	art.texture = _thumb(job_art.get(job, spot_art.get(data["spot"], null)))
	_fill_rewards(data)
	queue_redraw()
	window.queue_redraw()
	front.queue_redraw()


## A card-sized copy of a work spot's picture: the big pictures look grainy when shrunk on the fly.
static func _thumb(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _thumbs.has(tex):
		return _thumbs[tex]
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	if img.is_compressed():
		img.decompress()
	var fit := minf(220.0 / img.get_width(), 152.0 / img.get_height())
	if fit < 1.0:
		img.resize(maxi(1, int(img.get_width() * fit)), maxi(1, int(img.get_height() * fit)), Image.INTERPOLATE_LANCZOS)
	var small := ImageTexture.create_from_image(img)
	_thumbs[tex] = small
	return small


func kind_color() -> Color:
	return KIND_COLORS.get(Balance.JOBS[job]["kind"], KIND_COLORS["Chore"]) if job != "" else KIND_COLORS["Chore"]


## "Barn", "Yard" or "Far" (the picture shows which work spot)
func _place(spot_id: String) -> String:
	var spot: Dictionary = Balance.SPOTS[spot_id]
	return "Far" if spot["far"] else ("Barn" if spot["map"] == "barn" else "Yard")


## Shrinks a label's font until its text fits on one line.
func _fit(label: Label, biggest: int, smallest: int, width: float) -> void:
	var font := label.get_theme_font("font")
	var font_size := biggest
	while font_size > smallest and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)


func _fill_rewards(data: Dictionary) -> void:
	for child in reward_box.get_children():
		reward_box.remove_child(child)
		child.queue_free()
	var parts := []
	if data["coins"] > 0:
		parts.append([coin_icon, "+%d" % data["coins"], PAPER_INK])
	if data["bread"] > 0:
		parts.append([bread_icon, "+%d" % data["bread"], PAPER_INK])
	if data["suspicion"] > 0:
		parts.append([eye_icon, "+%d" % data["suspicion"], KIND_COLORS["Theft"]])
	for part in parts:   # (none for busywork: it only keeps the kratt busy)
		var icon := TextureRect.new()
		icon.texture = part[0]
		icon.custom_minimum_size = Vector2(17, 17)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.self_modulate = part[2]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if part[0] == bread_icon:
			icon.pivot_offset = Vector2(8.5, 8.5)
			icon.rotation = -PI / 4.0                   # the loaf leans, as in the top bar
		var amount := Label.new()
		amount.text = part[1]
		amount.add_theme_font_size_override("font_size", 16)
		amount.add_theme_color_override("font_color", part[2])
		reward_box.add_child(icon)
		reward_box.add_child(amount)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, SIZE)
	# a shadow on the table, or a warm glow when the card is lifted
	_frame.shadow_color = Color(0, 0, 0, 0.5).lerp(Color(EMBER, 0.55), lifted)
	_frame.shadow_size = int(lerpf(7.0, 16.0, lifted))
	_frame.shadow_offset = Vector2(2, 4).lerp(Vector2.ZERO, lifted)
	draw_style_box(_frame, rect)
	draw_style_box(_bevel, rect.grow(-4.0))
	# nail heads in the corners the seal leaves free
	for at in [Vector2(SIZE.x - 8.0, 8.0), Vector2(8.0, SIZE.y - 8.0), SIZE - Vector2(8.0, 8.0)]:
		draw_circle(at, 2.4, INK, true, -1.0, true)
		draw_circle(at + Vector2(-0.5, -0.5), 1.6, NAIL, true, -1.0, true)


## The picture's backdrop, between the parchment and the picture (Art): dark, lit in the middle.
func _draw_window() -> void:
	window.draw_style_box(_window, WINDOW)
	var glow := Rect2(WINDOW.get_center() - Vector2(70, 52), Vector2(140, 104))
	window.draw_texture_rect(_light, glow, false, Color(0.62, 0.5, 0.36, 0.55))


## Over the picture (Art): its frame, the ribbon with the name and the wax seal with the time.
func _draw_front() -> void:
	var c := kind_color()
	# the window's frame
	front.draw_style_box(_window_line, WINDOW)
	_window_line.border_color = c.lightened(0.15)
	_window_line.set_border_width_all(1)
	front.draw_style_box(_window_line, WINDOW.grow(-2.5))
	_window_line.border_color = INK
	_window_line.set_border_width_all(2)
	# the ribbon with the name
	var y := WINDOW.end.y - 8.0
	var ribbon := PackedVector2Array([Vector2(5, y), Vector2(SIZE.x - 5, y), Vector2(SIZE.x - 11, y + 14),
		Vector2(SIZE.x - 5, y + 28), Vector2(5, y + 28), Vector2(11, y + 14)])
	var below := PackedVector2Array()
	for p in ribbon:
		below.append(p + Vector2(0, 2.5))
	front.draw_colored_polygon(below, Color(0, 0, 0, 0.35))
	front.draw_colored_polygon(ribbon, RIBBON)
	front.draw_line(Vector2(12, y + 2.5), Vector2(SIZE.x - 12, y + 2.5), Color(1, 0.96, 0.86, 0.45), 1.2, true)
	var loop := ribbon.duplicate()
	loop.append(ribbon[0])
	front.draw_polyline(loop, INK, 1.5, true)
	# the wax seal, a little uneven at the edge
	var wax := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		wax.append(SEAL + Vector2(cos(a), sin(a)) * (19.0 + 1.3 * sin(a * 5.0 + 1.1) + 0.7 * sin(a * 11.0)))
	var shadow := PackedVector2Array()
	for p in wax:
		shadow.append(p + Vector2(1.5, 2.0))
	front.draw_colored_polygon(shadow, Color(0, 0, 0, 0.4))
	front.draw_colored_polygon(wax, c.darkened(0.1))
	front.draw_arc(SEAL, 14.5, 0.0, TAU, 28, c.lightened(0.22), 1.4, true)
	front.draw_arc(SEAL + Vector2(-3, -4), 9.0, PI * 1.05, PI * 1.6, 8, Color(1, 1, 1, 0.22), 2.0, true)
	var ring := wax.duplicate()
	ring.append(wax[0])
	front.draw_polyline(ring, INK, 1.5, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		modulate = Color(1, 1, 1, 1)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if job == "":
		return null
	var copy: Control = load(scene_file_path).instantiate()
	copy.setup(job)
	copy.scale = Vector2(0.8, 0.8)
	copy.modulate = Color(1, 1, 1, 0.92)
	copy.position = -SIZE * 0.4
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.add_child(copy)
	set_drag_preview(holder)
	modulate = Color(1, 1, 1, 0.35)
	return {"type": "card", "card": self, "job": job}
