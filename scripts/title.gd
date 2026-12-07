extends Control
## Title screen: the kratt, the scratched logo and PLAY on a dark backdrop.
## The short rules open from "How to play"; "Tutorial" turns the tutorial on or off.
## The art is laid out in the original 1604x981 key art pixels inside $Art,
## which is scaled to cover the 1280x720 screen.

const PLAY_GLOW := Color(1.38, 1.24, 1.05, 1.0)  # PLAY brightens on hover/focus
const FADE_IN := 0.9
const FADE_OUT := 0.35

@onready var start_button: Button = $Art/StartButton
@onready var play_art: TextureRect = $Art/PlayArt
@onready var how_to_button: Button = $HowToButton
@onready var tutorial_button: Button = $TutorialButton
@onready var overlay: Control = $HowToOverlay
@onready var close_button: Button = $HowToOverlay/Panel/Box/CloseButton
@onready var fade: ColorRect = $Fade

var _hovering := false
var _keyboard := false  # last input was keys/pad, so show focus as the glow
var _glow_tween: Tween
var _fade_tween: Tween
var _leaving := false


func _ready() -> void:
	start_button.pressed.connect(_on_start)
	start_button.mouse_entered.connect(_set_hover.bind(true))
	start_button.mouse_exited.connect(_set_hover.bind(false))
	start_button.focus_entered.connect(_update_glow)
	start_button.focus_exited.connect(_update_glow)
	how_to_button.pressed.connect(_show_how_to.bind(true))
	tutorial_button.pressed.connect(_toggle_tutorial)
	_update_tutorial_button()
	close_button.pressed.connect(_show_how_to.bind(false))
	$HowToOverlay/Dim.gui_input.connect(_on_dim_input)
	overlay.hide()
	start_button.grab_focus()
	if not Run.testing:
		fade.modulate.a = 1.0
		_fade_tween = create_tween()
		_fade_tween.tween_property(fade, "modulate:a", 0.0, FADE_IN)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if not _keyboard:
			_keyboard = true
			_update_glow()
	elif event is InputEventMouseMotion and _keyboard:
		_keyboard = false
		_update_glow()


func _unhandled_input(event: InputEvent) -> void:
	if overlay.visible and event.is_action_pressed("ui_cancel"):
		_show_how_to(false)
		get_viewport().set_input_as_handled()


func _set_hover(on: bool) -> void:
	_hovering = on
	_update_glow()


func _update_glow() -> void:
	var lit := _hovering or (_keyboard and start_button.has_focus())
	if _glow_tween:
		_glow_tween.kill()
	_glow_tween = create_tween()
	_glow_tween.tween_property(play_art, "modulate", PLAY_GLOW if lit else Color.WHITE, 0.15)


## Turns the tutorials (first day, first pastor visit, first night market) on or off.
func _toggle_tutorial() -> void:
	Run.set_tutorials_on(not Run.tutorials_on())
	_update_tutorial_button()


func _update_tutorial_button() -> void:
	tutorial_button.text = "TUTORIAL: ON" if Run.tutorials_on() else "TUTORIAL: OFF"


func _show_how_to(open: bool) -> void:
	overlay.visible = open
	if open:
		close_button.grab_focus()
	else:
		start_button.grab_focus()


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
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade, "modulate:a", 1.0, FADE_OUT)
	_fade_tween.tween_callback(_go_to_day)


func _go_to_day() -> void:
	get_tree().change_scene_to_file("res://scenes/day.tscn")
