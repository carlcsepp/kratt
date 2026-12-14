extends Node

const Balance = preload("res://scripts/balance.gd")
const CardScene = preload("res://scenes/card.tscn")

var checks := 0
var failures := 0


func _ready() -> void:
	Run.testing = true
	await get_tree().process_frame
	await test_cards_and_queue()
	await test_drag_and_drop_hooks()
	await test_hand()
	await test_deck_logic()
	await test_learning()
	await test_fuse_and_rampages()
	await test_visit_seen()
	await test_disguise()
	await test_far_job_and_answers()
	await test_one_visit_a_day()
	await test_evening_and_rent()
	await test_market()
	await test_ladder()
	await test_other_scenes()
	await test_five_days()
	await test_fast_forward()
	await test_map_art()
	await test_exit_hints()
	await test_dawn()
	await test_tutorial()
	await test_sounds()
	print("\n%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("  ok    ", what)
	else:
		failures += 1
		printerr("  FAIL  ", what)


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


func keep_busy(day: Node) -> void:
	for card in day.hand_box.get_children():
		if day.order_count() >= Balance.QUEUE_MAX:
			return
		if card.is_queued_for_deletion() or card.job == "steal":
			continue
		day.play_card(card, day.spots[Balance.JOBS[card.job]["spot"]])


func smashed_spots(day: Node) -> Array:
	var ids := []
	for id in day.spots:
		if day.spots[id].smashed:
			ids.append(id)
	ids.sort()
	return ids


func in_hand(day: Node, job: String) -> bool:
	for card in day.hand_box.get_children():
		if card.job == job and not card.is_queued_for_deletion():
			return true
	return false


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
	day.barn_door._can_drop_data(Vector2.ZERO, data)
	check(day.shown_map == "farm" and day.farm_map.visible, "hovering the barn door while dragging goes out to the farmstead")
	check(day.barn_tab.mouse_filter == Control.MOUSE_FILTER_IGNORE and day.farm_tab.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and day.farm_tab.button_pressed and not day.barn_tab.button_pressed,
		"the Barn and Farmstead names can't be clicked, they only show the screen you are on")
	await done(day)


func test_hand() -> void:
	print("the hand of cards")
	var day := new_day(14)
	var hand: Control = day.hand_box
	hand.set_process(false)
	hand.layout(1.0)
	var screen: Rect2 = day.get_node("Bottom").get_global_rect()
	var cards: Array = hand.cards()
	var n := cards.size()
	var fanned := n == Balance.HAND_SIZE
	var readable := true
	var picked := true
	for i in n:
		var card: Control = cards[i]
		if i > 0:
			fanned = fanned and card.rotation > cards[i - 1].rotation and card.position.x > cards[i - 1].position.x
		var title: Control = card.get_node("Title")
		readable = readable and (title.get_global_transform() * Rect2(Vector2.ZERO, title.size)).end.y < screen.end.y
		for at in [Vector2(card.size.x * 0.3, 40.0), Vector2(10.0, 40.0)]:
			picked = picked and hand.card_at(card.get_transform() * at) == card
	check(fanned and cards[0].rotation < 0.0 and cards[n - 1].rotation > 0.0,
		"the cards fan out from the middle, leaning outwards")
	check(readable, "every card's name is on screen while they rest")
	check(picked, "the mouse picks the card it is on, also near the edge of a leaning card")
	var lifted := true
	var aside := true
	var inside := true
	var covered := []
	var between := Vector2(day.get_node("Bottom/KrattPanel").get_global_rect().end.x,
		day.get_node("Bottom/DeckPanel").get_global_rect().position.x)
	for map in ["barn", "farm"]:
		day.show_map(map)
		for i in n:
			var card: Control = cards[i]
			var rest_box: Rect2 = card.get_global_transform() * Rect2(Vector2.ZERO, card.size)
			var rest_x := []
			for other in cards:
				rest_x.append(other.position.x)
			hand.hover(hand.card_under(card.get_transform() * Vector2(card.size.x * 0.3, 40.0)))
			hand.layout(1.0)
			var box: Rect2 = card.get_global_transform() * Rect2(Vector2.ZERO, card.size)
			lifted = lifted and hand.hovered == card and card.get_index() == hand.get_child_count() - 1 \
				and card.scale.x > 1.3 and is_zero_approx(card.rotation) and box.position.y < rest_box.position.y - 20.0 \
				and box.end.y <= screen.end.y + 0.5 and box.position.x >= screen.position.x and box.end.x <= screen.end.x
			if i - 1 > 0:
				aside = aside and cards[i - 1].position.x < rest_x[i - 1] - 20.0
			if i + 1 < n - 1:
				aside = aside and cards[i + 1].position.x > rest_x[i + 1] + 20.0
			for other in cards:
				var other_box: Rect2 = other.get_global_transform() * Rect2(Vector2.ZERO, other.size)
				inside = inside and other_box.position.x >= between.x and other_box.end.x <= between.y
			for spot in day.spots.values():
				if spot.is_visible_in_tree() and not spot.background \
						and box.intersects(spot.get_global_transform() * spot.art_rect()):
					covered.append("%s over %s" % [card.job, spot.spot_id])
			hand.hover(null)
			hand.layout(1.0)
	check(lifted, "the card under the mouse comes up, straight and bigger, on top and all on screen")
	check(aside, "its neighbours move aside")
	check(inside, "no card goes over the kratt panel or the deck panel, at rest or moved aside")
	check(covered.is_empty(), "a lifted card covers no work spot on either screen %s" % [covered])
	hand.set_process(true)
	var busy = card_for(day, "straws")
	var faces := []
	for job in ["straws", "water", "forest_wood"]:
		var face = card_for(day, job)
		faces.append(face.where_label.text)
	check(faces == ["Barn", "Yard", "Far"] and not busy.has_node("Kind") and busy.reward_box.get_child_count() == 2
		and busy.time_label.text == "%.1f" % Run.job_time("straws"),
		"a card shows the barn, the yard or far off, the seconds without an s, and what it pays")
	check(day.timeline.sun_icon != null and day.timeline.moon_icon != null, "the day's timeline runs from a sun to a moon")
	await done(day)


func next_morning() -> Node:
	Run.day += 1
	var day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	day.visit_time = 9999.0
	return day


func extra_card(day: Node, job: String):
	for card in day.hand_box.cards():
		if card.job == job and card.extra:
			return card
	return null


func test_deck_logic() -> void:
	print("the bread's steps, and the cows")
	check(not Balance.START_DECK.has("bake") and not Balance.START_DECK.has("thresh") and Balance.BREAD_CHAIN == ["mow", "thresh", "bake"],
		"bread is mown, threshed and baked: Thresh Rye and Bake Bread aren't in the deck")
	check(Balance.JOBS["mow"]["coins"] == 0 and Balance.JOBS["thresh"]["coins"] == 0 and Balance.JOBS["bake"]["bread"] == 4
		and Balance.JOBS["bake"]["coins"] == 6 and Balance.JOBS["straws"]["coins"] == 2 and Balance.LADDER_BREAD == 20,
		"mowing and threshing pay nothing, a bake gives 4 loaves and 6 coins, counting the straws 2 coins, the ladder needs 20")
	var most := 0
	for seed_value in range(40, 70):
		var d := new_day(seed_value)
		var mows := 0
		for card in d.hand_box.cards():
			mows += 1 if card.job == "mow" else 0
		most = maxi(most, mows)
		await done(d)
	check(most == 1, "a morning hand never has more than one Mow Rye")
	var day := new_day(31)
	day.visit_time = 9999.0
	check(not day.spots["cow_pen"].visible and not day.cow_row.visible and not day.can_smash("cow_pen"),
		"without cows there is no pen, and a rampage can't smash one")
	check(day.rye_step == 0 and day.rye_text.text == "Mow Rye to make bread", "the bread starts with Mow Rye")
	check(day.bread_label.text == "%d/%d" % [Run.bread, Run.ladder_bread()], "the bread counter shows the loaves the ladder needs")
	var mow = card_for(day, "mow")
	day.play_card(mow, day.spots["field"])
	check(day.rye_text.text.begins_with("Mowing") and not day.can_draw("mow"),
		"while the rye is being mown no other Mow Rye comes into the hand")
	run_for(day, Balance.TRAVEL_OTHER_MAP + Balance.JOBS["mow"]["time"] + 0.5)
	var thresh = extra_card(day, "thresh")
	check(day.rye_step == 1 and thresh != null and day.hand_box.cards().size() == Balance.HAND_SIZE + 1
		and day.rye_text.text.begins_with("Rye mown") and not day.can_draw("mow"),
		"once it's mown, a Thresh Rye card comes into the hand at once, even a full one, and still no Mow Rye")
	var most_threshes := 0
	for round in 12:
		for card in day.hand_box.cards():
			if card.job != "thresh" and day.order_count() < Balance.QUEUE_MAX:
				day.play_card(card, day.spots[Balance.JOBS[card.job]["spot"]])
		run_for(day, 3.0)
		var threshes := 0
		for card in day.hand_box.cards():
			threshes += 1 if card.job == "thresh" else 0
		most_threshes = maxi(most_threshes, threshes)
	check(most_threshes == 1 and day.rye_step == 1 and extra_card(day, "thresh") == thresh,
		"doing other jobs after the mowing never brings another Thresh Rye: there is just the one")
	for wait in 60:
		if day.order_count() == 0:
			break
		run_for(day, 0.5)
	day.play_card(thresh, day.spots["threshing_floor"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Run.job_time("thresh") + 0.5)
	var bake = extra_card(day, "bake")
	check(day.rye_step == 2 and bake != null and day.rye_text.text.begins_with("Threshed")
		and not day.can_draw("mow"), "once it's threshed, a Bake Bread card")
	var threshes := 0
	for card in day.hand_box.cards():
		threshes += 1 if card.job == "thresh" else 0
	check(threshes == 0, "and no other Thresh Rye: there is only ever the one the mowing gave")
	var discards: int = day.discard.size()
	var bread: int = Run.bread
	day.play_card(bake, day.spots["oven"])
	check(bake != null and day.discard.size() == discards, "the steps' cards are used up once played: they don't go back into the deck")
	run_for(day, Balance.TRAVEL_SAME_MAP + Run.job_time("bake") + 0.5)
	check(Run.bread == bread + Balance.JOBS["bake"]["bread"] and day.rye_step == 0 and day.can_draw("mow"),
		"the bread is baked, and Mow Rye can come again")
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Run.job_time("thresh") + 0.5)
	check(day.rye_step == 0 and not day.next_cards.has("bake"), "threshing with no mown rye brings no bread")
	await done(day)

	day = new_day(35)
	day.visit_time = 9999.0
	day.play_card(card_for(day, "mow"), day.spots["field"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Balance.JOBS["mow"]["time"] + 0.5)
	await done(day)
	day = next_morning()
	var carried = extra_card(day, "thresh")
	var mows := 0
	for card in day.hand_box.cards():
		mows += 1 if card.job == "mow" else 0
	check(day.rye_step == 1 and carried != null and mows == 0 and not day.can_draw("mow")
		and day.rye_text.text.begins_with("Rye mown"),
		"rye mown yesterday is still there in the morning: the hand has its Thresh Rye, and no Mow Rye")
	day.play_card(carried, day.spots["threshing_floor"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Run.job_time("thresh") + 0.5)
	await done(day)
	day = next_morning()
	check(day.rye_step == 2 and extra_card(day, "bake") != null and extra_card(day, "thresh") == null,
		"and rye threshed yesterday gives a Bake Bread card in the morning")
	var loaves: int = Run.bread
	day.play_card(extra_card(day, "bake"), day.spots["oven"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Run.job_time("bake") + 0.5)
	await done(day)
	day = next_morning()
	check(Run.bread == loaves + Balance.JOBS["bake"]["bread"] and day.rye_step == 0 and extra_card(day, "bake") == null
		and extra_card(day, "thresh") == null, "once it's baked, the next morning starts with Mow Rye again")
	await done(day)

	Run.new_run(32)
	Run.day = 3
	Run.cows = true
	day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	var jobs := []
	for card in day.hand_box.cards():
		jobs.append(card.job)
	check(day.spots["cow_pen"].visible and day.cow_row.visible and day.can_smash("cow_pen")
		and jobs.count("feed") == 1 and not jobs.has("milk"),
		"with cows the pen is there, and the morning hand has one Feed the Cows card")
	var feed = null
	for card in day.hand_box.cards():
		if card.job == "feed":
			feed = card
	day.play_card(feed, day.spots["cow_pen"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Balance.JOBS["feed"]["time"] + 0.5)
	check(Run.cows_fed_day == 3 and day.cow_text.text.begins_with("Fed"), "fed cows give milk the next day")
	await done(day)
	Run.day = 4
	day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	jobs = []
	var milk = null
	for card in day.hand_box.cards():
		jobs.append(card.job)
		if card.job == "milk":
			milk = card
	check(jobs.count("milk") == 1 and jobs.count("feed") == 1 and day.cow_text.text.begins_with("Milk"),
		"the next morning: one Milk the Cows card, and a Feed card again")
	var coins := Run.coins
	day.play_card(milk, day.spots["cow_pen"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Balance.JOBS["milk"]["time"] + 0.5)
	check(Run.coins == coins + Balance.JOBS["milk"]["coins"], "milking pays %d coins" % Balance.JOBS["milk"]["coins"])
	await done(day)
	Run.day = 5
	day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	jobs = []
	for card in day.hand_box.cards():
		jobs.append(card.job)
	check(not jobs.has("milk") and jobs.has("feed"), "no feeding yesterday, no milk today")
	await done(day)


func test_learning() -> void:
	print("work, rewards and learning")
	var day := new_day(2)
	var coins_before: int = Run.coins
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.JOBS["thresh"]["time"] + 0.5)
	check(Run.coins == coins_before + Balance.JOBS["thresh"]["coins"], "a finished job pays its coins")
	check(Run.skill["thresh"] == 1, "the kratt learned the job")
	check(is_equal_approx(Run.job_time("thresh"), Balance.JOBS["thresh"]["time"] * Balance.LEARN_FACTOR), "the job is now faster")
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
	check(smashed_spots(day) == ["hay_pile"], "it smashed the hay pile, where the kratt stood idle")
	check(Run.suspicion >= 1, "the rampage raised suspicion")
	check(not day.play_card(card_for(day, "straws"), day.spots["hay_pile"]), "no orders on a smashed spot")
	var nearest := ""
	var nearest_distance := INF
	for id in day.spots:
		if day.spots[id].smashed or Balance.SPOTS[id]["far"] or Balance.SPOTS[id]["map"] != day.kratt_map:
			continue
		var distance: float = day.kratt_feet.distance_to(day.spots[id].work_point())
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = id
	run_for(day, Run.fuse_today() + 0.5)
	var expected := ["hay_pile", nearest]
	expected.sort()
	check(Run.rampages == 2 and smashed_spots(day) == expected, "the next one smashes the nearest spot instead (%s)" % nearest)
	run_for(day, Run.fuse_today() + 1.0)
	check(Run.rampages == Balance.RAMPAGE_LIMIT and Run.ended and not Run.won, "the third rampage ends the run")
	await done(day)

	day = new_day(33)
	day.visit_time = 9999.0
	var deck_mows: int = Run.deck.count("mow")
	card_for(day, "mow")
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	day.toggle_disguise()
	run_for(day, Run.fuse_today() + 2.5)
	var field_parts: Array = day.spot_parts["field"]
	var all_dark := field_parts.size() == 2
	for part in field_parts:
		all_dark = all_dark and part.smashed
	check(Run.rampages == 1 and all_dark and not day.disguised, "a scarecrow kratt smashes the rye field it stands in, all of it")
	check(not in_hand(day, "mow") and Run.deck.count("mow") == deck_mows,
		"its Mow Rye cards in the hand burn, but only for today: the deck keeps them")
	var refused := true
	for part in field_parts:
		refused = refused and not day.play_card(card_for(day, "mow"), part)
	check(refused, "neither part of a smashed field takes a card")
	var drawn_mow := false
	for i in 3 * Run.deck.size():
		drawn_mow = drawn_mow or day._draw_playable() == "mow"
	check(not drawn_mow and day.rye_text.text == "Field smashed till tomorrow",
		"and no Mow Rye comes into the hand while the field is smashed: the Deck panel says why")
	await done(day)
	Run.day += 1
	day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	var mows := 0
	for card in day.hand_box.cards():
		mows += 1 if card.job == "mow" else 0
	check(not day.spots["field"].smashed and mows + day.draw_pile.count("mow") == deck_mows,
		"the next morning the field is mended and every Mow Rye card is back")
	await done(day)

	day = new_day(3)
	Run.charms.append("nail")
	day.play_card(card_for(day, "straws"), day.spots["hay_pile"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Balance.JOBS["straws"]["time"] + Run.fuse_today() + 1.0)
	check(Run.rampages == 1 and smashed_spots(day).is_empty() and day.hand_box.cards().size() == Balance.HAND_SIZE,
		"with the Iron Nail a rampage still counts, but nothing is smashed")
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

	day = new_day(4)
	Run.charms.append("salt")
	day.visit_time = 6.0
	day.play_card(card_for(day, "mend"), day.spots["workbench"])
	before = Run.suspicion
	run_for(day, 6.2)
	check(day.visit_state == "gone" and not day.pastor.visible and day.hand_box.visible and not day.dialogue.visible
		and Run.suspicion == before + Balance.SALT_SUSPICION and not Run.has_charm("salt"),
		"with the Salt Line the pastor walks in on the kratt at work and leaves at once: suspicion +%d, and the salt is used up" % Balance.SALT_SUSPICION)
	check(Balance.charm_price("salt") == 10 and Balance.charm_price("rowan") == Balance.CHARM_PRICE, "the Salt Line costs 10 coins")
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
	check(day.patience_label.text == "His patience", "before an answer the bar shows his patience")
	day.choose_option(1)
	check(Run.suspicion == 1, "talking about the sermon lowers suspicion")
	check(day.patience_label.text == "Sermon %d s" % ceili(Balance.SERMON_LEAVE)
		and day.patience_bar.max_value == Balance.SERMON_LEAVE and day.patience_bar.value == Balance.SERMON_LEAVE,
		"a timer shows how long the sermon lasts")
	run_for(day, 5.0)
	check(absf(day.patience_bar.value - (Balance.SERMON_LEAVE - 5.0)) < 0.11
		and day.patience_label.text == "Sermon %d s" % ceili(day.visit_leave), "the sermon timer counts down")
	run_for(day, Balance.SERMON_LEAVE - 5.0 + 0.2)
	check(day.visit_state == "gone" and not day.sermon, "he leaves after the long talk")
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

	day = new_day(15)
	Run.suspicion = 1
	day.visit_time = 3.0
	day.play_card(card_for(day, "bake"), day.spots["oven"])
	run_for(day, 3.2)
	day.choose_option(1)
	check(Run.suspicion == 1 + Balance.SEEN_SUSPICION, "the sermon doesn't help once he has seen the kratt")
	run_for(day, Balance.SERMON_LEAVE + 0.5)
	run_for(day, 30.0, true)
	check(Run.suspicion >= Balance.SUSPICION_WATCHFUL and day.visit_number == 1 and day.visit_state == "gone",
		"at suspicion %d he still doesn't come back the same day" % Balance.SUSPICION_WATCHFUL)
	await done(day)


func play_whole_day(day: Node) -> int:
	var arrivals := [0]
	day.pastor_arrived.connect(func() -> void: arrivals[0] += 1)
	var t := 0.0
	while day.running and t < Balance.DAY_LENGTH + 5.0:
		var near: bool = day.visit_state == "here" or (day.visit_state == "coming" and day.elapsed >= day.visit_time - 2.0)
		if near != day.disguised:
			day.toggle_disguise()
		if not day.disguised:
			keep_busy(day)
		if day.visit_state == "here" and day.visit_leave < 0.0:
			day.choose_option(0 if Run.bread > 0 else 2)
		day.step(0.05)
		t += 0.05
	return arrivals[0]


func test_one_visit_a_day() -> void:
	print("one visit a day")
	var counts: Array = []
	for day_number in range(2, Balance.DAYS + 1):
		var day := new_day(40 + day_number, day_number)
		Run.suspicion = Balance.SUSPICION_WATCHFUL
		Run.coins = 999
		counts.append(play_whole_day(day))
		await done(day)
	check(counts.count(1) == counts.size(),
		"from day 2 the pastor comes exactly once a day, even when he's suspicious (%s)" % ", ".join(counts.map(str)))


func test_evening_and_rent() -> void:
	print("evening and rent")
	var day := new_day(7)
	day.visit_time = 9999.0
	run_for(day, Balance.DAY_LENGTH - 0.2, true)
	check(day.running, "a busy kratt makes it to the evening")
	day.orders.clear()
	day.current = {}
	Run.coins = 5
	Run.suspicion = 2
	day.day_suspicion = 0
	run_for(day, 0.5)
	check(not day.running and day.evening_panel.visible, "the day ends in the evening")
	check(Run.coins == 5 and not Run.ended and day.coins_label.text == "5/%d" % Balance.COIN_QUOTA,
		"no coins are due before the last evening: they are saved up for it")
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
	Run.day = Balance.DAYS
	Run.coins = Balance.COIN_QUOTA - 1
	day.day_started = true
	day.elapsed = Balance.DAY_LENGTH - 0.01
	run_for(day, 0.1)
	check(Run.ended and not Run.won and Run.end_title == "Thrown off the farm",
		"short of the %d coins on the evening of day %d ends the run" % [Balance.COIN_QUOTA, Balance.DAYS])
	await done(day)

	day = new_day(8)
	Run.day = Balance.DAYS
	Run.coins = Balance.COIN_QUOTA
	day.day_started = true
	day.elapsed = Balance.DAY_LENGTH - 0.01
	run_for(day, 0.1)
	check(not Run.ended and day.evening_panel.visible and Run.coins == Balance.COIN_QUOTA,
		"with the coins, the last evening leads on to the ladder night")
	await done(day)


func test_market() -> void:
	print("night market")
	Run.new_run(9)
	Run.coins = 30
	var market = load("res://scenes/market.tscn").instantiate()
	add_child(market)
	await get_tree().process_frame
	check(not market.has_node("CardsPanel") and market.get_node("VillagePanel/Title").text == "The village market",
		"no task cards for sale: the village market sells charms")
	var wares: int = market.wares_box.get_child_count()
	check(wares == market.charm_offers.size() + 1, "and the cows, every night until you have them")
	var offered: Array = []
	for offer in market.charm_offers:
		offered.append(offer["id"])
	check(offered.size() == Balance.CHARM_OFFERS and not offered.has("testimony"),
		"%d charms a night, and no Testimony on the first night" % Balance.CHARM_OFFERS)
	var coins: int = Run.coins
	market.buy_cows()
	check(Run.cows and Run.coins == coins - Balance.COW_PRICE, "the cows can be bought")
	market.buy_cows()
	check(Run.coins == coins - Balance.COW_PRICE, "only once")
	check(market.get_node("OvertimePanel/Title").text == "Overtime work" and not market.has_node("ForgetPanel"),
		"the bottom part is Overtime work")
	coins = Run.coins
	Run.skill["mow"] = 1
	var slower: float = Run.job_time("mow")
	market.overtime("mow")
	check(Run.skill["mow"] == 1 + Balance.OVERTIME_SKILL and Balance.OVERTIME_SKILL == 5 and Balance.OVERTIME_PRICE == 3
		and Run.job_time("mow") < slower and Run.coins == coins - Balance.OVERTIME_PRICE,
		"overtime gives a job +5 skill for 3 coins, so the kratt does it faster")
	Run.skill["mow"] = 99
	coins = Run.coins
	market.overtime("mow")
	check(Run.skill["mow"] == 99 and Run.coins == coins, "but not once the job is as fast as it gets")
	Run.skill["mow"] = 0
	Run.coins = 30
	market.overtime("mow")
	var row: Control = null
	for child in market.jobs_box.get_children():
		if child.get_child(0).text.begins_with("Mow Rye"):
			row = child
	check(row != null and row.get_node("Was").text == "%.1f s  →" % Balance.JOBS["mow"]["time"]
		and row.get_node("Now").text == "%.1f s" % Run.job_time("mow")
		and market.message_label.text.contains("it took %.1f s, now %.1f s" % [Balance.JOBS["mow"]["time"], Run.job_time("mow")]),
		"each job shows the time it took and the time it takes now")
	var jobs: Array = market.known_jobs()
	check(jobs.has("bake") and jobs.has("thresh") and jobs.has("milk") and jobs.has("feed")
		and market.jobs_box.get_child_count() == jobs.size(),
		"every job the kratt can get is there, the bread's steps and the cows' jobs too")
	Run.coins = 30
	if market.charm_offers.size() > 0:
		var id: String = market.charm_offers[0]["id"]
		market.buy_charm(0)
		check(Run.has_charm(id), "a charm can be bought")
	await done(market)
	for night in [2, Balance.TESTIMONY_FROM_NIGHT, Balance.DAYS - 1]:
		Run.day = night
		market = load("res://scenes/market.tscn").instantiate()
		add_child(market)
		await get_tree().process_frame
		offered = []
		for offer in market.charm_offers:
			offered.append(offer["id"])
		var expected: bool = night >= 3
		check(offered.has("testimony") == expected and (not expected or offered[-1] == "testimony"),
			"night %d: %s" % [night, "a Testimony is on sale" if expected else "no Testimony yet"])
		if night < Balance.DAYS - 1:
			await done(market)
	Run.coins = 30
	Run.suspicion = 3
	var index: int = market.charm_offers.size() - 1
	market.buy_charm(index)
	check(Run.suspicion == 1 and Balance.TESTIMONY_SUSPICION == 2 and not Run.has_charm("testimony")
		and Run.coins == 30 - Balance.CHARM_PRICE, "a Testimony lowers suspicion by 2 and is used up")
	Run.suspicion = 0
	market.charm_offers = [{"id": "testimony", "sold": false}]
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
		check(night.order_button.visible and not night.stage.playing and night.stage.camera() == 0.0,
			"the last night opens on the farm and waits for the order (enough bread: %s)" % enough)
		night.order_ladder()
		var highest := 0.0
		var lit := 0.0
		var dark := 0.0
		for i in 600:
			night.stage.step(0.05)
			highest = minf(highest, night.stage.camera())
			lit = maxf(lit, night.stage.flash())
			dark = maxf(dark, night.stage.darkness())
		night._process(0.0)
		check(night.stage.finished and night.continue_button.visible, "the ladder night plays out (enough bread: %s)" % enough)
		if enough:
			check(night.stage.built() == Run.ladder_bread() and highest < -400.0 and lit > 0.8 and dark == 0.0
				and not night.stage.kratt.visible and night.stage.camera() == 0.0,
				"with enough bread every rung is there, the view climbs to the moon, the kratt goes up in flames, and the view comes back down")
		else:
			check(night.stage.built() == Run.bread and lit == 0.0 and dark > 0.95 and night.stage.kratt.visible
				and night.stage.kratt.burning and night.stage.camera() == 0.0,
				"with too little bread the ladder stops short, and the kratt comes back down with its eye glowing as the dark closes in")
		night._on_continue()
		check(Run.ended and Run.won == enough, "enough bread wins, too little loses (enough bread: %s)" % enough)
		await done(night)
	Run.new_run(10)
	Run.bread = Run.ladder_bread()
	var skipped = load("res://scenes/ladder_night.tscn").instantiate()
	add_child(skipped)
	await get_tree().process_frame
	skipped.stage.set_process(false)
	skipped.set_process(false)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	skipped._input(click)
	check(not skipped.stage.playing, "a click before the order doesn't start anything")
	skipped.order_ladder()
	skipped.stage.step(1.0)
	skipped._input(click)
	skipped._process(0.0)
	check(skipped.stage.finished and skipped.continue_button.visible, "after the order, a click skips the rest of the last night")
	await done(skipped)


func test_other_scenes() -> void:
	print("other scenes")
	for path in ["res://scenes/title.tscn", "res://scenes/end.tscn"]:
		var node = load(path).instantiate()
		add_child(node)
		await get_tree().process_frame
		check(is_instance_valid(node) and node.is_inside_tree(), "%s opens" % path)
		await done(node)
	Run.new_run(5)
	Run.day = 3
	Run.coins = 41
	Run.bread = 9
	Run.suspicion = Balance.SUSPICION_LIMIT
	Run.charms = ["horseshoe", "salt"]
	Run.cows = true
	var end = load("res://scenes/end.tscn").instantiate()
	add_child(end)
	await get_tree().process_frame
	var texts := ""
	for label in end.find_children("*", "Label", true, false):
		texts += label.text + "\n"
	check(end.get_node("YourRun").text == "Your run:" and end.get_node("Counts/Bread/Label").text == "9/%d" % Run.ladder_bread()
		and end.get_node("Counts/Coins/Icon").texture != null and end.get_node("Counts/Suspicion/Label").text == "5/5",
		"the end screen shows your run with the coin, bread, eye and burst icons")
	check(end.get_node("Items").get_child_count() == 3 and not end.get_node("NoItems").visible and not texts.contains("best job"),
		"the charms and the cows you had, and not the kratt's best job")
	await done(end)
	var day := new_day(6)
	day.add_suspicion(Balance.SUSPICION_LIMIT, "")
	check(Run.end_reason == "Someone told the village about your kratt.", "the torches ending just says who told")
	await done(day)


func test_five_days() -> void:
	print("five days, a quiet first day")
	check(Balance.DAYS == 5 and Balance.COIN_QUOTA == 200 and Balance.FUSE_TIMES.size() == Balance.DAYS
		and Balance.VISIT_TIMES.size() == Balance.DAYS and Balance.SECOND_VISIT_TIMES.size() == Balance.DAYS,
		"five days, a fuse and visit times for each, and 200 coins due at the end")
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


func run_until_tip(day: Node, tut: Node, seconds: float) -> String:
	var t := 0.0
	while t < seconds and day.running and not get_tree().paused:
		day.step(0.05)
		tut._process(0.05)
		t += 0.05
	return tut.overlay.step_id if get_tree().paused else ""


func test_tutorial() -> void:
	print("tutorial")
	Run.tutorials_seen = {}
	var day := new_day(24, 1)
	check(day.tutorial == null, "tutorials never start on their own in the tests")
	var tut = day.start_tutorial()
	await get_tree().process_frame
	var overlay = tut.overlay
	check(overlay.is_showing() and overlay.blocking and overlay.in_tour() and overlay.tour.size() == 3,
		"day 1 opens with a short intro: the kratt, then rampages and suspicion")
	check(get_tree().paused and not day.can_process() and overlay.can_process(),
		"the game is paused while it is on screen, the tutorial isn't")
	var rects: Array = overlay.target_rects()
	check(rects.size() == 1 and not overlay.box.get_global_rect().intersects(rects[0]),
		"it highlights the kratt without covering it")
	overlay._on_next()
	rects = overlay.target_rects()
	var box: Rect2 = overlay.box.get_global_rect()
	check(rects.size() == 2 and rects[0].encloses(day.rampage_label.get_global_rect())
		and rects[1].encloses(day.fuse_bar.get_global_rect()) and not box.intersects(rects[0]) and not box.intersects(rects[1])
		and overlay.text_label.text.contains("rampage"),
		"next it explains rampages, lighting up the burst in the top bar and the idle fuse")
	overlay._on_next()
	rects = overlay.target_rects()
	box = overlay.box.get_global_rect()
	check(rects.size() == 1 and rects[0].encloses(day.suspicion_label.get_global_rect()) and not box.intersects(rects[0])
		and overlay.text_label.text.contains("suspicion") and get_tree().paused,
		"then suspicion, lighting up the eye, still paused")
	overlay._on_next()
	check(tut.stage == "first_card" and overlay.is_showing() and not overlay.blocking and overlay.step_id == "first_card",
		"then it asks for the first card and lets the mouse through")
	check(not get_tree().paused, "the game isn't paused while the player plays that card")
	check(not day.day_started and day.elapsed == 0.0, "the clock waited during the intro")
	var card = tut.example_card()
	var card_box: Rect2 = card.get_global_transform() * Rect2(Vector2.ZERO, card.size)
	var lit := false
	for r in overlay.target_rects():
		lit = lit or r.encloses(card_box)
	check(lit and day.hand_box.featured == card and card.get_index() == day.hand_box.get_child_count() - 1,
		"the card it asks for is lit up whole, though it leans in the fan, and lies on top of its neighbours")
	day.play_card(card, day.spots[Balance.JOBS[card.job]["spot"]])
	check(tut.stage == "tips" and Run.is_tutorial_seen("intro") and overlay.step_id == "clock" and overlay.blocking,
		"the first card ends the intro, and a tip says the clock is running")
	check(day.hand_box.featured == null, "after that no card is held on top of the others")
	check(get_tree().paused, "tips pause the game")
	day.set_process(true)
	var before: float = day.elapsed
	for i in 5:
		await get_tree().process_frame
	check(day.elapsed == before and overlay.step_id == "clock", "the day doesn't go on behind a tip")
	overlay._on_next()
	check(not overlay.is_showing() and not get_tree().paused, "OK closes the tip and the game goes on")
	for i in 5:
		await get_tree().process_frame
	check(day.elapsed > before, "the day runs again after OK")
	day.set_process(false)
	day.play_card(card_for(day, "mend"), day.spots["workbench"])
	check(not overlay.is_showing(), "nothing to say about a second order")
	day.play_card(card_for(day, "straws"), day.spots["hay_pile"])
	check(overlay.step_id == "queue" and get_tree().paused, "a tip when the kratt's orders are full")
	overlay._on_next()
	var tips: Array = []
	var texts: Array = []
	var always_paused := true
	for i in 8:
		var id := run_until_tip(day, tut, 40.0)
		if id == "":
			break
		tips.append(id)
		texts.append(overlay.text_label.text)
		always_paused = always_paused and get_tree().paused and overlay.blocking
		overlay._on_next()
		if tips.has("suspicion"):
			break
	check(tips.has("learned") and tips.has("fuse") and tips.has("rampage") and tips.has("suspicion"),
		"tips come up when the kratt learns a job, its fuse burns, it rampages and suspicion rises (%s)" % ", ".join(tips))
	check(tips.find("learned") < tips.find("fuse") and tips.find("fuse") < tips.find("rampage"),
		"each one when it happens, not before")
	check(always_paused, "every tip pauses the game")
	var no_numbers := true
	for text in texts:
		no_numbers = no_numbers and not text.contains("%")
	check(no_numbers, "no tip gives the exact speed-up")
	var once := true
	for id in tips:
		once = once and tips.count(id) == 1 and Run.is_tutorial_seen(id)
	check(once, "each tip is shown once and remembered")
	await done(day)
	check(not get_tree().paused, "leaving the day never leaves the game paused")

	Run.tutorials_seen = {}
	day = new_day(25, 1)
	tut = day.start_tutorial()
	await get_tree().process_frame
	tut.overlay._on_skip()
	check(not tut.overlay.is_showing() and not get_tree().paused and not Run.tutorials_on() and tut.stage == "done",
		"Skip tutorial turns all of the tutorial off")
	await done(day)

	for id in Run.TUTORIALS:
		Run.tutorials_seen[id] = not id in ["intro", "suspicion", "fuse"]
	day = new_day(30, 2)
	day.visit_time = 9999.0
	tut = day.start_tutorial()
	await get_tree().process_frame
	check(tut.stage == "tips" and not tut.overlay.is_showing(), "there is no intro after day 1")
	var dragged = card_for(day, "chop")
	dragged.force_drag({"type": "card", "card": dragged, "job": "chop"}, null)
	day.add_suspicion(1, "")
	check(not tut.overlay.is_showing() and not get_tree().paused, "no tip pops up in the middle of a drag")
	get_viewport().gui_cancel_drag()
	tut._process(0.0)
	check(tut.overlay.step_id == "suspicion" and get_tree().paused, "it shows once the card is dropped")
	tut.overlay._on_next()
	day.play_card(card_for(day, "straws"), day.spots["hay_pile"])
	run_for(day, Balance.TRAVEL_SAME_MAP + Run.job_time("straws") + 0.1)
	dragged = card_for(day, "mend")
	dragged.force_drag({"type": "card", "card": dragged, "job": "mend"}, null)
	run_for(day, 1.0)
	tut._process(0.0)
	check(tut.queue.size() == 1 and not tut.overlay.is_showing(), "the fuse tip waits for the drag too")
	day.play_card(dragged, day.spots["workbench"])
	get_viewport().gui_cancel_drag()
	day.step(0.05)
	tut._process(0.0)
	check(not tut.overlay.is_showing() and not Run.is_tutorial_seen("fuse") and tut.queue.is_empty(),
		"and is dropped if the kratt is working again by then, to come up the next time")
	run_for(day, Balance.TRAVEL_SAME_MAP + Run.job_time("mend") + 1.0)
	tut._process(0.0)
	check(tut.overlay.step_id == "fuse", "which it does")
	tut.overlay._on_next()
	await done(day)

	for id in Run.TUTORIALS:
		Run.tutorials_seen[id] = id != "cows"
	Run.new_run(27)
	Run.day = 2
	Run.cows = true
	day = load("res://scenes/day.tscn").instantiate()
	add_child(day)
	day.set_process(false)
	check(day.shown_map == "barn", "the day opens in the barn")
	tut = day.start_tutorial()
	await get_tree().process_frame
	var pen_rect: Rect2 = tut.overlay.rect_of(day.spots["cow_pen"])
	check(tut.overlay.step_id == "cows" and day.shown_map == "farm" and pen_rect.has_area(),
		"the cows tip shows the pen out on the farmstead")
	tut.overlay._on_next()
	check(not get_tree().paused and Run.is_tutorial_seen("cows"), "and goes after OK")
	await done(day)

	for id in Run.TUTORIALS:
		Run.tutorials_seen[id] = not id.begins_with("pastor")
	day = new_day(26, 2)
	tut = day.start_tutorial()
	day.visit_time = 14.0
	day.play_card(card_for(day, "thresh"), day.spots["threshing_floor"])
	check(run_until_tip(day, tut, 5.0) == "pastor_coming" and day.visit_state == "coming",
		"a tip when the pastor first comes up the road")
	tut.overlay._on_next()
	day.toggle_disguise()
	check(run_until_tip(day, tut, 15.0) == "pastor_answer" and day.visit_state == "here",
		"and one when he first wants an answer")
	tut.overlay._on_next()
	check(not get_tree().paused and Run.is_tutorial_seen("pastor_coming") and Run.is_tutorial_seen("pastor_answer"),
		"after OK the player can answer him")
	day.choose_option(0)
	check(run_until_tip(day, tut, 30.0) == "", "nothing more to explain that day")
	await done(day)

	Run.tutorials_seen = {}
	Run.new_run(27)
	var market = load("res://scenes/market.tscn").instantiate()
	add_child(market)
	await get_tree().process_frame
	var tour = market.start_tutorial()
	await get_tree().process_frame
	check(tour.is_showing() and tour.tour.size() == 3 and get_tree().paused, "the first night market has a 3-step tour")
	for i in 3:
		await get_tree().process_frame
		tour._on_next()
	check(market.tutorial == null and Run.tutorials_seen.get("market", false) and not get_tree().paused,
		"finishing it marks it as seen")
	await done(market)

	var title = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	check(not title.has_node("TutorialButton"), "the title screen has no tutorial switch")
	check(title.get_node("Menu/Logo").texture != null and title.play_button.text == "Play"
		and title.how_to_button.text == "How to play" and title.play_button.has_focus(),
		"the menu: the KRATT logo, then Play and How to play")
	check(title.eye.modulate.a == 0.0, "the skull's eye is dark")
	title.play_button.mouse_entered.emit()
	await get_tree().create_timer(0.6).timeout
	check(title.eye.modulate.a > 0.95, "with the mouse on Play it glows")
	title.play_button.mouse_exited.emit()
	await get_tree().create_timer(0.4).timeout
	check(title.eye.modulate.a < 0.05, "and goes dark again when the mouse leaves")
	title.how_to_button.pressed.emit()
	check(title.overlay.visible, "How to play opens the rules")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	title._unhandled_input(esc)
	check(not title.overlay.visible, "and Esc closes them")
	var old := ConfigFile.new()
	for id in Run.TUTORIALS:
		old.set_value("tutorials_seen", id, true)
	old.save("user://test_settings.cfg")
	Run.tutorials_seen = {}
	Run.load_settings("user://test_settings.cfg")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	check(Run.tutorials_on() and not Run.is_tutorial_seen("intro"), "the tutorial is on every time the game starts")
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	Run._unhandled_input(f11)
	check(Run.fullscreen, "F11 turns full screen on")
	Run._unhandled_input(f11)
	check(not Run.fullscreen, "and off again")
	check(Run.process_mode == Node.PROCESS_MODE_ALWAYS, "F11 works while a tip pauses the game")
	await done(title)
	Run.tutorials_seen = {}


func test_dawn() -> void:
	print("the dawn")
	var day := new_day(31, 3)
	check(not day.has_node("Dawn"), "no dawn in the tests unless asked for")
	var dawn = day.play_dawn()
	await get_tree().process_frame
	check(dawn.title.text == "Day 3" and get_tree().paused and not day.can_process(),
		"the dawn shows the day's number while the game waits")
	var took_over := [false]
	dawn.finished.connect(func() -> void: took_over[0] = true)
	var mat: ShaderMaterial = dawn.picture.material
	check(mat.get_shader_parameter("pan") == 0.0, "after the first day it starts on the farm at night")
	dawn._tween.custom_step(2.0)
	var light_early: float = mat.get_shader_parameter("light")
	dawn._tween.custom_step(dawn.hand_over_at - 2.2)
	check(light_early < 0.25 and not took_over[0] and dawn.title.modulate.a > 0.99,
		"the moon goes down, the sun slowly lights up the farm, and the title shows")
	dawn._tween.custom_step(0.3)
	check(took_over[0] and not get_tree().paused and dawn.root.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"then the day takes over")
	await get_tree().create_timer(dawn.FADE_OUT + 0.2).timeout
	await get_tree().process_frame
	check(not is_instance_valid(dawn), "and the dawn fades away")
	await done(day)

	day = new_day(34, 2)
	dawn = day.play_dawn()
	await get_tree().process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	dawn._input(click)
	check(dawn.is_over() and not get_tree().paused, "a click skips it")
	await done(day)

	day = new_day(35, 1)
	var forge = day.play_dawn()
	await get_tree().process_frame
	forge.set_process(false)
	var st = forge.stage
	var k = st.kratt
	check(forge.name == "Forging" and get_tree().paused and not day.can_process(),
		"day 1 opens with the forging instead of the dawn, while the game waits")
	check(not k.show_body and k.show_head and k.lifeless and k.head_shift != Vector2.ZERO,
		"at first there are only farm things and a skull on the floor")
	var forged := [false]
	forge.finished.connect(func() -> void: forged[0] = true)
	forge._process(6.0)
	check(k.show_body and k.lifeless and k.head_shift != Vector2.ZERO and not forged[0],
		"the farm things whirl together into a lifeless body, the skull still on the floor")
	forge._process(1.8)
	check(k.head_shift == Vector2.ZERO and k.head_turn == 0.0 and st.drops_landed() == 0,
		"the skull flies up onto its pole")
	forge._process(2.2)
	check(st.drops_landed() == 2 and k.lifeless and st.red() > 0.0, "drops of blood fall on it, one at a time")
	forge._process(1.4)
	check(st.drops_landed() == 3 and not k.lifeless and k.burning and st.ember() > 0.3,
		"with the third drop its eyes catch fire and it comes alive")
	forge._process(3.0)
	check(forged[0] and not get_tree().paused and not k.burning, "then it goes dark and day 1 takes over in the barn")
	await done(day)

	day = new_day(36, 1)
	forge = day.play_dawn()
	await get_tree().process_frame
	forge._input(click)
	check(forge.is_over() and not get_tree().paused, "a click skips the forging")
	day = new_day(37, 1)
	forge = day.play_dawn()
	await get_tree().process_frame
	await done(day)
	check(not get_tree().paused, "leaving the day during a cutscene never leaves the game paused")


func test_exit_hints() -> void:
	print("the way to the other screen")
	var day := new_day(29)
	var door = day.barn_door
	var barn = day.farm_barn
	var tag = door.get_node("Tag")
	day.show_map("barn")
	check(not door.hint and not tag.visible, "the barn door doesn't glow on its own")
	var water = card_for(day, "water")
	water.force_drag({"type": "card", "card": water, "job": "water"}, null)
	check(day.drag_job == "water" and door.hint, "picking up a card for the farmstead in the barn lights up the door")
	check(tag.visible and tag.text.contains("farmstead") and tag.get_global_rect().intersects(day.barn_map.get_global_rect())
		and day.barn_map.get_global_rect().encloses(tag.get_global_rect()), "with a tag on screen that says where it leads")
	day.show_map("farm")
	check(not door.hint and not barn.hint and day.spots["well"].hint, "over on the farmstead the well glows instead")
	day.show_map("barn")
	check(door.hint, "and back in the barn the door again")
	get_viewport().gui_cancel_drag()
	check(day.drag_job == "" and not door.hint and not tag.visible, "letting go of the card turns it off")
	day.show_map("farm")
	var bake = card_for(day, "bake")
	bake.force_drag({"type": "card", "card": bake, "job": "bake"}, null)
	check(barn.hint and not door.hint, "a barn card on the farmstead lights up the barn")
	get_viewport().gui_cancel_drag()
	var chop = card_for(day, "chop")
	chop.force_drag({"type": "card", "card": chop, "job": "chop"}, null)
	check(not barn.hint and not door.hint and day.spots["woodpile"].hint, "a card for this screen only lights up its work spot")
	get_viewport().gui_cancel_drag()
	var wood = card_for(day, "forest_wood")
	day.show_map("barn")
	wood.force_drag({"type": "card", "card": wood, "job": "forest_wood"}, null)
	check(door.hint, "the forest is through the door too")
	get_viewport().gui_cancel_drag()
	await done(day)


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


func test_sounds() -> void:
	print("sound effects")
	var missing := []
	for id in Sfx.SOUNDS.keys() + Sfx.LOOPS:
		for path in Sfx.paths(id):
			if not ResourceLoader.exists(path):
				missing.append(path)
	check(missing.is_empty(), "every sound file is there: %d sounds and %d loops%s" % [Sfx.SOUNDS.size(), Sfx.LOOPS.size(),
		"" if missing.is_empty() else ", missing " + str(missing)])
	var loops_ok := true
	for id in Sfx.LOOPS:
		var loop: AudioStream = Sfx.stream(id)
		loops_ok = loops_ok and loop is AudioStreamOggVorbis and loop.loop and loop.get_length() > 3.0
	check(loops_ok, "the ambience, fuse, heartbeat and dread loops load and repeat")
	var sting: AudioStream = Sfx.stream("seen_sting")
	check(sting != null and sting.get_length() > 2.0, "the one-shots load too")
	var sfx_code := FileAccess.get_file_as_string("res://scripts/sfx.gd")
	check(not sfx_code.contains("add_bus("), "Sfx adds its buses by raising bus_count, since add_bus() scrambles the web build's audio graph and mutes it")
	var sends_ok := AudioServer.get_bus_send(AudioServer.get_bus_index("Sfx")) == &"Master" \
		and AudioServer.get_bus_send(AudioServer.get_bus_index("Muffled")) == &"Sfx" \
		and AudioServer.get_bus_send(AudioServer.get_bus_index("Ambience")) == &"Master"
	check(sends_ok and AudioServer.get_bus_index("Master") == 0, "the Sfx, Muffled and Ambience buses lead to Master")

	var used := {}
	var calls := RegEx.create_from_string("play(?:\\.bind)?\\(\"([a-z_]+)\"(?: if .*? else \"([a-z_]+)\")?")
	var steps := RegEx.create_from_string("step_sound :?= \"([a-z_]+)\"")
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + file)
		for found in calls.search_all(text) + steps.search_all(text):
			for i in range(1, found.get_group_count() + 1):
				if found.get_string(i) != "":
					used[found.get_string(i)] = true
	for row in load("res://scripts/day_audio.gd").get_script_constant_map()["WORK"].values():
		used[row[0]] = true
	var forge = load("res://scripts/forging_stage.gd").new()
	for cue in forge.cues():
		used[cue[1]] = true
	forge.free()
	var stage = load("res://scripts/ladder_stage.gd").new()
	stage.loaves = 5
	stage.loaves_needed = 8
	for won in [true, false]:
		stage.success = won
		for cue in stage.sound_plan():
			used[cue[1]] = true
	stage.free()
	var unknown := []
	for id in used:
		if not Sfx.SOUNDS.has(id):
			unknown.append(id)
	var unused := []
	for id in Sfx.SOUNDS:
		if not used.has(id):
			unused.append(id)
	check(unknown.is_empty(), "the game only asks for sounds that exist%s" % ("" if unknown.is_empty() else ": " + str(unknown)))
	check(unused.is_empty(), "every sound is used somewhere%s" % ("" if unused.is_empty() else ": " + str(unused)))

	var day := new_day(41)
	var audio: Node = day.get_node_or_null("DayAudio")
	check(audio != null, "each day has its own sound node for work, the fuse, the heartbeat and the pastor's dread")
	Sfx.heard.clear()
	day.visit_time = 9999.0
	day.play_card(card_for(day, "chop"), day.spots["woodpile"])
	run_for(day, Balance.TRAVEL_OTHER_MAP + Run.job_time("chop") + 0.5)
	check(Sfx.heard.has("card_place") and Sfx.heard.has("coins") and Sfx.heard.has("map_switch") == false,
		"playing a card and getting paid for the job make sounds")
	Sfx.heard.clear()
	audio.work_tick("chop", 0.0, true)
	audio.work_tick("chop", TAU * 1.01, true)
	audio.work_tick("milk", 0.0, true)
	audio.work_tick("milk", PI * 1.01, true)
	audio.twitch_tick(0.0, 1.0, true)
	audio.twitch_tick(1.0, 1.0, false)
	check(Sfx.heard.count("work_chop") == 1 and Sfx.heard.count("work_milk") == 1 and Sfx.heard.has("kratt_twitch"),
		"each swing of the kratt's work makes a sound, and an idle kratt creaks")
	Sfx.heard.clear()
	day.pastor_arrives()
	check(Sfx.heard.has("pastor_steps") and Sfx.heard.has("seen_sting") and Sfx.heard.has("map_switch"),
		"the pastor's footsteps, and a sting when he sees the kratt")
	day.choose_option(1)
	day.pastor_leaves()
	check(Sfx.heard.has("pages") and Sfx.heard.has("pastor_leaves"), "the sermon turns pages and he walks off")
	day.pastor_arrives()
	check(day.patience_label.text == "His patience" and day.patience_bar.max_value == Balance.VISIT_PATIENCE
		and not day.sermon, "a new visit shows his patience again, not the old sermon timer")
	day.pastor_leaves()
	Sfx.heard.clear()
	day.rampage()
	day.end_day()
	check(Sfx.heard.has("rampage") and Sfx.heard.has("dusk_bell"), "a rampage crashes and the evening bell tolls")
	await done(day)

	day = new_day(42)
	Sfx.heard.clear()
	day.add_suspicion(Balance.SUSPICION_LIMIT, "")
	check(Sfx.heard.has("torches"), "the torches ending has its own sound")
	await done(day)

	Run.new_run(43)
	Run.coins = 60
	var market = load("res://scenes/market.tscn").instantiate()
	add_child(market)
	await get_tree().process_frame
	Sfx.heard.clear()
	market.buy_cows()
	check(Sfx.heard.has("coins") and Sfx.heard.has("cowbell"), "buying the cows clinks coins and rings a cowbell")
	await done(market)
