extends Control
## The night market between days: buy task cards and folk charms, and make the kratt forget
## jobs it has learned (one level, or back to the base time), so they keep it busy longer.
## Most charms last the rest of the run; one-use charms (Temporary) work once when bought.
## The deck never runs out (played cards are shuffled back in), so the cards you buy
## decide which jobs turn up in your hand.

const Balance = preload("res://scripts/balance.gd")

@onready var title_label: Label = $Title
@onready var stats_label: Label = $Stats
@onready var offers_box: VBoxContainer = $Offers
@onready var charms_box: VBoxContainer = $Charms
@onready var owned_label: Label = $OwnedCharms
@onready var deck_info: Label = $DeckInfo
@onready var deck_box: GridContainer = $Deck
@onready var message_label: Label = $Message
@onready var start_button: Button = $StartButton

var offers: Array = []          # [{"job": String, "sold": bool}]
var charm_offers: Array = []    # [{"id": String, "sold": bool}]


func _ready() -> void:
	if Run.deck.is_empty():
		Run.new_run()
	var jobs: Array = Balance.JOBS.keys()
	for i in Balance.MARKET_OFFERS:
		offers.append({"job": jobs[Run.rng.randi_range(0, jobs.size() - 1)], "sold": false})
	var free: Array = []
	for id in Balance.CHARMS:
		if not Run.has_charm(id):
			free.append(id)
	for i in mini(Balance.CHARM_OFFERS, free.size()):
		var j := Run.rng.randi_range(0, free.size() - 1)
		charm_offers.append({"id": free[j], "sold": false})
		free.remove_at(j)
	start_button.text = "Start day %d" % (Run.day + 1)
	start_button.pressed.connect(_on_start)
	rebuild()


func next_rent() -> int:
	return Balance.RENT[clampi(Run.day, 0, Balance.RENT.size() - 1)]


func rebuild() -> void:
	title_label.text = "Night market after day %d" % Run.day
	stats_label.text = "Coins %d     Bread %d     Suspicion %d/%d     Rampages %d/%d     Rent tomorrow: %d" % [
		Run.coins, Run.bread, Run.suspicion, Balance.SUSPICION_LIMIT, Run.rampages, Balance.RAMPAGE_LIMIT, next_rent()]
	for box in [offers_box, charms_box, deck_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()

	for i in offers.size():
		var job: String = offers[i]["job"]
		var data: Dictionary = Balance.JOBS[job]
		var button := _row(offers_box, "%s   (%s, %.1f s, %s)" % [
			data["title"], Balance.place_text(data["spot"]), Run.job_time(job), Balance.reward_text(job)])
		if offers[i]["sold"]:
			button.text = "Bought"
			button.disabled = true
		else:
			button.text = "Buy (%d)" % data["price"]
			button.disabled = Run.coins < data["price"]
			button.pressed.connect(buy_card.bind(i))

	for i in charm_offers.size():
		var id: String = charm_offers[i]["id"]
		var button := _row(charms_box, "%s: %s" % [Balance.CHARMS[id]["name"], Balance.CHARMS[id]["text"]])
		if charm_offers[i]["sold"]:
			button.text = "Bought"
			button.disabled = true
		else:
			button.text = "Buy (%d)" % Balance.CHARM_PRICE
			button.disabled = Run.coins < Balance.CHARM_PRICE or (id == "temporary" and Run.suspicion == 0)
			button.pressed.connect(buy_charm.bind(i))
	var names := PackedStringArray()
	for id in Run.charms:
		names.append("%s (%s)" % [Balance.CHARMS[id]["name"], Balance.CHARMS[id]["text"]])
	owned_label.text = "Your charms: " + ("none yet" if names.is_empty() else "; ".join(names))

	var counts := {}
	for job in Run.deck:
		counts[job] = counts.get(job, 0) + 1
	for job in Balance.JOBS:
		if not counts.has(job):
			continue
		var level: int = Run.skill.get(job, 0)
		var text := "%s x%d   skill %d, %.1f s" % [Balance.JOBS[job]["title"], counts[job], level, Run.job_time(job)]
		if level > 0:
			text += " (base %.0f s)" % Balance.JOBS[job]["time"]
		var buttons := _row_buttons(deck_box, text, 2, 90)
		buttons[0].text = "-1 level (%d)" % Balance.FORGET_LEVEL_PRICE
		buttons[0].tooltip_text = "The kratt forgets one level of %s, so it takes a little longer again." % Balance.JOBS[job]["title"]
		buttons[0].disabled = level == 0 or Run.coins < Balance.FORGET_LEVEL_PRICE
		buttons[0].pressed.connect(forget_job.bind(job, false))
		buttons[1].text = "Reset (%d)" % Balance.FORGET_ALL_PRICE
		buttons[1].tooltip_text = "The kratt forgets %s completely: back to the base time." % Balance.JOBS[job]["title"]
		buttons[1].disabled = level == 0 or Run.coins < Balance.FORGET_ALL_PRICE
		buttons[1].pressed.connect(forget_job.bind(job, true))
	deck_info.text = "Your deck: %d cards, endless (played cards are shuffled back in). A job the kratt rushes through leaves it idle sooner." % Run.deck.size()


## Adds a row with a text label and a button to a container and returns the button.
func _row(box: Container, text: String) -> Button:
	return _row_buttons(box, text, 1, 130)[0]


## Adds a row with a text label and `count` buttons to a container and returns the buttons.
func _row_buttons(box: Container, text: String, count: int, button_width: int) -> Array[Button]:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 17)
	row.add_child(label)
	var buttons: Array[Button] = []
	for i in count:
		var button := Button.new()
		button.custom_minimum_size = Vector2(button_width, 0)
		if count > 1:
			button.add_theme_font_size_override("font_size", 16)
		row.add_child(button)
		buttons.append(button)
	box.add_child(row)
	return buttons


