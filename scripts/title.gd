extends Control
## Title screen: the KRATT logo on black (art/title/kratt_logo.png), with Play and How to play.
## While the mouse is on Play, the skull's right eye in the logo starts to glow like the kratt's.
## Play fades the menu out, and the first day opens with the view coming down onto the farm at
## night out of the dark (scenes/dawn.tscn). The menu follows the mouse or the arrow keys.
## F11 switches full screen, here and anywhere else.

const FADE_IN := 0.9
const FADE_OUT := 0.5
const ORANGE := Color(0.9, 0.38, 0.08)        # the same ember as the kratt's eye (scripts/kratt.gd)
const EMBER_CORE := Color(1.0, 0.78, 0.42)

@onready var menu: Control = $Menu
@onready var play_button: Button = $Menu/Buttons/PlayButton
@onready var how_to_button: Button = $Menu/Buttons/HowToButton
@onready var overlay: Control = $HowToOverlay
@onready var close_button: Button = $HowToOverlay/Panel/Box/CloseButton
@onready var eye: Control = $Menu/Logo/Eye    # in the skull's right eye socket

var _tween: Tween
var _eye_tween: Tween
var _leaving := false
var _t := 0.0


func _ready() -> void:
	play_button.pressed.connect(_on_start)
	how_to_button.pressed.connect(_show_how_to.bind(true))
	close_button.pressed.connect(_show_how_to.bind(false))
	# the item under the mouse is the one lit up, the same as with the arrow keys
	for button in [play_button, how_to_button, close_button]:
		button.mouse_entered.connect(button.grab_focus)
	$HowToOverlay/Dim.gui_input.connect(_on_dim_input)
	play_button.mouse_entered.connect(_light_eye.bind(true))
	play_button.mouse_exited.connect(_light_eye.bind(false))
	eye.draw.connect(_draw_eye)
	overlay.hide()
	play_button.grab_focus()
	if not Run.testing:
		menu.modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(menu, "modulate:a", 1.0, FADE_IN)


func _process(delta: float) -> void:
	if eye.modulate.a > 0.0:
		_t += delta
		eye.queue_redraw()


## The eye fades in while the mouse is on Play, and out again when it leaves.
func _light_eye(on: bool) -> void:
	if _eye_tween:
		_eye_tween.kill()
	_eye_tween = create_tween()
	_eye_tween.tween_property(eye, "modulate:a", 1.0 if on else 0.0, 0.5 if on else 0.3)


## A tiny ember: a faint halo, an orange eyeball and a hot core, flickering a little.
func _draw_eye() -> void:
	var glow := 0.85 + 0.15 * sin(_t * 5.0) * sin(_t * 3.1)
	eye.draw_circle(Vector2.ZERO, 6.0, Color(ORANGE, 0.1 * glow), true, -1.0, true)
	eye.draw_circle(Vector2.ZERO, 3.0, Color(ORANGE, 0.28 * glow), true, -1.0, true)
	eye.draw_circle(Vector2.ZERO, 1.4, Color(ORANGE, glow), true, -1.0, true)
	eye.draw_circle(Vector2.ZERO, 0.6, Color(EMBER_CORE, glow), true, -1.0, true)


func _unhandled_input(event: InputEvent) -> void:
	if overlay.visible and event.is_action_pressed("ui_cancel"):
		_show_how_to(false)
		get_viewport().set_input_as_handled()


func _show_how_to(open: bool) -> void:
	overlay.visible = open
	if open:
		close_button.grab_focus()
	else:
		how_to_button.grab_focus()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_show_how_to(false)


func _on_start() -> void:
	if _leaving:
		return
	_leaving = true
	Run.new_run()
	if Run.testing:
		_go_to_day()
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(menu, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_go_to_day)


func _go_to_day() -> void:
	get_tree().change_scene_to_file("res://scenes/day.tscn")
