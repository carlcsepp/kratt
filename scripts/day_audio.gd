extends Node

const Balance = preload("res://scripts/balance.gd")
const NO_BEAT := -1000000
const WORK := {
	"chop": ["work_chop", 1.0],
	"mow": ["work_mow", 1.0],
	"thresh": ["work_thresh", 1.0],
	"bake": ["work_bake", 0.5],
	"mend": ["work_mend", 1.0],
	"straws": ["work_straws", 1.0],
	"water": ["work_water", 0.5],
	"feed": ["work_feed", 0.5],
	"milk": ["work_milk", 2.0],
}

var day: Node = null
var fuse: AudioStreamPlayer
var heart: AudioStreamPlayer
var dread: AudioStreamPlayer
var _beat := NO_BEAT
var _beat_job := ""
var _twitch := 0.0


func _init() -> void:
	name = "DayAudio"


func _ready() -> void:
	day = get_parent()
	fuse = Sfx.loop_player(self, "fuse_loop")
	heart = Sfx.loop_player(self, "heartbeat")
	dread = Sfx.loop_player(self, "dread")


func _process(delta: float) -> void:
	if day == null:
		return
	var kratt: Control = day.kratt
	var live: bool = day.running
	var near: bool = kratt.is_visible_in_tree()
	var job := ""
	if live and kratt.working and not day.current.is_empty() and not Balance.SPOTS[day.current["spot"]]["far"]:
		job = day.current["job"]
	work_tick(job, kratt.work_phase(), near)
	var burning: bool = live and kratt.burning
	var heat := clampf(kratt.heat, 0.0, 1.0)
	fuse.bus = &"Sfx" if near else &"Muffled"
	fuse.pitch_scale = lerpf(0.92, 1.2, heat)
	Sfx.glide(fuse, lerpf(-20.0, 2.0, heat * heat) if burning else -80.0, delta, 6.0)
	var twitching: bool = burning and kratt.mode == "normal" and heat > 0.3
	twitch_tick(kratt.twitch() if twitching else 0.0, heat, near)
	var watched := Run.suspicion >= Balance.SUSPICION_LIMIT - 1
	Sfx.glide(heart, -6.0 if live and watched else -80.0, delta, 1.5)
	var dread_db := -80.0
	if live and day.visit_state == "coming":
		dread_db = -12.0
	elif live and day.visit_state == "here":
		dread_db = -3.0
	Sfx.glide(dread, dread_db, delta, 1.2)


func work_tick(job: String, phase: float, near: bool) -> void:
	if job == "" or not WORK.has(job):
		_beat = NO_BEAT
		_beat_job = ""
		return
	var beat := floori((phase - PI * 0.5) / TAU * float(WORK[job][1]))
	if job == _beat_job and beat != _beat and _beat != NO_BEAT:
		Sfx.play(WORK[job][0], 0.0 if near else -4.0, not near)
	_beat = beat
	_beat_job = job


func twitch_tick(amount: float, heat: float, near: bool) -> void:
	if amount > 0.5 and _twitch <= 0.5:
		Sfx.play("kratt_twitch", lerpf(-8.0, 0.0, heat), not near)
	_twitch = amount
