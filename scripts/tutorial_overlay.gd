extends CanvasLayer
## Tutorial overlay: dims the screen around the highlighted areas, draws a pulsing glow around
## them and shows a short text box next to them.
## Blocking steps keep the mouse away from the game (the player reads, then presses Next).
## Other steps and tips let the game go on underneath.
## A tour is a list of steps shown one after another, each a Dictionary with:
##   "targets": Controls, Rect2s, or Arrays of Controls (one glow around all of them), up to 4
##   "text":    what to say
##   "enter":   optional Callable run before the step is shown (e.g. switch to another screen)
##   "next":    text of the Next button ("" hides it)
## plus any of the options of show_step().

signal next_pressed
signal skip_pressed
signal tour_finished(skipped: bool)

const BOX_WIDTH := 470.0
const GAP := 16.0            # space between a highlight and the text box
const EDGE := 10.0           # keep the text box this far from the screen edge
const GROW := 6.0            # the glow sits this far outside a highlighted area

@onready var spotlight: ColorRect = $Spotlight
@onready var box: PanelContainer = $Box
@onready var text_label: Label = $Box/VBox/Text
@onready var counter_label: Label = $Box/VBox/Buttons/Counter
@onready var skip_button: Button = $Box/VBox/Buttons/Skip
@onready var next_button: Button = $Box/VBox/Buttons/Next

var targets: Array = []
var blocking := true
var step_id := ""            # what is being shown, for the tutorial scripts and the tests
var seconds_left := -1.0     # a tip hides itself when this runs out (-1: it stays)
var tour: Array = []
var tour_index := -1
var _fixed_at: Variant = null
var _t := 0.0


func _ready() -> void:
	next_button.pressed.connect(_on_next)
	skip_button.pressed.connect(_on_skip)
	hide_step()


## Shows one step. Options: "blocking" (default true), "next" (button text, "" for none),
## "skip" (show Skip tutorial, default true), "counter" ("2 / 7"), "dim" (0..1),
## "seconds" (hide after this long), "id", and "at" (a fixed Vector2 for the text box).
func show_step(new_targets: Array, text: String, options := {}) -> void:
	targets = new_targets
	blocking = options.get("blocking", true)
	step_id = options.get("id", "")
	seconds_left = options.get("seconds", -1.0)
	_fixed_at = options.get("at", null)
	text_label.text = text
	var next_text: String = options.get("next", "Next")
	next_button.text = next_text
	next_button.visible = next_text != ""
	skip_button.visible = options.get("skip", true)
	counter_label.text = options.get("counter", "")
	spotlight.mouse_filter = Control.MOUSE_FILTER_STOP if blocking else Control.MOUSE_FILTER_IGNORE
	# during play the text box lets cards through to the work spots under it; only its buttons click
	for part in [box, $Box/VBox, $Box/VBox/Buttons, counter_label]:
		part.mouse_filter = Control.MOUSE_FILTER_STOP if blocking and part == box else Control.MOUSE_FILTER_IGNORE
	spotlight.material.set_shader_parameter("dim", options.get("dim", 0.62 if blocking else 0.0))
	spotlight.material.set_shader_parameter("rect_size", spotlight.size)
	visible = true
	_fit_text()
	_update()
	if blocking and next_button.visible:
		next_button.grab_focus()


func hide_step() -> void:
	visible = false
	targets = []
	step_id = ""
	seconds_left = -1.0
	spotlight.mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_showing() -> bool:
	return visible


func start_tour(steps: Array) -> void:
	tour = steps
	tour_index = -1
	_advance()


func in_tour() -> bool:
	return not tour.is_empty()


func _advance() -> void:
	tour_index += 1
	if tour_index >= tour.size():
		tour = []
		hide_step()
		tour_finished.emit(false)
		return
	var step: Dictionary = tour[tour_index]
	if step.has("enter"):
		step["enter"].call()
	var options := step.duplicate()
	if not options.has("counter") and tour.size() > 1:
		options["counter"] = "%d / %d" % [tour_index + 1, tour.size()]
	show_step(step.get("targets", []), step["text"], options)


