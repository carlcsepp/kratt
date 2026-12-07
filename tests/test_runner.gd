extends Node
## Automated checks of the gameplay loop. Runs without a window:
##   godot --headless --path . res://tests/test_runner.tscn
## Prints "ok"/"FAIL" per check and exits with code 1 if anything failed.

const Balance = preload("res://scripts/balance.gd")
const CardScene = preload("res://scenes/card.tscn")

var checks := 0
var failures := 0


func _ready() -> void:
	Run.testing = true
	await get_tree().process_frame
	await test_cards_and_queue()
	await test_drag_and_drop_hooks()
	await test_learning()
	await test_fuse_and_rampages()
	await test_visit_seen()
	await test_disguise()
	await test_far_job_and_answers()
	await test_evening_and_rent()
	await test_market()
	await test_ladder()
	await test_other_scenes()
	await test_five_days()
	await test_fast_forward()
	await test_map_art()
	await test_tutorial()
	print("\n%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("  ok    ", what)
	else:
		failures += 1
		printerr("  FAIL  ", what)


## A fresh run on the given day: day 2 unless asked, since day 1 is the quiet tutorial day.
func new_day(seed_value: int, day_number := 2) -> Node:
	Run.new_run(seed_value)
	Run.day = day_number
	var day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	return day


func done(node: Node) -> void:
	node.queue_free()
	await get_tree().process_frame


func run_for(day: Node, seconds: float, busy := false) -> void:
	var t := 0.0
	while t < seconds and day.running:
		if busy:
			keep_busy(day)
		day.step(0.05)
		t += 0.05


## Plays any card that fits while the kratt has room for more orders (but no thefts).
func keep_busy(day: Node) -> void:
	for card in day.hand_box.get_children():
		if day.order_count() >= Balance.QUEUE_MAX:
			return
		if card.is_queued_for_deletion() or card.job == "steal":
			continue
		day.play_card(card, day.spots[Balance.JOBS[card.job]["spot"]])


## A card of the given job from the hand, or a new one put into the hand.
func card_for(day: Node, job: String):
	for card in day.hand_box.get_children():
		if card.job == job and not card.is_queued_for_deletion():
			return card
	var card = CardScene.instantiate()
	card.setup(job)
	day.hand_box.add_child(card)
	return card


func test_cards_and_queue() -> void:
	print("cards and the order queue")
	var day := new_day(1)
	check(day.hand_box.get_child_count() == Balance.HAND_SIZE, "the hand starts with %d cards" % Balance.HAND_SIZE)
	check(day.draw_pile.size() == Balance.START_DECK.size() - Balance.HAND_SIZE, "the rest of the deck is the draw pile")
	var card = card_for(day, "thresh")
	check(not day.play_card(card, day.spots["oven"]), "a card can't go on the wrong spot")
	check(day.play_card(card, day.spots["threshing_floor"]), "a card goes on the spot it names")
	check(day.orders.size() == 1, "playing a card adds an order")
	check(day.hand_box.get_child_count() == Balance.HAND_SIZE, "a new card is drawn into the hand")
	day.play_card(card_for(day, "mend"), day.spots["workbench"])
	day.play_card(card_for(day, "bake"), day.spots["oven"])
	check(day.order_count() == 3, "three orders fit in the queue")
	check(not day.play_card(card_for(day, "chop"), day.spots["woodpile"]), "a fourth order is refused")
	# the deck is endless: keep playing cards long after the draw pile first runs out
	var plays := Run.deck.size() * 3
	var played_ok := 0
	for i in plays:
		day.orders.clear()
		var next = day.hand_box.get_child(0)
		if day.play_card(next, day.spots[Balance.JOBS[next.job]["spot"]]):
			played_ok += 1
	check(played_ok == plays and day.hand_box.get_child_count() == Balance.HAND_SIZE,
		"the cards never run out (%d plays, the hand is still full)" % plays)
	await done(day)


func test_drag_and_drop_hooks() -> void:
	print("drag and drop")
	var day := new_day(11)
	var card = card_for(day, "water")
	var data := {"type": "card", "card": card, "job": "water"}
	check(not day.spots["oven"]._can_drop_data(Vector2.ZERO, data), "the oven refuses a Fetch Water card")
	check(day.spots["well"]._can_drop_data(Vector2.ZERO, data), "the well accepts it")
	day.spots["well"]._drop_data(Vector2.ZERO, data)
	check(day.order_count() == 1 and day.orders[0]["job"] == "water", "dropping the card gives the order")
	day.farm_tab._can_drop_data(Vector2.ZERO, data)
	check(day.shown_map == "farm" and day.farm_map.visible, "hovering a tab while dragging switches the screen")
	await done(day)


func test_learning() -> void:
	print("work, rewards and learning")
	var day := new_day(2)
	var coins_before: int = Run.coins
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.JOBS["thresh"]["time"] + 0.5)
	check(Run.coins == coins_before + Balance.JOBS["thresh"]["coins"], "a finished job pays its coins")
	check(Run.skill["thresh"] == 1, "the kratt learned the job")
	check(is_equal_approx(Run.job_time("thresh"), Balance.JOBS["thresh"]["time"] * Balance.LEARN_FACTOR), "the job is now 15% faster")
	check(day.current.is_empty() and day.orders.is_empty(), "the queue is empty again")
	var bread_before: int = Run.bread
	day.play_card(card_for(day, "bake"), day.spots["oven"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.JOBS["bake"]["time"] + 0.5)
	check(Run.bread == bread_before + Balance.JOBS["bake"]["bread"], "baking gives bread")
	await done(day)


func test_fuse_and_rampages() -> void:
	print("idle fuse and rampages")
	var day := new_day(3)
	run_for(day, Run.fuse_today() + 2.0)
	check(Run.rampages == 0 and is_equal_approx(day.fuse, Run.fuse_today()) and not day.kratt.burning,
		"the fuse waits for the day's first order")
	check(day.elapsed == 0.0, "so does the day clock")
	day.play_card(card_for(day, "straws"), day.spots["hay_pile"])
	run_for(day, 1.0)
	check(is_equal_approx(day.elapsed, 1.0), "the clock starts with the first card")
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.JOBS["straws"]["time"] - 0.8)
	check(day.current.is_empty() and Run.skill["straws"] == 1, "the first job is done")
	run_for(day, Run.fuse_today() - 1.0)
	check(Run.rampages == 0 and day.fuse < 1.5 and day.kratt.burning, "after that the fuse burns while the kratt is idle")
	run_for(day, 1.5)
	check(Run.rampages == 1, "a rampage when the fuse runs out")
	var target := ""
	for id in day.spots:
		if day.spots[id].smashed:
			target = id
	check(target != "", "the rampage smashed a work spot")
	check(Run.suspicion >= 1, "the rampage raised suspicion")
	for job in Balance.JOBS:
		if Balance.JOBS[job]["spot"] == target:
			check(not day.play_card(card_for(day, job), day.spots[target]), "no orders on a smashed spot")
			break
	run_for(day, Run.fuse_today() * 2.0 + 1.0)
	check(Run.rampages == Balance.RAMPAGE_LIMIT and Run.ended and not Run.won, "the third rampage ends the run")
	await done(day)


