extends Node

const ROOT := "res://sounds/"
const VOICES := 24
const MIN_GAP := 0.04
const STING_GAP := 0.6
const AMBIENCE_FADE := 1.6
const HEARD_MAX := 64

# --- Sound list ---
const SOUNDS := {
	"ui_click": {"n": 3, "pitch": 0.04},
	"ui_hover": {"n": 2, "pitch": 0.05},
	"tip": {},
	"card_draw": {"n": 3, "pitch": 0.05},
	"card_hover": {"n": 2, "pitch": 0.06},
	"card_pick": {"pitch": 0.05},
	"card_place": {"n": 3, "pitch": 0.04},
	"card_chain": {},
	"card_burn": {},
	"kratt_step": {"n": 4, "pitch": 0.07},
	"kratt_twitch": {"n": 3, "pitch": 0.08},
	"rampage": {"sting": true},
	"kratt_kills": {},
	"work_chop": {"n": 3, "pitch": 0.05},
	"work_mow": {"n": 3, "pitch": 0.05},
	"work_thresh": {"n": 3, "pitch": 0.05},
	"work_bake": {"n": 2, "pitch": 0.04},
	"work_mend": {"n": 3, "pitch": 0.04},
	"work_straws": {"n": 3, "pitch": 0.06},
	"work_water": {"n": 3, "pitch": 0.05},
	"work_feed": {"n": 2, "pitch": 0.05},
	"work_milk": {"n": 3, "pitch": 0.05},
	"forest_far": {},
	"coins": {"n": 3, "pitch": 0.03},
	"bread": {"n": 2, "pitch": 0.04},
	"job_done": {"n": 2, "pitch": 0.04},
	"bell_far": {},
	"pastor_steps": {},
	"pastor_leaves": {},
	"seen_sting": {"sting": true},
	"suspicion": {"n": 2, "after_sting": true},
	"relief": {},
	"salt": {"sting": true},
	"pages": {"pitch": 0.03},
	"torches": {},
	"dawn": {},
	"dusk_bell": {},
	"map_switch": {"n": 3, "pitch": 0.06},
	"disguise": {"pitch": 0.05},
	"thrown_off": {},
	"forge_rise": {},
	"forge_whirl": {},
	"forge_puff": {},
	"skull_lift": {},
	"skull_set": {},
	"blood_drop": {"n": 3},
	"ignite": {},
	"forge_drone": {},
	"charm": {},
	"cowbell": {},
	"overtime": {},
	"loaf_place": {"n": 3, "pitch": 0.06},
	"climb_creak": {"n": 3, "pitch": 0.08, "db": -3.0},
	"blaze": {},
	"fireball": {},
	"falling_star": {},
	"ghost_rungs": {},
	"iris_close": {},
	"start_game": {},
	"eye_ember": {"pitch": 0.05},
	"end_win": {},
	"end_lose": {"db": -2.0},
}
const LOOPS := ["amb_title", "amb_day", "amb_market", "amb_ladder", "fuse_loop", "dread", "heartbeat"]
const AMBIENCE := {
	"title": {"loop": "amb_title", "db": 0.0},
	"day": {"loop": "amb_day", "db": 0.0},
	"market": {"loop": "amb_market", "db": 0.0},
	"ladder": {"loop": "amb_ladder", "db": 0.0},
}