func _on_next() -> void:
	if in_tour():
		_advance()
	else:
		hide_step()
	next_pressed.emit()


func _on_skip() -> void:
	var was_tour := in_tour()
	tour = []
	hide_step()
	skip_pressed.emit()
	if was_tour:
		tour_finished.emit(true)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	spotlight.material.set_shader_parameter("pulse", 0.72 + 0.28 * sin(_t * 3.4))
	_update()
	if seconds_left > 0.0:
		seconds_left -= delta
		if seconds_left <= 0.0:
			hide_step()


## Screen rectangle of a target: a Control, a Rect2, or an Array of Controls (their union).
func rect_of(target: Variant) -> Rect2:
	if target is Rect2:
		return target
	if target is Array:
		var all := Rect2()
		for part in target:
			var r := rect_of(part)
			if r.has_area():
				all = r if not all.has_area() else all.merge(r)
		return all
	if target is Control and is_instance_valid(target) and target.is_visible_in_tree():
		return target.get_global_rect()
	return Rect2()


func target_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for target in targets:
		var r := rect_of(target)
		if r.has_area():
			rects.append(r.grow(GROW))
	return rects


## Follows the targets (cards move as the hand changes) and keeps the text box beside them.
func _update() -> void:
	var rects := target_rects()
	for i in 4:
		var hole := Vector4(-1, -1, -1, -1)
		if i < rects.size():
			hole = Vector4(rects[i].position.x, rects[i].position.y, rects[i].size.x, rects[i].size.y)
		spotlight.material.set_shader_parameter("hole%d" % i, hole)
	_place_box(rects)


## The label wraps at a fixed width; its height is worked out here so the box fits at once.
func _fit_text() -> void:
	var font := text_label.get_theme_font("font")
	var font_size := text_label.get_theme_font_size("font_size")
	var width := BOX_WIDTH - 48.0
	var lines := font.get_multiline_string_size(text_label.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size)
	var line_count := maxi(1, roundi(lines.y / font.get_height(font_size)))
	text_label.custom_minimum_size = Vector2(width, lines.y + line_count * 3.0)
	box.reset_size()


## Puts the text box below, above, right or left of the highlighted areas, or failing that at the
## top or in the middle of the screen, wherever it covers none of them.
func _place_box(rects: Array[Rect2]) -> void:
	var screen := spotlight.size
	var size := box.get_combined_minimum_size()
	size.x = maxf(size.x, BOX_WIDTH)
	box.size = size
	if _fixed_at is Vector2:
		box.position = _fixed_at
		return
	if rects.is_empty():
		box.position = ((screen - size) * 0.5).round()
		return
	var all: Rect2 = rects[0]
	for r in rects:
		all = all.merge(r)
	var mid := all.get_center()
	var candidates := [
		Vector2(mid.x - size.x * 0.5, all.end.y + GAP),
		Vector2(mid.x - size.x * 0.5, all.position.y - GAP - size.y),
		Vector2(all.end.x + GAP, mid.y - size.y * 0.5),
		Vector2(all.position.x - GAP - size.x, mid.y - size.y * 0.5),
		Vector2((screen.x - size.x) * 0.5, 64.0),
		Vector2(EDGE, 64.0),
		Vector2(screen.x - size.x - EDGE, 64.0),
		Vector2((screen.x - size.x) * 0.5, (screen.y - size.y) * 0.5),
	]
	for i in candidates.size():
		var at: Vector2 = candidates[i]
		if i < 2:
			at.x = clampf(at.x, EDGE, screen.x - size.x - EDGE)
		elif i < 4:
			at.y = clampf(at.y, EDGE, screen.y - size.y - EDGE)
		var place := Rect2(at, size)
		if place.position.x < EDGE - 0.5 or place.position.y < EDGE - 0.5 \
				or place.end.x > screen.x - EDGE + 0.5 or place.end.y > screen.y - EDGE + 0.5:
			continue
		var covers := false
		for r in rects:
			if place.intersects(r.grow(4.0)):
				covers = true
				break
		if not covers:
			box.position = at.round()
			return
	box.position = ((screen - size) * 0.5).round()