func test_visit_seen() -> void:
	print("the pastor sees the kratt")
	var day := new_day(4)
	day.visit_time = 6.0
	run_for(day, 20.0)
	check(day.visit_state != "here" and not day.pastor.visible and day.elapsed == 0.0,
		"the pastor's visit waits for the day's first card too")
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, 5.0)
	check(day.visit_state == "coming", "a warning before the pastor arrives")
	var before: int = Run.suspicion
	run_for(day, 1.2)
	check(day.visit_state == "here" and day.pastor.visible, "the pastor arrives on time")
	check(Run.suspicion == before + Balance.SEEN_SUSPICION, "he sees the kratt working in the barn: suspicion +%d" % Balance.SEEN_SUSPICION)
	check(not day.hand_box.visible and day.dialogue.visible, "the cards are put away during the talk")
	check(not day.play_card(card_for(day, "mend"), day.spots["workbench"]), "no cards can be played while he is here")
	var bread: int = Run.bread
	day.choose_option(0)
	check(Run.bread == bread - 1, "bribing him costs a loaf")
	run_for(day, Balance.BRIBE_LEAVE + 0.2)
	check(day.visit_state == "gone" and not day.pastor.visible and day.hand_box.visible, "he leaves after the bribe")
	await done(day)


func test_disguise() -> void:
	print("the scarecrow disguise")
	var day := new_day(5)
	day.visit_time = 8.0
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, 4.5)
	var work_before: float = day.current["work_t"]
	day.toggle_disguise()
	check(day.disguised and day.kratt.mode == "scarecrow", "the kratt can be disguised as a scarecrow")
	var fuse_before: float = day.fuse
	run_for(day, 2.0)
	check(is_equal_approx(day.current["work_t"], work_before), "a disguised kratt doesn't work")
	check(day.fuse < fuse_before, "its fuse burns while it is disguised")
	check(day.kratt_map == "farm", "it stands in the field on the farmstead")
	var before: int = Run.suspicion
	run_for(day, 2.0)
	check(day.visit_state == "here" and Run.suspicion == before, "the pastor doesn't notice the scarecrow")
	day.toggle_disguise()
	check(day.disguised, "it can't climb down while the pastor watches")
	day.choose_option(0)
	run_for(day, Balance.BRIBE_LEAVE + 0.2)
	day.toggle_disguise()
	check(not day.disguised and day.visit_state == "gone", "back to work after he left")
	run_for(day, 10.0)
	check(Run.skill["thresh"] == 1 and Run.rampages == 0, "it finished the job it was doing before")
	await done(day)


