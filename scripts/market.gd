extends Control
## The night market between days: buy task cards and folk charms, and make the kratt forget
## jobs it has learned (one level, or back to the base time), so they keep it busy longer.
## Most charms last the rest of the run; one-use charms (Temporary) work once when bought.
## The deck never runs out (played cards are shuffled back in), so the cards you buy
## decide which jobs turn up in your hand.
## On the first night a short tutorial points out the three sections.

const Balance = preload("res://scripts/balance.gd")
const TutorialOverlay = preload("res://scenes/tutorial_overlay.tscn")

@onready var title_label: Label = $TopBar/Title
@onready var stats_label: Label = $TopBar/Stats
@onready var coins_label: Label = $TopBar/CoinsPlate/Coins
@onready var offers_box: VBoxContainer = $CardsPanel/Offers
@onready var charms_box: VBoxContainer = $CharmsPanel/Charms
@onready var owned_label: Label = $CharmsPanel/OwnedCharms
@onready var deck_info: Label = $ForgetPanel/DeckBadge/Info
@onready var deck_box: GridContainer = $ForgetPanel/Deck
@onready var message_label: Label = $ForgetPanel/Message
@onready var start_button: Button = $StartButton

var offers: Array = []          # [{"job": String, "sold": bool}]
var charm_offers: Array = []    # [{"id": String, "sold": bool}]
var tutorial: CanvasLayer = null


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
	if Run.tutorial_wanted("market"):
		start_tutorial()


## The first night's tour of the market.
func start_tutorial() -> CanvasLayer:
	tutorial = TutorialOverlay.instantiate()
	add_child(tutorial)
	tutorial.skip_pressed.connect(Run.set_tutorials_on.bind(false))
	tutorial.tour_finished.connect(_on_tutorial_finished)
	tutorial.start_tour([
		{"targets": [$CardsPanel],
			"text": "The night market. Task cards you buy here go into your deck, so you'll draw those jobs more often. Long jobs keep the kratt busy; others pay better."},
		{"targets": [$CharmsPanel],
			"text": "Folk charms help you for the rest of the run, like a slower fuse or a kratt the pastor doesn't notice. Temporary is the odd one: it takes away %d suspicion, once." % Balance.TEMPORARY_SUSPICION},
		{"targets": [$ForgetPanel],
			"text": "Make the kratt forget a job it has learned. A forgotten job takes longer again, so it keeps the kratt busy for longer. Good for fillers like Count the Straws."},
		{"targets": [[$TopBar/Stats, $TopBar/CoinsPlate], start_button], "next": "Got it",
			"text": "The rent goes up every day (%d tomorrow). When you're done here, start the next day." % next_rent()},
	])
	return tutorial


func _on_tutorial_finished(skipped: bool) -> void:
	if not skipped:
		Run.mark_tutorial_seen("market")
	tutorial.queue_free()
	tutorial = null


func next_rent() -> int:
	return Balance.RENT[clampi(Run.day, 0, Balance.RENT.size() - 1)]


