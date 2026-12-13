extends Node

const Balance = preload("res://scripts/balance.gd")
const SETTINGS_PATH := "user://settings.cfg"
const TUTORIALS := ["intro", "clock", "queue", "learned", "fuse", "rampage", "suspicion", "rye", "bread",
	"cows", "pastor_coming", "pastor_answer", "market"]

var day := 1
var coins := 0
var bread := 0
var suspicion := 0
var rampages := 0
var deck: Array[String] = []
var skill := {}
var charms: Array[String] = []
var cows := false
var cows_fed_day := 0
var rye_step := 0
var jobs_done := 0
var won := false
var ended := false
var end_title := ""
var end_reason := ""
var testing := false
var rng := RandomNumberGenerator.new()
var tutorials_seen := {}
var fullscreen := false

signal fullscreen_changed(on: bool)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_fast_forward_key()
	_add_fullscreen_key()
	load_settings()
	apply_fullscreen()
	new_run()


func _add_fast_forward_key() -> void:
	if InputMap.has_action("fast_forward"):
		return
	InputMap.add_action("fast_forward")
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	InputMap.action_add_event("fast_forward", shift)


func _add_fullscreen_key() -> void:
	if InputMap.has_action("toggle_fullscreen"):
		return
	InputMap.add_action("toggle_fullscreen")
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	InputMap.action_add_event("toggle_fullscreen", f11)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen") and not event.is_echo():
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


# --- full screen ---

func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_fullscreen()
	save_settings()
	fullscreen_changed.emit(on)


func apply_fullscreen() -> void:
	if testing or DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


# --- tutorials ---

func tutorial_wanted(id: String) -> bool:
	return not testing and not is_tutorial_seen(id)


func is_tutorial_seen(id: String) -> bool:
	return tutorials_seen.get(id, false)


func mark_tutorial_seen(id: String) -> void:
	tutorials_seen[id] = true


func set_tutorials_on(on: bool) -> void:
	for id in TUTORIALS:
		tutorials_seen[id] = not on


func tutorials_on() -> bool:
	for id in TUTORIALS:
		if not tutorials_seen.get(id, false):
			return true
	return false


func load_settings(path := SETTINGS_PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	fullscreen = bool(config.get_value("display", "fullscreen", false))


func save_settings() -> void:
	if testing:
		return
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.save(SETTINGS_PATH)


func new_run(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	day = 1
	coins = Balance.START_COINS
	bread = Balance.START_BREAD
	suspicion = 0
	rampages = 0
	deck.clear()
	for job in Balance.START_DECK:
		deck.append(job)
	skill.clear()
	for job in Balance.JOBS:
		skill[job] = 0
	charms.clear()
	cows = false
	cows_fed_day = 0
	rye_step = 0
	jobs_done = 0
	won = false
	ended = false
	end_title = ""
	end_reason = ""


func job_time(job: String) -> float:
	var base: float = Balance.JOBS[job]["time"]
	var level: int = skill.get(job, 0)
	return maxf(Balance.MIN_JOB_TIME, base * pow(Balance.LEARN_FACTOR, level))


func coin_quota() -> int:
	return Balance.COIN_QUOTA


func fuse_today() -> float:
	return Balance.FUSE_TIMES[clampi(day - 1, 0, Balance.FUSE_TIMES.size() - 1)]


func visit_today() -> float:
	return Balance.VISIT_TIMES[clampi(day - 1, 0, Balance.VISIT_TIMES.size() - 1)]


func ladder_bread() -> int:
	return maxi(1, Balance.LADDER_BREAD - (2 if has_charm("crust") else 0))


func has_charm(id: String) -> bool:
	return charms.has(id)


func milk_today() -> bool:
	return cows and cows_fed_day > 0 and cows_fed_day == day - 1


func shuffled_deck() -> Array[String]:
	return shuffled(deck)


func shuffled(cards: Array[String]) -> Array[String]:
	var pile: Array[String] = []
	for job in cards:
		pile.append(job)
	for i in range(pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pile[i]
		pile[i] = pile[j]
		pile[j] = tmp
	return pile


func work_seconds(jobs: Array) -> float:
	var total := 0.0
	for job in jobs:
		total += job_time(job) + Balance.TRAVEL_SAME_MAP
	return total


func finish(won_run: bool, title: String, reason: String) -> void:
	if ended:
		return
	ended = true
	won = won_run
	end_title = title
	end_reason = reason
	if not testing:
		get_tree().change_scene_to_file.call_deferred("res://scenes/end.tscn")
