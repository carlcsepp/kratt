extends Control
## The last night: give the kratt the one job it can never finish, a ladder of bread up to the sky.
## It opens like the dawn, out of black onto the farm at night with a title card. You give the
## order, and the rest plays by itself: the ladder goes up out of your loaves and the view rises
## with the climbing kratt. With enough bread it reaches the moon and burns up like a falling star;
## without, it comes back down and the dark closes in on its glowing eye.
## ladder_stage.gd draws it and keeps the time; this script moves the camera, the sky and the words.
## Once the order is given, a click, Space, Enter or Esc skips to the end.

@onready var sky: ColorRect = $Sky
@onready var world: Control = $World
@onready var stage: Control = $World/Stage
@onready var iris: ColorRect = $Iris
@onready var eye_glow: Control = $EyeGlow
@onready var title_label: Label = $Title
@onready var text_label: Label = $Text
@onready var count_box: Control = $Count
@onready var count_label: Label = $Count/Label
@onready var result_label: Label = $Result
@onready var order_button: Button = $OrderButton
@onready var continue_button: Button = $ContinueButton
@onready var black: ColorRect = $Black

var success := false
var _leaving := false


func _ready() -> void:
	if Run.deck.is_empty():
		Run.new_run()
	var need := Run.ladder_bread()
	text_label.text = "Tonight you give the kratt the one job it can never finish: a ladder of bread up to the sky."
	count_label.text = "%d / %d loaves" % [Run.bread, need]
	stage.loaves_needed = need
	stage.loaves = Run.bread
	order_button.pressed.connect(order_ladder)
	eye_glow.draw.connect(_draw_eye_glow)
	continue_button.pressed.connect(_on_continue)
	continue_button.visible = false
	result_label.text = ""
	_update_view()
	# out of black onto the farm, then the words one after another
	for node in [title_label, text_label, count_box, order_button]:
		node.modulate.a = 0.0
	black.modulate.a = 1.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(black, "modulate:a", 0.0, 1.2)
	tw.tween_property(title_label, "modulate:a", 1.0, 0.9).set_delay(0.6)
	tw.tween_property(text_label, "modulate:a", 1.0, 0.9).set_delay(1.3)
	tw.tween_property(count_box, "modulate:a", 1.0, 0.8).set_delay(1.9)
	tw.tween_property(order_button, "modulate:a", 1.0, 0.7).set_delay(2.4)
	order_button.grab_focus.call_deferred()


func order_ladder() -> void:
	if stage.playing:
		return
	order_button.disabled = true
	success = Run.bread >= Run.ladder_bread()
	stage.success = success
	stage.start()
	var tw := create_tween().set_parallel(true)
	for node in [title_label, text_label, count_box, order_button]:
		tw.tween_property(node, "modulate:a", 0.0, 0.5)


func _process(_delta: float) -> void:
	_update_view()
	if stage.finished and not continue_button.visible:
		_show_ending()


func _update_view() -> void:
	var cam: float = stage.camera()
	world.position = Vector2(0.0, -cam)
	var sky_mat := sky.material as ShaderMaterial
	sky_mat.set_shader_parameter("cam", cam)
	sky_mat.set_shader_parameter("flash", stage.flash())
	sky_mat.set_shader_parameter("flash_pos", stage.flash_point())
	var iris_mat := iris.material as ShaderMaterial
	iris_mat.set_shader_parameter("close", stage.darkness())
	iris_mat.set_shader_parameter("focus", stage.eye_point() - Vector2(0.0, cam))
	eye_glow.queue_redraw()


## In the dark at the end of the bad ending, only the kratt's eye is left burning.
func _draw_eye_glow() -> void:
	var dark: float = stage.darkness()
	if dark <= 0.0:
		return
	var at: Vector2 = stage.eye_point() - Vector2(0.0, stage.camera())
	var flicker := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.009)
	var tex: Texture2D = stage.glow_texture
	eye_glow.draw_texture_rect(tex, Rect2(at - Vector2(34, 34), Vector2(68, 68)), false, Color(0.91, 0.38, 0.08, 0.55 * dark * flicker))
	eye_glow.draw_texture_rect(tex, Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, Color(1.0, 0.74, 0.38, 0.95 * dark))


func _show_ending() -> void:
	order_button.visible = false
	continue_button.visible = true
	continue_button.disabled = false
	if success:
		result_label.text = "It burned out like a falling star. The farm is quiet now."
	else:
		result_label.text = "The bread ran out. The kratt came back down, looking for more work..."
		# the ladder is lost in the dark, so the words can sit in the middle of the screen
		result_label.position.x += 120.0
		continue_button.position.x += 120.0
	result_label.modulate.a = 0.0
	continue_button.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(result_label, "modulate:a", 1.0, 1.0)
	tw.tween_property(continue_button, "modulate:a", 1.0, 0.8).set_delay(0.8)
	continue_button.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if not stage.playing or stage.finished or event.is_echo():
		return
	var click: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	if click or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stage.skip()


func _on_continue() -> void:
	if _leaving:
		return
	_leaving = true
	continue_button.disabled = true
	if Run.testing:
		_finish()
		return
	var tw := create_tween()
	tw.tween_property(black, "modulate:a", 1.0, 0.6)
	tw.tween_callback(_finish)


func _finish() -> void:
	if success:
		Run.finish(true, "Free at last", "The kratt climbed the bread ladder and burst into a fireball. Folk will say they saw a falling star over your farm.")
	else:
		Run.finish(false, "The ladder was too short",
			"You had %d of the %d loaves the ladder needed. The kratt came back down, found no work, and found you." % [Run.bread, Run.ladder_bread()])
