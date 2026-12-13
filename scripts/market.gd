extends Control

const Balance = preload("res://scripts/balance.gd")
const TutorialOverlay = preload("res://scenes/tutorial_overlay.tscn")
const INK := Color(0.2, 0.13, 0.08)
const FADED := Color(0.38, 0.27, 0.18)
const LIGHT := Color(0.88, 0.8, 0.66)
const WAS := Color(0.6, 0.52, 0.42)
const NOW := Color(0.96, 0.66, 0.3)
const WARE_WIDTH := 236

@export var pictures := {}

@onready var title_label: Label = $TopBar/Title
@onready var bread_label: Label = $TopBar/Stats/Bread
@onready var suspicion_label: Label = $TopBar/Stats/Suspicion
@onready var rampage_label: Label = $TopBar/Stats/Rampages
@onready var coins_label: Label = $TopBar/CoinsPlate/Row/Coins
@onready var wares_box: HBoxContainer = $VillagePanel/Wares
@onready var owned_box: HBoxContainer = $VillagePanel/Owned
@onready var deck_info: Label = $OvertimePanel/DeckBadge/Info
@onready var jobs_box: GridContainer = $OvertimePanel/Jobs
@onready var message_label: Label = $OvertimePanel/Message
@onready var start_button: Button = $StartButton

var charm_offers: Array = []
var cows_sold := false
var tutorial: CanvasLayer = null


func _ready() -> void:
	if Run.deck.is_empty():
		Run.new_run()
	Sfx.ambience("market")
	var free: Array = []
	for id in Balance.CHARMS:
		if not Run.has_charm(id) and not Balance.CHARMS[id].get("one_use", false):
			free.append(id)
	for i in mini(Balance.CHARM_OFFERS, free.size()):
		var j := Run.rng.randi_range(0, free.size() - 1)
		charm_offers.append({"id": free[j], "sold": false})
		free.remove_at(j)
	if Run.day >= Balance.TESTIMONY_FROM_NIGHT:
		for id in Balance.CHARMS:
			if Balance.CHARMS[id].get("one_use", false):
				charm_offers.append({"id": id, "sold": false})
	start_button.text = "Start day %d" % (Run.day + 1)
	start_button.pressed.connect(_on_start)
	rebuild()
	if Run.tutorial_wanted("market"):
		start_tutorial()


func start_tutorial() -> CanvasLayer:
	tutorial = TutorialOverlay.instantiate()
	add_child(tutorial)
	tutorial.skip_pressed.connect(Run.set_tutorials_on.bind(false))
	tutorial.tour_finished.connect(_on_tutorial_finished)
	tutorial.start_tour([
		{"targets": [$VillagePanel],
			"text": "Charms help you for the rest of the run. Cows give milk worth %d coins the day after you feed them." % Balance.JOBS["milk"]["coins"]},
		{"targets": [$OvertimePanel],
			"text": "Overtime work: pay the kratt to practise a job and it does it faster. Faster jobs get more done, but it wants its next order sooner."},
		{"targets": [[$TopBar/Stats, $TopBar/CoinsPlate], start_button], "next": "Got it",
			"text": "The manor lord wants %d coins on the evening of day %d. Start the next day when you're ready." % [Run.coin_quota(), Balance.DAYS]},
	])
	return tutorial


func _on_tutorial_finished(skipped: bool) -> void:
	if not skipped:
		Run.mark_tutorial_seen("market")
	tutorial.queue_free()
	tutorial = null


func known_jobs() -> Array:
	var jobs: Array = []
	for job in Balance.JOBS:
		var from_deck := Run.deck.has(job)
		var brought := Balance.BREAD_CHAIN.has(job)
		var cows: bool = Run.cows and Balance.JOBS[job]["spot"] == "cow_pen"
		if from_deck or brought or cows:
			jobs.append(job)
	return jobs


