extends Node
## The tutorial on the day screen. The day creates it (day.start_tutorial) in one of two kinds:
## "day":    on day 1, a short tour of the screen before the first card (the clock waits for
##           the first card, so nothing runs meanwhile), then the player plays their first card,
##           then a few tips the first time things happen: the clock starts, the kratt learns a
##           job, the idle fuse burns.
## "pastor": tips for the pastor's first visit, when he comes up the road and when he asks for
##           an answer.
## It only reads the day and listens to its signals: the day plays on as normal underneath.

const Balance = preload("res://scripts/balance.gd")
const OverlayScene = preload("res://scenes/tutorial_overlay.tscn")

var day: Node
var overlay: CanvasLayer
var kind := ""
var stage := ""                 # "tour" -> "first_card" -> "tips" -> "done"
var tips_shown := {}            # tip id -> true
var queue: Array = []           # tips waiting until the one on screen closes
var hide_when := ""             # the tip on screen closes when this happens: "working", "arrived", "answered"


func start(day_node: Node, what: String) -> void:
	day = day_node
	kind = what
	overlay = OverlayScene.instantiate()
	add_child(overlay)
	overlay.skip_pressed.connect(_on_skip)
	overlay.tour_finished.connect(_on_tour_finished)
	day.card_played.connect(_on_card_played)
	day.job_finished.connect(_on_job_finished)
	day.visit_warning.connect(_on_visit_warning)
	day.pastor_arrived.connect(_on_pastor_arrived)
	day.pastor_answered.connect(_on_pastor_answered)
	if kind == "day":
		stage = "tour"
		day.banner.visible = false
		overlay.start_tour(tour_steps())
	else:
		stage = "tips"


## The card the tour points at: a barn job if there is one (the barn is on screen), never a theft.
func example_card() -> Node:
	var fallback: Node = null
	for card in day.hand_box.get_children():
		if card.is_queued_for_deletion() or card.job == "steal":
			continue
		var spot: String = Balance.JOBS[card.job]["spot"]
		if Balance.SPOTS[spot]["map"] == "barn":
			return card
		if fallback == null:
			fallback = card
	if fallback == null and day.hand_box.get_child_count() > 0:
		fallback = day.hand_box.get_child(0)
	return fallback


func tour_steps() -> Array:
	var card := example_card()
	var spot_id: String = Balance.JOBS[card.job]["spot"]
	var spot: Control = day.spots[spot_id]
	var map_id: String = Balance.SPOTS[spot_id]["map"]
	var job_title: String = Balance.JOBS[card.job]["title"]
	var spot_name: String = Balance.SPOTS[spot_id]["name"]
	var kratt_panel: Control = day.get_node("Bottom/KrattPanel")
	return [
		{"targets": [day.kratt], "enter": Callable(day, "show_map").bind("barn"),
			"text": "This is your kratt, a farmhand of sticks and straw that you brought to life. It does any job you give it, but it must never run out of work: an idle kratt turns on its master."},
		{"targets": [day.hand_box],
			"text": "These are your task cards. Each one is a job for the kratt: what it is, where it's done and what it pays. Play a card and you draw a new one. The deck never runs out."},
		{"targets": [[card.time_label, card.skill_label]],
			"text": "The time shows how long the job takes. Every time the kratt does a job, it gets 15%% faster at it (never quicker than %.1f s) and its skill goes up. A faster kratt runs out of work sooner!" % Balance.MIN_JOB_TIME},
		{"targets": [spot, [day.barn_tab, day.farm_tab]], "enter": Callable(day, "show_map").bind(map_id),
			"text": "Drag a card onto the work spot it names: %s goes to the %s. The work spots are on two screens, the barn and the farmstead. Switch with these tabs or by clicking the barn door. While dragging a card, hover a tab." % [job_title, spot_name]},
		{"targets": [kratt_panel],
			"text": "The kratt holds up to 3 orders and works through them on its own. When it has nothing to do, its idle fuse burns, and when the fuse runs out, the kratt goes on a rampage. Today the fuse lasts %d s. It gets shorter every day." % roundi(Run.fuse_today())},
		{"targets": [[day.day_label, day.clock_label], day.timeline],
			"text": "The day lasts 2 minutes, and the clock only starts with your first card. Visitors show up on this timeline. Today is quiet, but from tomorrow the pastor comes by. Hold Shift to speed up the day."},
		{"targets": [[day.coins_label, day.bread_label, day.suspicion_label, day.rampage_label]], "next": "Got it",
			"text": "Coins pay the rent every evening (%d tonight). Bread is for the pastor and for the last night. Suspicion grows when the village notices the kratt: at %d they come with torches. The kratt's third rampage kills you." % [Run.rent_today(), Balance.SUSPICION_LIMIT]},
	]