func test_far_job_and_answers() -> void:
	print("far jobs and the other answers")
	var day := new_day(6)
	day.visit_time = 6.0
	day.play_card(card_for(day, "forest_wood"), day.spots["forest"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + 0.3)
	check(not day.kratt.visible and day.kratt_hidden(), "the kratt is out of sight on a far job")
	var before: int = Run.suspicion
	run_for(day, 6.0 - Balance.TRAVEL_OTHER_MAP)
	check(day.visit_state == "here" and Run.suspicion == before, "the pastor can't see a kratt that is far away")
	day.choose_option(2)
	check(Run.suspicion == before + 1, "a bad excuse raises suspicion")
	run_for(day, Balance.EXCUSE_LEAVE + 0.2)
	check(day.visit_state == "gone", "he leaves quickly after the excuse")
	await done(day)

	day = new_day(12)
	Run.suspicion = 2
	day.visit_time = 4.0
	day.play_card(card_for(day, "steal"), day.spots["forest"])
	run_for(day, 4.2)
	day.choose_option(1)
	check(Run.suspicion == 1, "talking about the sermon lowers suspicion")
	run_for(day, Balance.SERMON_LEAVE + 0.2)
	check(day.visit_state == "gone", "he leaves after the long talk")
	run_for(day, 6.0)
	check(Run.suspicion == 2 and Run.coins >= Balance.JOBS["steal"]["coins"], "a theft pays well but raises suspicion")
	await done(day)

	day = new_day(13)
	day.visit_time = 3.0
	day.play_card(card_for(day, "steal"), day.spots["forest"])
	before = Run.suspicion
	run_for(day, 3.2 + Balance.VISIT_PATIENCE + 0.3)
	check(day.visit_state == "gone" and Run.suspicion == before + 1, "ignoring the pastor costs suspicion")
	await done(day)

	# he keeps watching: a far job that ends while he's still here gives the kratt away
	day = new_day(14)
	Run.suspicion = 1
	Run.skill["forest_wood"] = 6
	day.visit_time = 3.0
	day.play_card(card_for(day, "forest_wood"), day.spots["forest"])
	run_for(day, 3.2)
	day.choose_option(1)
	check(Run.suspicion == 0, "the sermon lowers suspicion when he saw nothing")
	run_for(day, Run.job_time("forest_wood"))
	check(day.visit_state == "here" and day.seen_this_visit and Run.suspicion == Balance.SEEN_SUSPICION,
		"he keeps watching: the kratt coming back from the forest is seen")
	await done(day)

	# once he has seen it, talking doesn't help, and a suspicious pastor comes back
	day = new_day(15)
	Run.suspicion = 1
	day.visit_time = 3.0
	day.play_card(card_for(day, "bake"), day.spots["oven"])
	run_for(day, 3.2)
	day.choose_option(1)
	check(Run.suspicion == 1 + Balance.SEEN_SUSPICION, "the sermon doesn't help once he has seen the kratt")
	run_for(day, Balance.SERMON_LEAVE + 0.5)
	check(Run.suspicion >= Balance.SUSPICION_WATCHFUL and day.visit_number == 2 and day.visit_state == "none"
		and day.visit_time > day.elapsed, "at suspicion %d he comes back for a second look" % Balance.SUSPICION_WATCHFUL)
	await done(day)


func test_evening_and_rent() -> void:
	print("evening and rent")
	var day := new_day(7)
	day.visit_time = 9999.0
	run_for(day, Balance.DAY_LENGTH - 0.2, true)
	check(day.running, "a busy kratt makes it to the evening")
	day.orders.clear()
	day.current = {}
	Run.coins = Run.rent_today() + 5
	Run.suspicion = 2
	day.day_suspicion = 0
	run_for(day, 0.5)
	check(not day.running and day.evening_panel.visible, "the day ends in the evening")
	check(Run.coins == 5, "the rent is paid in the evening")
	check(Run.suspicion == 2 - Balance.SUSPICION_DECAY, "after a quiet day the village forgets some suspicion")
	await done(day)

	day = new_day(16)
	day.visit_time = 9999.0
	Run.coins = 999
	Run.suspicion = 1
	day.add_suspicion(1, "")
	day.day_started = true
	day.elapsed = Balance.DAY_LENGTH - 0.01
	run_for(day, 0.1)
	check(not day.running and Run.suspicion == 2, "after a day with new suspicion nothing is forgotten")
	await done(day)

	day = new_day(10)
	day.visit_time = 9999.0
	Run.day = Balance.DAYS
	Run.coins = 999
	Run.suspicion = 2
	day.day_started = true
	day.elapsed = Balance.DAY_LENGTH - 0.01
	run_for(day, 0.1)
	check(not day.running and Run.suspicion == 2, "suspicion doesn't fade before the ladder night")
	await done(day)

	day = new_day(8)
	Run.coins = 0
	day.day_started = true
	day.elapsed = Balance.DAY_LENGTH - 0.01
	run_for(day, 0.1)
	check(Run.ended and not Run.won and Run.end_title == "Thrown off the farm", "no rent money ends the run")
	await done(day)


func test_market() -> void:
	print("night market")
	Run.new_run(9)
	Run.coins = 30
	var market = load("res://scenes/market.tscn").instantiate()
	add_child(market)
	await get_tree().process_frame
	var deck_before: int = Run.deck.size()
	var job: String = market.offers[0]["job"]
	market.buy_card(0)
	check(Run.deck.size() == deck_before + 1 and Run.coins == 30 - Balance.JOBS[job]["price"], "buying a card adds it to the deck")
	market.buy_card(0)
	check(Run.deck.size() == deck_before + 1, "each offer can only be bought once")
	var coins: int = Run.coins
	Run.skill["straws"] = 4
	market.forget_job("straws", false)
	check(Run.skill["straws"] == 3 and Run.coins == coins - Balance.FORGET_LEVEL_PRICE,
		"the kratt can forget one level of a job for a price")
	market.forget_job("straws", true)
	check(Run.skill["straws"] == 0 and is_equal_approx(Run.job_time("straws"), Balance.JOBS["straws"]["time"])
		and Run.coins == coins - Balance.FORGET_LEVEL_PRICE - Balance.FORGET_ALL_PRICE,
		"or forget it completely, back to the base time")
	coins = Run.coins
	market.forget_job("straws", false)
	market.forget_job("straws", true)
	check(Run.skill["straws"] == 0 and Run.coins == coins, "a job it hasn't learned can't be forgotten")
	if market.charm_offers.size() > 0:
		var id: String = market.charm_offers[0]["id"]
		if id == "temporary":
			Run.suspicion = 1
		market.buy_charm(0)
		check(Run.has_charm(id) or id == "temporary", "a charm can be bought")
	# the Temporary charm lowers suspicion once and isn't kept
	Run.coins = 30
	Run.suspicion = 3
	market.charm_offers = [{"id": "temporary", "sold": false}]
	market.buy_charm(0)
	check(Run.suspicion == 3 - Balance.TEMPORARY_SUSPICION and not Run.has_charm("temporary")
		and Run.coins == 30 - Balance.CHARM_PRICE, "the Temporary charm lowers suspicion and is used up")
	Run.suspicion = 0
	market.charm_offers = [{"id": "temporary", "sold": false}]
	market.buy_charm(0)
	check(Run.coins == 30 - Balance.CHARM_PRICE, "it can't be bought with no suspicion to lower")
	await done(market)


func test_ladder() -> void:
	print("ladder night")
	for enough in [true, false]:
		Run.new_run(10)
		Run.bread = Run.ladder_bread() if enough else Run.ladder_bread() - 3
		var night = load("res://scenes/ladder_night.tscn").instantiate()
		add_child(night)
		await get_tree().process_frame
		night.stage.set_process(false)
		night.set_process(false)
		night.order_ladder()
		for i in 200:
			night.stage.step(0.05)
		night._process(0.0)
		check(night.continue_button.visible, "the ladder night plays out (enough bread: %s)" % enough)
		night._on_continue()
		check(Run.ended and Run.won == enough, "enough bread wins, too little loses (enough bread: %s)" % enough)
		await done(night)


func test_other_scenes() -> void:
	print("other scenes")
	for path in ["res://scenes/title.tscn", "res://scenes/end.tscn"]:
		var node = load(path).instantiate()
		add_child(node)
		await get_tree().process_frame
		check(is_instance_valid(node) and node.is_inside_tree(), "%s opens" % path)
		await done(node)


func test_five_days() -> void:
	print("five days, a quiet first day")
	check(Balance.DAYS == 5 and Balance.RENT.size() == Balance.DAYS and Balance.FUSE_TIMES.size() == Balance.DAYS
		and Balance.VISIT_TIMES.size() == Balance.DAYS and Balance.SECOND_VISIT_TIMES.size() == Balance.DAYS,
		"five days, with rent, a fuse and visit times for each")
	var shorter := true
	for i in range(1, Balance.FUSE_TIMES.size()):
		shorter = shorter and Balance.FUSE_TIMES[i] < Balance.FUSE_TIMES[i - 1]
	check(shorter, "the idle fuse gets shorter every day")
	var day := new_day(21, 1)
	check(is_equal_approx(day.fuse, Balance.FUSE_TIMES[0]) and is_equal_approx(day.fuse_bar.max_value, Balance.FUSE_TIMES[0]),
		"day 1 has the longest fuse")
	check(not day.pastor_today and day.timeline.visit_at < 0.0, "nobody visits on day 1")
	Run.suspicion = Balance.SUSPICION_WATCHFUL
	Run.coins = 999
	run_for(day, Balance.DAY_LENGTH + 1.0, true)
	check(not day.running and day.visit_state == "none" and not day.pastor.visible,
		"not even with high suspicion")
	await done(day)
	day = new_day(22, Balance.DAYS)
	check(day.pastor_today and is_equal_approx(day.fuse, Balance.FUSE_TIMES[-1]),
		"the last day has the pastor and the shortest fuse")
	await done(day)


func test_fast_forward() -> void:
	print("fast forward")
	var day := new_day(23)
	day.visit_time = 9999.0
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	var before: float = day.elapsed
	day._process(0.1)
	check(is_equal_approx(day.elapsed - before, 0.1) and not day.fast, "normal speed without Shift")
	Input.action_press("fast_forward")
	before = day.elapsed
	day._process(0.1)
	check(is_equal_approx(day.elapsed - before, 0.1 * Balance.FAST_FORWARD) and day.fast,
		"holding Shift runs the day %d times faster" % Balance.FAST_FORWARD)
	check(day.clock_label.text.contains("x%d" % Balance.FAST_FORWARD), "and the clock shows it")
	day.visit_state = "here"
	day.visit_leave = -1.0
	check(day.time_speed() == 1, "but not while the pastor waits for an answer")
	day.visit_leave = 5.0
	check(day.time_speed() == Balance.FAST_FORWARD, "once he has his answer it works again")
	Input.action_release("fast_forward")
	day.visit_state = "none"
	await done(day)


func test_tutorial() -> void:
	print("tutorial")
	Run.tutorials_seen = {}
	var day := new_day(24, 1)
	check(day.tutorial == null, "tutorials never start on their own in the tests")
	var tut = day.start_tutorial("day")
	await get_tree().process_frame
	var overlay = tut.overlay
	check(overlay.is_showing() and overlay.blocking and overlay.in_tour() and overlay.tour.size() == 7,
		"day 1 starts with a 7-step tour of the screen")
	var all_found := true
	var covered := false
	for i in overlay.tour.size():
		await get_tree().process_frame
		var rects: Array = overlay.target_rects()
		all_found = all_found and rects.size() == overlay.tour[i]["targets"].size()
		for r in rects:
			covered = covered or overlay.box.get_global_rect().intersects(r)
		overlay._on_next()
	check(all_found, "every step of the tour highlights something on screen")
	check(not covered, "the text box never covers what it points at")
	check(tut.stage == "first_card" and overlay.is_showing() and not overlay.blocking and overlay.step_id == "first_card",
		"then it asks for the first card and lets the mouse through")
	check(not day.day_started and day.elapsed == 0.0, "the clock waited during the tour")
	var card = tut.example_card()
	day.play_card(card, day.spots[Balance.JOBS[card.job]["spot"]])
	check(tut.stage == "tips" and Run.tutorials_seen.get("day", false) and overlay.step_id == "clock",
		"the first card ends the tour and a tip says the clock is running")
	run_for(day, 20.0)
	await get_tree().process_frame
	check(tut.tips_shown.has("learned") and tut.tips_shown.has("fuse"),
		"tips when the kratt first learns a job and when its fuse first burns")
	await done(day)

	Run.tutorials_seen = {}
	day = new_day(25, 1)
	tut = day.start_tutorial("day")
	await get_tree().process_frame
	tut.overlay._on_skip()
	check(not tut.overlay.is_showing() and not Run.tutorials_on() and tut.stage == "done",
		"Skip tutorial turns all of the tutorial off")
	await done(day)

	Run.tutorials_seen = {}
	day = new_day(26, 2)
	tut = day.start_tutorial("pastor")
	day.visit_time = 14.0
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, 3.0)
	await get_tree().process_frame
	check(tut.overlay.is_showing() and tut.overlay.step_id == "coming", "a tip when the pastor first comes up the road")
	day.toggle_disguise()
	run_for(day, 12.0)
	check(day.visit_state == "here" and tut.overlay.step_id == "answer" and Run.tutorials_seen.get("pastor", false),
		"and one when he first wants an answer")
	day.choose_option(0)
	check(not tut.overlay.is_showing(), "answering him closes it")
	await done(day)

	Run.tutorials_seen = {}
	Run.new_run(27)
	var market = load("res://scenes/market.tscn").instantiate()
	add_child(market)
	await get_tree().process_frame
	var tour = market.start_tutorial()
	await get_tree().process_frame
	check(tour.is_showing() and tour.tour.size() == 4, "the first night market has a 4-step tour")
	for i in 4:
		await get_tree().process_frame
		tour._on_next()
	check(market.tutorial == null and Run.tutorials_seen.get("market", false), "finishing it marks it as seen")
	await done(market)

	Run.tutorials_seen = {}
	var title = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	check(title.tutorial_button.text == "TUTORIAL: ON", "the title screen shows the tutorial is on")
	title._toggle_tutorial()
	check(title.tutorial_button.text == "TUTORIAL: OFF" and not Run.tutorials_on(), "and can turn it off")
	title._toggle_tutorial()
	check(Run.tutorials_on() and not Run.tutorials_seen.get("day", true), "and back on")
	await done(title)
	Run.tutorials_seen = {}


