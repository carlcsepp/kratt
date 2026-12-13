extends CanvasLayer

signal finished

const FADE_OUT := 0.6

@onready var root: Control = $Root
@onready var picture: ColorRect = $Root/Picture
@onready var stage: Control = $Root/Stage
@onready var black: ColorRect = $Root/Black

var _playing := false
var _over := false
var _paused_game := false


func _exit_tree() -> void:
	_pause_game(false)


func play(_day_number := 1, _from_space := false) -> void:
	_playing = true
	_pause_game(true)
	stage.start()
	_update_view()


func skip() -> void:
	if _over:
		return
	stage.skip()
	_update_view()
	_hand_over(0.3)


func is_over() -> bool:
	return _over


func _process(delta: float) -> void:
	if not _playing or _over:
		return
	stage.step(delta)
	_update_view()
	if stage.finished:
		_hand_over(FADE_OUT)


func _update_view() -> void:
	var mat := picture.material as ShaderMaterial
	mat.set_shader_parameter("light", stage.light_level())
	mat.set_shader_parameter("red", stage.red())
	mat.set_shader_parameter("ember", stage.ember())
	mat.set_shader_parameter("ember_pos", stage.eye_screen())
	black.modulate.a = stage.blackness()


func _input(event: InputEvent) -> void:
	if _over or not _playing or event.is_echo():
		return
	var click: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	if click or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()


func _hand_over(fade: float) -> void:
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