var heard: Array[String] = []
var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _sting_at := -10.0
var _ambience := ""
var _ambience_players: Array[AudioStreamPlayer] = []
var _active := 0
var _tweens := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % i
		voice.bus = &"Sfx"
		add_child(voice)
		_voices.append(voice)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.name = "Ambience%d" % i
		player.bus = &"Ambience"
		add_child(player)
		_ambience_players.append(player)
	get_tree().node_added.connect(_on_node_added)
	get_tree().set_auto_accept_quit(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func quit() -> void:
	for player in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await get_tree().create_timer(0.15, true).timeout
	get_tree().quit()


# --- Buses ---

func _make_buses() -> void:
	_bus("Sfx", "Master")
	var muffled := _bus("Muffled", "Sfx")
	if AudioServer.get_bus_effect_count(muffled) == 0:
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = 900.0
		AudioServer.add_bus_effect(muffled, low)
		AudioServer.set_bus_volume_db(muffled, -5.0)
	_bus("Ambience", "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)


func _bus(bus_name: String, send: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.bus_count = index + 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, send)
	return index


# --- Files ---

func paths(id: String) -> Array[String]:
	var list: Array[String] = []
	if LOOPS.has(id):
		list.append(ROOT + "loops/%s.ogg" % id)
		return list
	var count: int = SOUNDS[id].get("n", 1)
	if count == 1:
		list.append(ROOT + "sfx/%s.ogg" % id)
	else:
		for i in count:
			list.append(ROOT + "sfx/%s_%d.ogg" % [id, i + 1])
	return list


func stream(id: String, variant := -1) -> AudioStream:
	var list := paths(id)
	var path: String = list[variant if variant >= 0 and variant < list.size() else randi() % list.size()]
	if not _streams.has(path):
		var loaded: AudioStream = load(path)
		if LOOPS.has(id) and loaded is AudioStreamOggVorbis:
			loaded.loop = true
		_streams[path] = loaded
	return _streams[path]


# --- One-shots ---

func play(id: String, db := 0.0, muffled := false, variant := -1) -> AudioStreamPlayer:
	if not SOUNDS.has(id):
		push_warning("Unknown sound: " + id)
		return null
	heard.append(id)
	if heard.size() > HEARD_MAX:
		heard.remove_at(0)
	if Run.testing:
		return null
	var info: Dictionary = SOUNDS[id]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(id, -10.0)) < MIN_GAP:
		return null
	if info.get("after_sting", false) and now - _sting_at < STING_GAP:
		return null
	if info.get("sting", false):
		_sting_at = now
	_last[id] = now
	var voice := _free_voice()
	voice.stream = stream(id, variant)
	voice.volume_db = float(info.get("db", 0.0)) + db
	var spread: float = info.get("pitch", 0.0)
	voice.pitch_scale = 1.0 + randf_range(-spread, spread)
	voice.bus = &"Muffled" if muffled else &"Sfx"
	_kill_tween(voice)
	voice.play()
	return voice


func reward(coins: int, bread: int) -> void:
	if coins > 0:
		play("coins")
	if bread > 0:
		play("bread")
	if coins <= 0 and bread <= 0:
		play("job_done")


func stop(voice: AudioStreamPlayer, fade := 0.3) -> void:
	if voice == null or not voice.playing:
		return
	_fade(voice, -80.0, fade, true)


func _free_voice() -> AudioStreamPlayer:
	for i in VOICES:
		var voice := _voices[(_next + i) % VOICES]
		if not voice.playing:
			_next = (_next + i + 1) % VOICES
			return voice
	var oldest := _voices[_next]
	_next = (_next + 1) % VOICES
	return oldest


# --- Ambience ---

func ambience(id: String, fade := AMBIENCE_FADE) -> void:
	if id == _ambience:
		return
	_ambience = id
	if Run.testing:
		return
	var old := _ambience_players[_active]
	if old.playing:
		_fade(old, -80.0, fade, true)
	_active = 1 - _active
	if id == "" or not AMBIENCE.has(id):
		return
	var player := _ambience_players[_active]
	_kill_tween(player)
	player.stream = stream(AMBIENCE[id]["loop"])
	player.volume_db = -60.0
	player.play(randf() * player.stream.get_length() * 0.5)
	_fade(player, AMBIENCE[id]["db"], fade, false)


func ambience_now() -> String:
	return _ambience


# --- Loops that follow the game ---

func loop_player(parent: Node, id: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = id.to_pascal_case()
	player.bus = &"Sfx"
	player.stream = stream(id)
	player.volume_db = -80.0
	parent.add_child(player)
	return player


func glide(player: AudioStreamPlayer, to_db: float, delta: float, speed := 3.0) -> void:
	if player == null or Run.testing:
		return
	var goal := db_to_linear(to_db) if to_db > -79.0 else 0.0
	var now := db_to_linear(player.volume_db) if player.playing else 0.0
	now = lerpf(now, goal, 1.0 - exp(-delta * speed))
	if goal <= 0.0 and now < 0.002:
		if player.playing:
			player.stop()
		return
	if not player.playing:
		player.volume_db = -60.0
		player.play(randf() * player.stream.get_length())
	player.volume_db = linear_to_db(maxf(now, 0.0001))


# --- Fades ---

func _fade(player: AudioStreamPlayer, to_db: float, time: float, stop_after: bool) -> void:
	_kill_tween(player)
	var tween := create_tween()
	tween.tween_method(_set_gain.bind(player), db_to_linear(player.volume_db), db_to_linear(to_db), maxf(time, 0.01))
	if stop_after:
		tween.tween_callback(player.stop)
	_tweens[player] = tween


func _kill_tween(player: AudioStreamPlayer) -> void:
	if _tweens.has(player):
		var tween: Tween = _tweens[player]
		if tween != null and tween.is_valid():
			tween.kill()
		_tweens.erase(player)


func _set_gain(gain: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(maxf(gain, 0.0001))


# --- Buttons ---

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node is TextureButton and not node.has_meta("sfx"):
		node.set_meta("sfx", true)
		node.pressed.connect(play.bind("ui_click"))
		node.mouse_entered.connect(_on_button_hover.bind(node))


func _on_button_hover(button: BaseButton) -> void:
	if not button.disabled and button.is_visible_in_tree():
		play("ui_hover")