func test_map_art() -> void:
	print("map pictures")
	var day := new_day(28)
	var door = day.get_node("Maps/BarnMap/Door")
	var barn = day.get_node("Maps/FarmMap/Barn")
	door.pressed.emit()
	check(day.shown_map == "farm", "clicking the barn door goes out to the farmstead")
	barn.pressed.emit()
	check(day.shown_map == "barn", "clicking the barn on the farmstead goes in")
	check(barn.texture_click_mask != null and not barn.texture_click_mask.get_bitv(Vector2i(2, 2))
		and barn.texture_click_mask.get_bitv(Vector2i(barn.size / 2.0)), "only the drawn part of the barn is clickable")
	door._can_drop_data(Vector2.ZERO, {"type": "card"})
	check(day.shown_map == "farm", "hovering the door while dragging a card switches screens too")
	day.visit_time = 9999.0
	var field = day.spots["field"]
	day.play_card(card_for(day, "mow"), field)
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.TRAVEL_OTHER_MAP + Run.job_time("mow") * 0.75)
	check(field.state == "half", "the rye is half mown while the kratt is at it")
	run_for(day, Run.job_time("mow"))
	check(field.state == "cut", "and cut when it's done")
	run_for(day, Balance.FIELD_REGROW)
	check(field.state == "half", "then it grows back")
	run_for(day, Balance.FIELD_REGROW)
	check(field.state == "", "until it's ripe again")
	await done(day)