func rebuild() -> void:
	title_label.text = "The night market"
	bread_label.text = "%d/%d" % [Run.bread, Run.ladder_bread()]
	suspicion_label.text = "%d/%d" % [Run.suspicion, Balance.SUSPICION_LIMIT]
	rampage_label.text = "%d/%d" % [Run.rampages, Balance.RAMPAGE_LIMIT]
	coins_label.text = "%d/%d" % [Run.coins, Run.coin_quota()]
	for box in [wares_box, owned_box, jobs_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()

	for i in charm_offers.size():
		var id: String = charm_offers[i]["id"]
		var charm: Dictionary = Balance.CHARMS[id]
		var sold: bool = charm_offers[i]["sold"]
		var button := _ware(id, charm["name"], charm["text"], Balance.charm_price(id), sold)
		if not sold:
			button.disabled = Run.coins < Balance.charm_price(id) or (id == "testimony" and Run.suspicion == 0)
			button.pressed.connect(buy_charm.bind(i))
	if not Run.cows or cows_sold:
		var button := _ware("cows", "Two cows",
			"A pen on the farmstead. Feed them, and the next day they give milk: %d coins." % Balance.JOBS["milk"]["coins"],
			Balance.COW_PRICE, cows_sold)
		if not cows_sold:
			button.disabled = Run.coins < Balance.COW_PRICE
			button.pressed.connect(buy_cows)
	owned_box.add_child(_label("Your charms:" if not Run.charms.is_empty() else "Your charms: none yet", 15, INK))
	for id in Run.charms:
		var picture := _picture(id, 34)
		picture.tooltip_text = "%s: %s" % [Balance.CHARMS[id]["name"], Balance.CHARMS[id]["text"]]
		picture.mouse_filter = Control.MOUSE_FILTER_STOP
		owned_box.add_child(picture)

	var counts := {}
	for job in Run.deck:
		counts[job] = counts.get(job, 0) + 1
	for job in known_jobs():
		var level: int = Run.skill.get(job, 0)
		var title: String = Balance.JOBS[job]["title"]
		var text := "%s x%d · skill %d" % [title, counts[job], level] if counts.has(job) else "%s · skill %d" % [title, level]
		var button := _job_row(text, Balance.JOBS[job]["time"], Run.job_time(job))
		if fastest(job):
			button.text = "Fastest"
			button.disabled = true
		else:
			button.text = "+%d skill (%d)" % [Balance.OVERTIME_SKILL, Balance.OVERTIME_PRICE]
			button.tooltip_text = "Overtime on %s: %.1f s, then %.1f s." % [title, Run.job_time(job), time_after_overtime(job)]
			button.disabled = Run.coins < Balance.OVERTIME_PRICE
			button.pressed.connect(overtime.bind(job))
	deck_info.text = "Your deck: %d cards" % Run.deck.size()


func _ware(id: String, ware_name: String, text: String, price: int, sold: bool) -> Button:
	var tile := VBoxContainer.new()
	tile.custom_minimum_size = Vector2(WARE_WIDTH, 0)
	tile.add_theme_constant_override("separation", 2)
	var picture := _picture(id, 100)
	if sold:
		picture.modulate = Color(1, 1, 1, 0.35)
	tile.add_child(picture)
	var title := _label(ware_name, 19, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(title)
	var small := _label(text, 14, FADED)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	small.custom_minimum_size = Vector2(WARE_WIDTH, 40)
	tile.add_child(small)
	var button := Button.new()
	button.theme_type_variation = &"WoodButton"
	button.custom_minimum_size = Vector2(150, 42)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 17)
	button.text = "Bought" if sold else "Buy · %d coins" % price
	button.disabled = sold
	tile.add_child(button)
	wares_box.add_child(tile)
	return button


func _picture(id: String, height: int) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = pictures.get(id)
	picture.custom_minimum_size = Vector2(height, height)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _job_row(text: String, was: float, now: float) -> Button:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(491, 26)
	row.add_theme_constant_override("separation", 6)
	var label := _label(text, 15, LIGHT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var faster := now < was - 0.05
	var before := _label("%.1f s  →" % was if faster else "", 15, WAS)
	before.name = "Was"
	row.add_child(before)
	var after := _label("%.1f s" % now, 15, NOW if faster else LIGHT)
	after.name = "Now"
	after.custom_minimum_size = Vector2(46, 0)
	after.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(after)
	var button := Button.new()
	button.theme_type_variation = &"WoodButtonSmall"
	button.custom_minimum_size = Vector2(86, 26)
	row.add_child(button)
	jobs_box.add_child(row)
	return button


func _label(text: String, font_size: int, color := Color(-1, 0, 0)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	if color.r >= 0.0:
		label.add_theme_color_override("font_color", color)
	return label


func buy_charm(index: int) -> void:
	var id: String = charm_offers[index]["id"]
	if charm_offers[index]["sold"] or Run.coins < Balance.charm_price(id):
		return
	if id == "testimony" and Run.suspicion == 0:
		return
	Run.coins -= Balance.charm_price(id)
	charm_offers[index]["sold"] = true
	Sfx.play("coins")
	Sfx.play("relief" if id == "testimony" else "charm")
	if id == "testimony":
		var before := Run.suspicion
		Run.suspicion = maxi(0, Run.suspicion - Balance.TESTIMONY_SUSPICION)
		message_label.text = "A neighbour swears the kratt is only a scarecrow (suspicion -%d)." % (before - Run.suspicion)
	else:
		Run.charms.append(id)
		if id == "salt":
			message_label.text = "You pour a line of salt across the farm gate."
		else:
			message_label.text = "You hang the %s over the barn door." % Balance.CHARMS[id]["name"]
	rebuild()


func buy_cows() -> void:
	if Run.cows or Run.coins < Balance.COW_PRICE:
		return
	Run.coins -= Balance.COW_PRICE
	Sfx.play("coins")
	Sfx.play("cowbell")
	Run.cows = true
	cows_sold = true
	message_label.text = "The cows will be in their pen on the farmstead tomorrow."
	rebuild()


func fastest(job: String) -> bool:
	return Run.job_time(job) <= Balance.MIN_JOB_TIME


func time_after_overtime(job: String) -> float:
	var level: int = Run.skill.get(job, 0) + Balance.OVERTIME_SKILL
	return maxf(Balance.MIN_JOB_TIME, Balance.JOBS[job]["time"] * pow(Balance.LEARN_FACTOR, level))


func overtime(job: String) -> void:
	if Run.coins < Balance.OVERTIME_PRICE or fastest(job):
		return
	var was := Run.job_time(job)
	Run.coins -= Balance.OVERTIME_PRICE
	Sfx.play("coins")
	Sfx.play("overtime")
	Run.skill[job] = Run.skill.get(job, 0) + Balance.OVERTIME_SKILL
	message_label.text = "The kratt works overtime on %s: it took %.1f s, now %.1f s." % [Balance.JOBS[job]["title"], was, Run.job_time(job)]
	rebuild()


func _on_start() -> void:
	Run.day += 1
	get_tree().change_scene_to_file("res://scenes/day.tscn")