func buy_card(index: int) -> void:
	var job: String = offers[index]["job"]
	var price: int = Balance.JOBS[job]["price"]
	if offers[index]["sold"] or Run.coins < price:
		return
	Run.coins -= price
	Run.deck.append(job)
	offers[index]["sold"] = true
	message_label.text = "%s is now in your deck." % Balance.JOBS[job]["title"]
	rebuild()


func buy_charm(index: int) -> void:
	var id: String = charm_offers[index]["id"]
	if charm_offers[index]["sold"] or Run.coins < Balance.CHARM_PRICE:
		return
	if id == "temporary" and Run.suspicion == 0:
		return
	Run.coins -= Balance.CHARM_PRICE
	charm_offers[index]["sold"] = true
	if Balance.CHARMS[id].get("one_use", false):
		var before := Run.suspicion
		Run.suspicion = maxi(0, Run.suspicion - Balance.TEMPORARY_SUSPICION)
		message_label.text = "You burn the Temporary charm at the crossroads. The village forgets a little (suspicion -%d)." % (before - Run.suspicion)
	else:
		Run.charms.append(id)
		message_label.text = "You hang the %s over the barn door." % Balance.CHARMS[id]["name"]
	rebuild()


## Makes the kratt forget a job it has learned: one level, or all of it (back to the base time).
func forget_job(job: String, all: bool) -> void:
	var level: int = Run.skill.get(job, 0)
	var price: int = Balance.FORGET_ALL_PRICE if all else Balance.FORGET_LEVEL_PRICE
	if level == 0 or Run.coins < price:
		return
	var before := Run.job_time(job)
	Run.coins -= price
	Run.skill[job] = 0 if all else level - 1
	var title: String = Balance.JOBS[job]["title"]
	if all:
		message_label.text = "The kratt forgets %s completely. It takes %.1f s again." % [title, Run.job_time(job)]
	else:
		message_label.text = "The kratt forgets a little of %s: skill %d, %.1f s instead of %.1f s." % [
			title, Run.skill[job], Run.job_time(job), before]
	rebuild()


func _on_start() -> void:
	Run.day += 1
	get_tree().change_scene_to_file("res://scenes/day.tscn")
