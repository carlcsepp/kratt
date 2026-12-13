extends Node
## The tutorial on the day screen. Day 1 opens with the kratt, the two ways to lose it (rampages
## and suspicion, the burst and the eye in the top bar) and one card to play. After that it explains
## each thing when it first matters: a short tip comes up the first time something happens: the
## clock starts, the kratt's orders are full, it learns a job, its fuse burns, a rampage,
## suspicion, mown rye, bread, the first day with the cows, the pastor coming and waiting for an answer.
## The game is paused while a tip is on screen (tutorial_overlay.gd does that) and goes on when
## the player presses OK. Only "drag this card there" lets the game run, so the card can be played.
## Every tip is shown once and remembered between runs (Run.tutorials_seen), so one that never
## came up keeps waiting for its moment. The day creates this node (day.start_tutorial); it only
## reads the day and listens to its signals.

const Balance = preload("res://scripts/balance.gd")
const OverlayScene = preload("res://scenes/tutorial_overlay.tscn")

## The tips, besides the "intro" that opens day 1.
const TIPS := ["clock", "queue", "learned", "fuse", "rampage", "suspicion", "rye", "bread", "cows", "pastor_coming", "pastor_answer"]
const TIP_DIM := 0.5            # how dark the game gets around a tip

var day: Node
var overlay: CanvasLayer
var stage := ""                 # "intro" -> "first_card" -> "tips"; "done" when skipped or the day is over
var queue: Array = []           # tips waiting for the one on screen to close: {"id", "targets", "text", "still"}


## True if the day should start the tutorial: some part of it hasn't been seen yet.
static func wanted() -> bool:
	if Run.day == 1 and Run.tutorial_wanted("intro"):
		return true
	for id in TIPS:
		if Run.tutorial_wanted(id):
			return true
	return false


func start(day_node: Node) -> void:
	day = day_node
	overlay = OverlayScene.instantiate()
	add_child(overlay)
	overlay.skip_pressed.connect(_on_skip)
	overlay.tour_finished.connect(_on_intro_finished)
	overlay.next_pressed.connect(_show_next_tip)
	day.card_played.connect(_on_card_played)
	day.job_finished.connect(_on_job_finished)
	day.rampaged.connect(_on_rampage)
	day.suspicion_raised.connect(_on_suspicion)
	day.visit_warning.connect(_on_visit_warning)
	day.pastor_arrived.connect(_on_pastor_arrived)
	if Run.day == 1 and not Run.is_tutorial_seen("intro"):
		stage = "intro"
		day.banner.visible = false
		overlay.start_tour([
			{"targets": [day.kratt], "enter": Callable(day, "show_map").bind("barn"),
				"text": "This is your kratt, a farmhand of sticks and straw. It does any job you give it."},
			{"targets": [day.rampage_label, [day.get_node("Bottom/KrattPanel/FuseTitle"), day.fuse_bar, day.fuse_label]],
				"text": "Keep it busy. With no work its fuse burns down, then it rampages and smashes things. The burst counts rampages. The third one kills you."},
			{"targets": [day.suspicion_label],
				"text": "The eye is the village's suspicion. Thefts, rampages and the pastor seeing the kratt raise it. At %d, they come with torches." % Balance.SUSPICION_LIMIT},
		])
	else:
		stage = "tips"
		_cows_tip()


## The first day the cows are in their pen: what they are for. The day opens in the barn, so the
## tip goes out to the farmstead first, where the pen is.
func _cows_tip() -> void:
	if Run.cows:
		tip("cows", [day.spots["cow_pen"], day.get_node("Bottom/DeckPanel/Cows")],
			"Your cows. Feed them today and tomorrow you get one Milk the Cows card: %d coins." % Balance.JOBS["milk"]["coins"],
			Callable(), Callable(day, "show_map").bind("farm"))


## The card the intro asks for: a barn job if there is one (the barn is on screen), never a theft.
## It looks from left to right along the fan, which stays put when a card is drawn on top.
func example_card() -> Node:
	var fallback: Node = null
	var cards: Array = day.hand_box.cards()
	for card in cards:
		if card.is_queued_for_deletion() or card.job == "steal":
			continue
		var spot: String = Balance.JOBS[card.job]["spot"]
		if Balance.SPOTS[spot]["map"] == "barn":
			return card
		if fallback == null:
			fallback = card
	if fallback == null and not cards.is_empty():
		fallback = cards[0]
	return fallback


func _on_intro_finished(skipped: bool) -> void:
	if skipped or stage != "intro":
		return
	stage = "first_card"
	var card := example_card()
	var spot_id: String = Balance.JOBS[card.job]["spot"]
	day.show_map(Balance.SPOTS[spot_id]["map"])
	day.hand_box.feature(card)   # on top of its neighbours in the fan, so it is all lit up
	overlay.show_step([card, day.spots[spot_id]],
		"Task cards are jobs for the kratt. Drag %s onto the %s." % [
			Balance.JOBS[card.job]["title"], Balance.SPOTS[spot_id]["name"].to_lower()],
		{"blocking": false, "next": "", "dim": 0.35, "id": "first_card"})


