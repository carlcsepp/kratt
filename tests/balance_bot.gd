extends Node
## Plays whole runs with a simple strategy, to see how the numbers in balance.gd play out.
##   godot --headless --path . res://tests/balance_bot.tscn -- runs=20
##   godot --headless --path . res://tests/balance_bot.tscn -- runs=20 sloppy=0.3
## With sloppy=X the bot forgets to hide the kratt from the pastor on that share of his visits.
## The bot keeps the queue full (but keeps a place for the bread's next step while bread is under
## way), disguises the kratt before the pastor comes,
## bribes, talks or makes an excuse, and buys charms (and the cows, early on) at the market.
## A real player can do better (or worse).

const Balance = preload("res://scripts/balance.gd")

var runs := 10
var sloppy := 0.0          # chance per visit that the bot forgets to hide the kratt
var forgot := false        # forgetting this visit
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	Run.testing = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			runs = int(arg.substr(5))
		elif arg.begins_with("sloppy="):
			sloppy = float(arg.substr(7))
	rng.seed = 99
	await get_tree().process_frame
	var wins := 0
	var reasons := {}
	for seed_value in range(1, runs + 1):
		var lines: Array = await play_run(seed_value)
		if Run.won:
			wins += 1
		reasons[Run.end_title] = reasons.get(Run.end_title, 0) + 1
		print("run %d: %s (reached day %d)" % [seed_value, Run.end_title, Run.day])
		for line in lines:
			print("    ", line)
	print("\nwins: %d of %d" % [wins, runs])
	for title in reasons:
		print("  %s: %d" % [title, reasons[title]])
	get_tree().quit()


func play_run(seed_value: int) -> Array:
	Run.new_run(seed_value)
	var lines: Array = []
	while not Run.ended:
		var day = load("res://scenes/day.tscn").instantiate()
		add_child(day)
		day.set_process(false)
		var idle := 0.0
		while day.running:
			bot_turn(day)
			if not day.is_working():
				idle += 0.1
			day.step(0.1)
		lines.append("day %d: jobs %d, coins %d (earned %d), bread %d, suspicion %d, rampages %d, idle %d s, deck %d" % [
			Run.day, day.day_jobs, Run.coins, day.day_coins, Run.bread, Run.suspicion, Run.rampages, roundi(idle), Run.deck.size()])
		day.queue_free()
		await get_tree().process_frame
		if Run.ended:
			break
		if Run.day >= Balance.DAYS:
			if Run.bread >= Run.ladder_bread():
				Run.finish(true, "Free at last", "")
			else:
				Run.finish(false, "The ladder was too short", "")
			break
		var market = load("res://scenes/market.tscn").instantiate()
		add_child(market)
		await get_tree().process_frame
		bot_market(market)
		lines.append("  market: coins %d, charms %s%s" % [Run.coins, ", ".join(PackedStringArray(Run.charms)), ", cows" if Run.cows else ""])
		market.queue_free()
		await get_tree().process_frame
		Run.day += 1
	return lines


func score(day: Node, job: String) -> float:
	var data: Dictionary = Balance.JOBS[job]
	# once tonight's rent is safe, bread for the ladder counts for more than coins
	var loaf := 4.0 if Run.coins >= Run.rent_today() else 1.5
	var value: float = data["coins"] + data["bread"] * loaf
	var step: int = Balance.BREAD_CHAIN.find(job)
	if step >= 0 and step == day.rye_step and step < Balance.BREAD_CHAIN.size() - 1:
		value += 2.0 * loaf    # a step towards a Bake Bread card
	if job == "feed" and Run.day < Balance.DAYS:
		value += 12.0          # milk tomorrow
	if data["suspicion"] > 0 and Run.suspicion >= 2:
		value -= 20.0
	if not forgot and Balance.SPOTS[data["spot"]]["far"] and day.visit_state == "none" and day.visit_time - day.elapsed < 25.0:
		value += 10.0
	return value


func bot_turn(day: Node) -> void:
	if day.visit_state == "none" and day.elapsed < 1.0:
		forgot = false
	if day.visit_state == "coming" and day.elapsed < day.visit_time - Balance.VISIT_WARNING + 0.15:
		forgot = rng.randf() < sloppy      # decided once, when the warning comes
	if not forgot and day.visit_state == "coming" and not day.disguised and not day.kratt_hidden() and day.elapsed >= day.visit_time - 2.5:
		day.toggle_disguise()
	if day.visit_state == "here":
		if day.visit_leave < 0.0:
			# the long sermon is only safe while the kratt stays away for longer than he talks
			var away_for := 0.0
			if day.kratt_hidden() and not day.disguised and not day.current.is_empty():
				away_for = day.current["dur"] - day.current["work_t"]
			var sermon_safe: bool = not day.seen_this_visit and away_for > Balance.SERMON_LEAVE + 1.0
			if sermon_safe and Run.suspicion >= 1:
				day.choose_option(1)
			elif Run.bread >= 1 and (Run.bread > Run.ladder_bread() - 4 or Run.suspicion >= 2):
				day.choose_option(0)
			elif sermon_safe:
				day.choose_option(1)
			elif Run.bread >= 1:
				day.choose_option(0)
			else:
				day.choose_option(2)
		return
	if day.disguised and day.visit_state == "gone":
		day.toggle_disguise()
	# while bread is under way, the last place in the queue is kept for the next step's card
	var bread_on: bool = day.rye_step > 0 or day._doing(Balance.BREAD_CHAIN[0])
	for attempt in 3:
		if day.order_count() >= Balance.QUEUE_MAX:
			return
		var best = null
		var best_score := -999.0
		for card in day.hand_box.get_children():
			if card.is_queued_for_deletion():
				continue
			if not day.can_play_card(card, day.spots[Balance.JOBS[card.job]["spot"]]):
				continue
			var step_card: bool = card.extra and Balance.BREAD_CHAIN.has(card.job)
			if bread_on and not step_card and day.order_count() >= Balance.QUEUE_MAX - 1:
				continue
			var s := score(day, card.job)
			if s > best_score:
				best_score = s
				best = card
		if best == null:
			return
		day.play_card(best, day.spots[Balance.JOBS[best.job]["spot"]])


func bot_market(market: Node) -> void:
	# the cows pay back in a day or two of milk, so only early on, and not with the rent at risk
	if not Run.cows and Run.day <= 2 and Run.coins >= Balance.COW_PRICE + 4:
		market.buy_cows()
	for i in market.charm_offers.size():
		var id: String = market.charm_offers[i]["id"]
		if id == "testimony" and Run.suspicion < 2:
			continue
		if Run.coins >= Balance.CHARM_PRICE and id in ["rowan", "nail", "horseshoe", "salt", "testimony"]:
			market.buy_charm(i)
