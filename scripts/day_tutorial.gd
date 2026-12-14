extends Node

const Balance = preload("res://scripts/balance.gd")
const OverlayScene = preload("res://scenes/tutorial_overlay.tscn")

const TIPS := ["clock", "queue", "learned", "fuse", "rampage", "suspicion", "rye", "bread", "cows", "pastor_coming", "pastor_answer"]
const TIP_DIM := 0.5

var day: Node
var overlay: CanvasLayer
var stage := ""
var queue: Array = []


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


func _cows_tip() -> void:
	if Run.cows:
		tip("cows", [day.spots["cow_pen"], day.get_node("Bottom/DeckPanel/Cows")],
			"Your cows. Feed them today and tomorrow you get one Milk the Cows card: %d coins." % Balance.JOBS["milk"]["coins"],
			Callable(), Callable(day, "show_map").bind("farm"))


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
	day.hand_box.feature(card)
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
			"The clock is running. Save up %d coins for the manor lord by the evening of day %d." % [Run.coin_quota(), Balance.DAYS])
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
			"The rye has been harvested, so here's a Thresh Rye card. Thresh it and you can Bake Bread next. No new Mow Rye cards until the bread is baked.")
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
		return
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
		stage = "done"
		queue.clear()
		overlay.hide_step()
		return
	if stage != "tips":
		return
	if day.day_started and not day.is_working() and day.fuse < Run.fuse_today() - 0.5:
		tip("fuse", [[day.get_node("Bottom/KrattPanel/FuseTitle"), day.fuse_bar, day.fuse_label]],
			"The kratt isn't working, so its idle fuse is burning. If it burns out, the kratt goes on a rampage!",
			func() -> bool: return not day.is_working())
	_show_next_tip()