func _on_skip() -> void:
	Run.set_tutorials_on(false)
	stage = "done"
	queue.clear()
	day.hand_box.feature(null)


func _on_card_played(_job: String) -> void:
	if stage == "first_card":
		stage = "tips"
		Run.mark_tutorial_seen("intro")
		overlay.hide_step()
		day.hand_box.feature(null)
	if day.played.size() == 1:
		tip("clock", [[day.day_label, day.clock_label], day.coins_label],
			"The clock is running. By evening you need %d coins for the rent." % Run.rent_today())
	if day.order_count() >= Balance.QUEUE_MAX:
		tip("queue", [day.get_node("Bottom/KrattPanel/Slots")],
			"The kratt holds %d orders at most. Hold Shift to speed up while it works." % Balance.QUEUE_MAX)


func _on_job_finished(job: String) -> void:
	var targets: Array = []
	for card in day.hand_box.get_children():
		if card.job == job and not card.is_queued_for_deletion() and targets.size() < 3:
			targets.append(card.time_label)
	if targets.is_empty():
		targets = [day.hand_box]
	tip("learned", targets,
		"Job done. The kratt has learned it: next time it's faster, so it runs out of work sooner.")
	if job == Balance.BREAD_CHAIN[0] and day.rye_step == 1:
		tip("rye", [day.get_node("Bottom/DeckPanel/Rye")],
			"The rye is mown, so here's a Thresh Rye card. Thresh it and a Bake Bread card comes next. No new Mow Rye until that bread is baked.")
	if Balance.JOBS[job]["bread"] > 0:
		tip("bread", [day.bread_label],
			"Fresh bread. Save it up: on the last night you need %d loaves for the bread ladder." % Run.ladder_bread())


func _on_rampage(spot_id: String) -> void:
	var text := "Rampage! The third one kills you."
	var targets: Array = [day.rampage_label]
	if spot_id != "":
		text = "Rampage! The kratt smashed the %s next to it: its cards are gone until tomorrow. The third rampage kills you." % Balance.SPOTS[spot_id]["name"].to_lower()
		targets.append(day.spots[spot_id])
	tip("rampage", targets, text)


func _on_suspicion(_amount: int) -> void:
	tip("suspicion", [day.suspicion_label],
		"Suspicion went up. At %d, the village comes for you with torches." % Balance.SUSPICION_LIMIT)


func _on_visit_warning(_number: int) -> void:
	tip("pastor_coming", [day.timeline, day.disguise_button],
		"The pastor is coming! Hide the kratt before he gets here: give it a far job in the forest, or disguise it.")


func _on_pastor_arrived() -> void:
	tip("pastor_answer", [day.dialogue],
		"Answer him before his patience runs out. He watches until he leaves, so keep the kratt out of sight.")


## Queues a tip that hasn't been seen yet. It shows right away, or when the one on screen closes.
## `still` (optional) says whether it is still true by then; if not, it waits for the next time.
## `enter` (optional) runs just before it shows, e.g. to go to the screen its targets are on.
func tip(id: String, targets: Array, text: String, still := Callable(), enter := Callable()) -> void:
	if stage != "tips" or Run.is_tutorial_seen(id):
		return
	for waiting in queue:
		if waiting["id"] == id:
			return
	queue.append({"id": id, "targets": targets, "text": text, "still": still, "enter": enter})
	_show_next_tip()


func _show_next_tip() -> void:
	if stage != "tips" or overlay.is_showing() or not day.running:
		return
	if get_viewport().gui_is_dragging():
		return   # not in the middle of a drag: _process tries again once the card is dropped
	while not queue.is_empty():
		var next: Dictionary = queue.pop_front()
		var still: Callable = next["still"]
		if still.is_valid() and not still.call():
			continue
		Run.mark_tutorial_seen(next["id"])
		var enter: Callable = next["enter"]
		if enter.is_valid():
			enter.call()
		overlay.show_step(next["targets"], next["text"], {"next": "OK", "dim": TIP_DIM, "id": next["id"]})
		return


func _process(_delta: float) -> void:
	if day == null or stage == "done":
		return
	if not day.running:
		# evening, or the run is over: nothing more to explain today
		stage = "done"
		queue.clear()
		overlay.hide_step()
		return
	if stage != "tips":
		return
	# the first time the fuse really burns
	if day.day_started and not day.is_working() and day.fuse < Run.fuse_today() - 0.5:
		tip("fuse", [[day.get_node("Bottom/KrattPanel/FuseTitle"), day.fuse_bar, day.fuse_label]],
			"The kratt isn't working, so its idle fuse is burning. If it burns out, the kratt goes on a rampage!",
			func() -> bool: return not day.is_working())
	_show_next_tip()