func rebuild() -> void:
	title_label.text = "Night market after day %d" % Run.day
	stats_label.text = "Bread %d   Suspicion %d/%d   Rampages %d/%d\nRent tomorrow: %d coins" % [
		Run.bread, Run.suspicion, Balance.SUSPICION_LIMIT, Run.rampages, Balance.RAMPAGE_LIMIT, next_rent()]
	coins_label.text = "Coins %d" % Run.coins
	for box in [offers_box, charms_box, deck_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()

	for i in offers.size():
		var job: String = offers[i]["job"]
		var data: Dictionary = Balance.JOBS[job]
		var button := _offer_row(data["title"], "%s, %.1f s, %s" % [
			Balance.place_text(data["spot"]), Run.job_time(job), Balance.reward_text(job)],
			("%d coin" if data["price"] == 1 else "%d coins") % data["price"])
		if offers[i]["sold"]:
			button.text = "Bought"
			button.disabled = true
		else:
			button.text = "Buy"
			button.disabled = Run.coins < data["price"]
			button.pressed.connect(buy_card.bind(i))

	for i in charm_offers.size():
		var id: String = charm_offers[i]["id"]
		var button := _charm_row(Balance.CHARMS[id]["name"], Balance.CHARMS[id]["text"])
		if charm_offers[i]["sold"]:
			button.text = "Bought"
			button.disabled = true
		else:
			button.text = "Buy %d" % Balance.CHARM_PRICE
			button.disabled = Run.coins < Balance.CHARM_PRICE or (id == "temporary" and Run.suspicion == 0)
			button.pressed.connect(buy_charm.bind(i))
	var names := PackedStringArray()
	for id in Run.charms:
		names.append(Balance.CHARMS[id]["name"])
	owned_label.text = "Your charms: " + ("none yet" if names.is_empty() else ", ".join(names))

	var counts := {}
	for job in Run.deck:
		counts[job] = counts.get(job, 0) + 1
	for job in Balance.JOBS:
		if not counts.has(job):
			continue
		var level: int = Run.skill.get(job, 0)
		var text := "%s x%d   skill %d, %.1f s" % [Balance.JOBS[job]["title"], counts[job], level, Run.job_time(job)]
		var buttons := _forget_row(text)
		buttons[0].text = "-1 level (%d)" % Balance.FORGET_LEVEL_PRICE
		buttons[0].tooltip_text = "The kratt forgets one level of %s, so it takes a little longer again." % Balance.JOBS[job]["title"]
		buttons[0].disabled = level == 0 or Run.coins < Balance.FORGET_LEVEL_PRICE
		buttons[0].pressed.connect(forget_job.bind(job, false))
		buttons[1].text = "Reset (%d)" % Balance.FORGET_ALL_PRICE
		buttons[1].tooltip_text = "The kratt forgets %s completely: back to the base time (%.0f s)." % [Balance.JOBS[job]["title"], Balance.JOBS[job]["time"]]
		buttons[1].disabled = level == 0 or Run.coins < Balance.FORGET_ALL_PRICE
		buttons[1].pressed.connect(forget_job.bind(job, true))
	deck_info.text = "Your deck: %d cards, endless" % Run.deck.size()


## A task card for sale: its name and details, a price tag and a Buy button (returned).
func _offer_row(title: String, details: String, price: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var text := VBoxContainer.new()
	text.custom_minimum_size = Vector2(228, 50)
	text.add_theme_constant_override("separation", -2)
	text.add_child(_label(title, 19))
	var small := _label(details, 13, Color(0.38, 0.27, 0.18))
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.custom_minimum_size = Vector2(228, 0)
	text.add_child(small)
	row.add_child(text)
	row.add_child(_gap(12))
	var tag := Panel.new()
	tag.custom_minimum_size = Vector2(103, 41)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tag_style := StyleBoxFlat.new()
	tag_style.bg_color = Color(0.816, 0.694, 0.51)
	tag_style.border_color = Color(0.5, 0.37, 0.22)
	tag_style.set_border_width_all(1)
	tag.add_theme_stylebox_override("panel", tag_style)
	var price_label := _label(price, 17)
	price_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(price_label)
	row.add_child(tag)
	row.add_child(_gap(62))
	var button := Button.new()
	button.theme_type_variation = &"WoodButton"
	button.custom_minimum_size = Vector2(102, 41)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 17)
	row.add_child(button)
	offers_box.add_child(row)
	return button


## A charm for sale: its name and what it does, and a Buy button (returned).
func _charm_row(charm_name: String, text: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(320, 52)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -2)
	words.add_child(_label(charm_name, 19))
	var small := _label(text, 14, Color(0.38, 0.27, 0.18))
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.custom_minimum_size = Vector2(320, 0)
	words.add_child(small)
	row.add_child(words)
	var button := Button.new()
	button.theme_type_variation = &"WoodButton"
	button.custom_minimum_size = Vector2(88, 48)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 16)
	row.add_child(button)
	charms_box.add_child(row)
	return button


## A job in the deck with its "-1 level" and "Reset" buttons (returned).
func _forget_row(text: String) -> Array[Button]:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(491, 28)
	row.add_theme_constant_override("separation", 6)
	var label := _label(text, 15, Color(0.88, 0.8, 0.66))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var buttons: Array[Button] = []
	for i in 2:
		var button := Button.new()
		button.theme_type_variation = &"WoodButtonSmall"
		button.custom_minimum_size = Vector2(86 if i == 0 else 78, 28)
		row.add_child(button)
		buttons.append(button)
	deck_box.add_child(row)
	return buttons


func _label(text: String, font_size: int, color := Color(-1, 0, 0)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	if color.r >= 0.0:
		label.add_theme_color_override("font_color", color)
	return label


func _gap(width: int) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(width, 0)
	return gap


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
