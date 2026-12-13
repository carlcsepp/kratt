extends CanvasLayer
## The dawn that opens every day, played over the day screen: the moon sinks into the fog, the
## sun comes up and slowly lights up the farm, and "Day 2" shows in the middle. Then the day takes
## over and the dawn fades away. With from_space, the view first comes down onto the farm
## out of black space (day 1 used to open like that; now it opens with scenes/forging.tscn).
## The game is paused meanwhile (this layer keeps running: process mode Always,
## set in its scene). A click, Space, Enter or Esc skips it.
## The picture is ui/dawn.gdshader over the night backdrop and its morning version.

signal finished                  # the day takes over (the dawn is still fading out)

const MOON_FROM := Vector2(585, 150)
const MOON_TO := Vector2(480, 530)     # down in the fog
const SUN_FROM := Vector2(885, 490)    # still in the fog
const SUN_TO := Vector2(885, 285)
const PAN_FROM := 1350.0               # how far up in black space the view starts before the first day
const PAN_TIME := 4.0
const HAND_OVER := 6.0                 # seconds from the night until the day takes over
const FADE_OUT := 0.6

@onready var root: Control = $Root
@onready var picture: ColorRect = $Root/Picture
@onready var title: Label = $Root/Title
@onready var black: ColorRect = $Root/Black

var hand_over_at := HAND_OVER    # when the day takes over, counted from the start
var _tween: Tween
var _over := false               # the day has taken over
var _paused_game := false


func _exit_tree() -> void:
	_pause_game(false)


## Plays the dawn before the given day. With from_space, the view first comes down out of the dark.
func play(day_number: int, from_space := false) -> void:
	title.text = "Day %d" % day_number
	var mat := picture.material as ShaderMaterial
	mat.set_shader_parameter("light", 0.0)
	mat.set_shader_parameter("glow", 0.0)
	mat.set_shader_parameter("pan", PAN_FROM if from_space else 0.0)
	mat.set_shader_parameter("haze_amount", 1.0 if from_space else 0.0)
	_moon_at(0.0)
	_sun_at(0.0)
	title.modulate.a = 0.0
	_pause_game(true)
	_tween = create_tween().set_parallel(true)
	var start := 0.0
	if from_space:
		black.modulate.a = 0.0
		_tween.tween_property(mat, "shader_parameter/pan", 0.0, PAN_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# once the view has come down, the haze over the sky lifts
		_tween.tween_property(mat, "shader_parameter/haze_amount", 0.0, 1.8).set_delay(PAN_TIME)
		start = PAN_TIME - 0.4
	else:
		black.modulate.a = 1.0
		_tween.tween_property(black, "modulate:a", 0.0, 0.6)
	var title_y := title.position.y
	_tween.tween_method(_moon_at, 0.0, 1.0, 2.6).set_delay(start + 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_method(_sun_at, 0.0, 1.0, 3.4).set_delay(start + 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(mat, "shader_parameter/glow", 1.0, 2.0).set_delay(start + 1.4)
	_tween.tween_property(mat, "shader_parameter/light", 1.0, 3.6).set_delay(start + 1.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(mat, "shader_parameter/glow", 0.4, 1.5).set_delay(start + 3.8)
	_tween.tween_property(title, "modulate:a", 1.0, 0.6).set_delay(start + 4.5)
	_tween.tween_property(title, "position:y", title_y - 12.0, 1.5).from(title_y).set_delay(start + 4.5)
	hand_over_at = start + HAND_OVER
	_tween.tween_callback(_hand_over).set_delay(hand_over_at)


## Jumps to the end: the day takes over right away.
func skip() -> void:
	if _over:
		return
	if _tween != null:
		_tween.kill()
	_hand_over(0.3)


func is_over() -> bool:
	return _over


func _input(event: InputEvent) -> void:
	if _over:
		return
	var click: bool = event is InputEventMouseButton and event.pressed
	if click or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()


func _moon_at(t: float) -> void:
	picture.material.set_shader_parameter("moon_pos", MOON_FROM.lerp(MOON_TO, t))


func _sun_at(t: float) -> void:
	picture.material.set_shader_parameter("sun_pos", SUN_FROM.lerp(SUN_TO, t))


func _hand_over(fade := FADE_OUT) -> void:
	_over = true
	_pause_game(false)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, fade)
	out.tween_callback(queue_free)


func _pause_game(on: bool) -> void:
	if on == _paused_game or not is_inside_tree():
		return
	_paused_game = on
	get_tree().paused = on