func _on_tour_finished(skipped: bool) -> void:
	if skipped or kind != "day":
		return
	stage = "first_card"
	var card := example_card()
	var spot_id: String = Balance.JOBS[card.job]["spot"]
	day.show_map(Balance.SPOTS[spot_id]["map"])
	overlay.show_step([card, day.spots[spot_id]],
		"Your turn: drag %s onto the %s. The kratt will walk over and get to work." % [
			Balance.JOBS[card.job]["title"], Balance.SPOTS[spot_id]["name"]],
		{"blocking": false, "next": "", "dim": 0.35, "id": "first_card"})


func _on_skip() -> void:
	Run.set_tutorials_on(false)
	stage = "done"
	queue.clear()


func _on_card_played(_job: String) -> void:
	if stage != "first_card":
		return
	stage = "tips"
	Run.mark_tutorial_seen("day")
	overlay.hide_step()
	tip("clock", [[day.day_label, day.clock_label], day.timeline],
		"The clock is running: 2 minutes until evening. Keep the orders coming, and hold Shift to speed up when you're waiting.", 8.0)


func _on_job_finished(job: String) -> void:
	if kind != "day" or stage != "tips":
		return
	var targets: Array = []
	for card in day.hand_box.get_children():
		if card.job == job and not card.is_queued_for_deletion() and targets.size() < 3:
			targets.append(card.time_label)
	if targets.is_empty():
		targets = [day.hand_box]
	tip("learned", targets,
		"Job done, and the kratt learned it: %s is 15%% faster now (%.1f s). Watch the times on your cards drop as it learns." % [
			Balance.JOBS[job]["title"], Run.job_time(job)], 8.0)


func _on_visit_warning(number: int) -> void:
	if kind != "pastor" or number != 1:
		return
	tip("coming", [day.timeline, day.disguise_button],
		"The pastor is coming up the road! Hide the kratt before he arrives: give it a far job in the forest, or press Disguise as scarecrow. He keeps watching until he leaves.",
		-1.0, "arrived")


func _on_pastor_arrived() -> void:
	if kind != "pastor" or tips_shown.has("answer"):
		return
	if hide_when == "arrived":
		overlay.hide_step()
	Run.mark_tutorial_seen("pastor")
	tip("answer", [day.get_node("Dialogue/Options"), day.patience_bar],
		"Answer him before his patience runs out. Bread sends him off quickly. The sermon keeps him talking for a long time (keep the kratt hidden!), but lowers suspicion if he saw nothing. The excuse is quick but raises suspicion.",
		Balance.VISIT_PATIENCE, "answered")


func _on_pastor_answered() -> void:
	if hide_when == "answered":
		overlay.hide_step()
	if kind == "pastor":
		stage = "done"


## Shows a tip once: right away, or after the tip already on screen closes.
func tip(id: String, targets: Array, text: String, seconds: float, until := "") -> void:
	if stage == "done" or tips_shown.has(id):
		return
	tips_shown[id] = true
	queue.append({"id": id, "targets": targets, "text": text, "seconds": seconds, "until": until})
	if not overlay.is_showing():
		_show_next_tip()


func _show_next_tip() -> void:
	if queue.is_empty():
		return
	var next: Dictionary = queue.pop_front()
	hide_when = next["until"]
	overlay.show_step(next["targets"], next["text"], {"blocking": false, "next": "OK", "skip": false,
		"seconds": next["seconds"], "id": next["id"]})


func _process(_delta: float) -> void:
	if day == null or stage == "done" or stage == "tour":
		return
	if not day.running:
		overlay.hide_step()
		queue.clear()
		stage = "done"
		return
	# the first time the fuse really burns on day 1
	if kind == "day" and stage == "tips" and day.day_started and not day.is_working() \
			and day.fuse < Run.fuse_today() - 0.5:
		tip("fuse", [[day.get_node("Bottom/KrattPanel/FuseTitle"), day.fuse_bar, day.fuse_label]],
			"Nothing to do, so the kratt's idle fuse is burning! Give it more orders before the fuse runs out.",
			10.0, "working")
	if overlay.is_showing() and hide_when == "working" and day.is_working():
		overlay.hide_step()
	if not overlay.is_showing():
		hide_when = ""
		_show_next_tip()
