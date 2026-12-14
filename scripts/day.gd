extends Control

const Balance = preload("res://scripts/balance.gd")
const CardScene = preload("res://scenes/card.tscn")
const DayTutorial = preload("res://scripts/day_tutorial.gd")
const DawnScene = preload("res://scenes/dawn.tscn")
const ForgingScene = preload("res://scenes/forging.tscn")
const DayAudio = preload("res://scripts/day_audio.gd")

signal card_played(job: String)
signal job_finished(job: String)
signal rampaged(spot_id: String)
signal suspicion_raised(amount: int)
signal visit_warning(number: int)
signal pastor_arrived

const ORANGE := Color(0.91, 0.35, 0.05)
const FUSE_CALM := Color(0.2, 0.13, 0.07)
const DECK_INK := Color(0.2, 0.13, 0.07)
const DECK_LIT := Color(0.62, 0.24, 0.07)
const STEP_NEXT := ["Mow Rye to make bread", "Rye mown: thresh it next", "Threshed: Bake Bread next"]
const STEP_DOING := ["Mowing: Thresh Rye next", "Threshing: Bake Bread next", "Baking the bread"]
const STEP_SMASHED := ["Field smashed till tomorrow", "Threshing floor smashed", "Oven smashed till tomorrow"]

@onready var barn_map: Control = $Maps/BarnMap
@onready var farm_map: Control = $Maps/FarmMap
@onready var kratt: Control = $Maps/BarnMap/Kratt
@onready var pastor: Control = $Maps/FarmMap/Pastor
@onready var scarecrow_point: Control = $Maps/FarmMap/ScarecrowPoint
@onready var barn_exit: Control = $Maps/BarnMap/ExitPoint
@onready var farm_exit: Control = $Maps/FarmMap/BarnDoorPoint
@onready var barn_door: TextureButton = $Maps/BarnMap/Door
@onready var farm_barn: TextureButton = $Maps/FarmMap/Barn
@onready var day_label: Label = $TopBar/DayLabel
@onready var clock_label: Label = $TopBar/ClockLabel
@onready var barn_tab: Button = $TopBar/BarnTab
@onready var farm_tab: Button = $TopBar/FarmTab
@onready var timeline: Control = $TopBar/Timeline
@onready var coins_label: Label = $TopBar/Coins
@onready var bread_label: Label = $TopBar/Bread
@onready var suspicion_label: Label = $TopBar/Suspicion
@onready var rampage_label: Label = $TopBar/Rampages
@onready var status_label: Label = $Bottom/KrattPanel/Status
@onready var slot_labels: Array = [$Bottom/KrattPanel/Slots/Slot1/Text, $Bottom/KrattPanel/Slots/Slot2/Text, $Bottom/KrattPanel/Slots/Slot3/Text]
@onready var fuse_bar: ProgressBar = $Bottom/KrattPanel/FuseBar
@onready var fuse_label: Label = $Bottom/KrattPanel/FuseLabel
@onready var disguise_button: Button = $Bottom/KrattPanel/DisguiseButton
@onready var hand_box: Control = $Bottom/Hand
@onready var deck_label: Label = $Bottom/DeckPanel/DeckLabel
@onready var rye_text: Label = $Bottom/DeckPanel/Rye/Text
@onready var rye_icons: Array[TextureRect] = [$Bottom/DeckPanel/Rye/From, $Bottom/DeckPanel/Rye/Mid, $Bottom/DeckPanel/Rye/To]
@onready var cow_row: Control = $Bottom/DeckPanel/Cows
@onready var cow_text: Label = $Bottom/DeckPanel/Cows/Text
@onready var dialogue: Control = $Dialogue
@onready var dialogue_line: Label = $Dialogue/Line
@onready var option_buttons: Array = [$Dialogue/Options/Bribe, $Dialogue/Options/Sermon, $Dialogue/Options/Excuse]
@onready var patience_bar: ProgressBar = $Dialogue/Patience
@onready var patience_label: Label = $Dialogue/PatienceLabel
@onready var banner: Label = $Banner
@onready var evening_panel: Control = $Evening
@onready var evening_text: Label = $Evening/Text
@onready var evening_button: Button = $Evening/Continue

var spots := {}
var spot_parts := {}
var draw_pile: Array[String] = []
var discard: Array[String] = []
var next_cards: Array[String] = []
var rye_step: int:
	get:
		return Run.rye_step
	set(value):
		Run.rye_step = value
var played: Array[String] = []
var orders: Array = []
var current := {}
var elapsed := 0.0
var running := false
var fuse := 0.0
var day_started := false
var disguised := false
var kratt_map := "barn"
var kratt_feet := Vector2.ZERO
var kratt_spot := ""
var walk := {}
var visit_time := 60.0
var pastor_today := true
var visit_state := "none"
var visit_wait := 0.0
var visit_leave := -1.0
var sermon := false
var visit_number := 1
var seen_this_visit := false
var shown_map := "barn"
var banner_time := 0.0
var fuse_burning_style := false
var day_coins := 0
var day_bread := 0
var day_jobs := 0
var day_suspicion := 0
var fast := false
var field_mowed_at := -1.0
var drag_job := ""
var tutorial: Node = null


func _ready() -> void:
	if Run.deck.is_empty():
		Run.new_run()
	for map in [barn_map, farm_map]:
		for child in map.get_children():
			if child.has_method("is_work_spot"):
				spots[child.spot_id] = child
				spot_parts[child.spot_id] = spot_parts.get(child.spot_id, []) + [child]
				child.day = self
	barn_door.day = self
	farm_barn.day = self
	disguise_button.pressed.connect(toggle_disguise)
	for i in option_buttons.size():
		option_buttons[i].pressed.connect(choose_option.bind(i))
	evening_button.pressed.connect(_on_evening_continue)
	hand_box.day = self
	add_child(DayAudio.new())
	start_day()
	if not Run.testing:
		play_dawn()


func play_dawn() -> CanvasLayer:
	Sfx.ambience("")
	var cutscene: CanvasLayer = (ForgingScene if Run.day == 1 else DawnScene).instantiate()
	add_child(cutscene)
	cutscene.finished.connect(_after_dawn)
	cutscene.play(Run.day)
	return cutscene


func _after_dawn() -> void:
	Sfx.ambience("day")
	if DayTutorial.wanted():
		start_tutorial()


func start_tutorial() -> Node:
	if tutorial != null:
		tutorial.queue_free()
	tutorial = DayTutorial.new()
	tutorial.name = "Tutorial"
	add_child(tutorial)
	tutorial.start(self)
	return tutorial


func start_day() -> void:
	elapsed = 0.0
	running = true
	fuse = Run.fuse_today()
	day_started = false
	orders.clear()
	current = {}
	walk = {}
	disguised = false
	day_coins = 0
	day_bread = 0
	day_jobs = 0
	day_suspicion = 0
	field_mowed_at = -1.0
	visit_time = Run.visit_today()
	pastor_today = visit_time >= 0.0
	visit_state = "none"
	visit_leave = -1.0
	sermon = false
	visit_number = 1
	seen_this_visit = false
	pastor.visible = false
	dialogue.visible = false
	evening_panel.visible = false
	hand_box.visible = true
	for id in spots:
		smash_spot(id, false)
	for part in spot_parts.get("cow_pen", []):
		part.visible = Run.cows
	for card in hand_box.get_children():
		hand_box.remove_child(card)
		card.queue_free()
	draw_pile = Run.shuffled_deck()
	discard.clear()
	played.clear()
	next_cards.clear()
	if rye_step > 0:
		next_cards.append(Balance.BREAD_CHAIN[rye_step])
	if Run.cows:
		next_cards.append("feed")
		if Run.milk_today():
			next_cards.append("milk")
	fill_hand()
	kratt.mode = "normal"
	kratt.visible = true
	place_kratt("barn", spots["threshing_floor"].work_point())
	kratt_spot = ""
	show_map("barn")
	var due := "%d coins due tonight" % Run.coin_quota() if Run.day >= Balance.DAYS else "%d coins due on day %d" % [Run.coin_quota(), Balance.DAYS]
	show_banner("%s%s" % [due, "" if pastor_today else " · nobody visits today"])
	update_ui()


func _process(delta: float) -> void:
	var speed := time_speed()
	fast = speed > 1
	for i in speed:
		step(delta)
	if banner_time > 0.0:
		banner_time -= delta
		if banner_time <= 0.0:
			banner.visible = false


func time_speed() -> int:
	if not running or not Input.is_action_pressed("fast_forward"):
		return 1
	if visit_state == "here" and visit_leave < 0.0:
		return 1
	return Balance.FAST_FORWARD


func step(delta: float) -> void:
	if not running:
		return
	if day_started:
		elapsed += delta
	update_walk(delta)
	update_orders(delta)
	update_fuse(delta)
	if not running:
		return
	update_visit(delta)
	if not running:
		return
	update_ui()
	if elapsed >= Balance.DAY_LENGTH:
		end_day()


# --- cards ---

func draw_card() -> void:
	if hand_box.get_child_count() >= Balance.HAND_SIZE:
		return
	var job := _next_extra()
	var extra := job != ""
	if not extra:
		job = _draw_playable()
		if job == "":
			return
	_add_card(job, extra)
	if day_started:
		Sfx.play("card_draw")


func give_card(job: String) -> void:
	if spot_smashed(job):
		next_cards.append(job)
	else:
		_add_card(job, true)


func _add_card(job: String, extra: bool) -> void:
	var card = CardScene.instantiate()
	card.setup(job)
	card.extra = extra
	hand_box.add_child(card)


func _next_extra() -> String:
	for i in next_cards.size():
		if not spot_smashed(next_cards[i]):
			var job: String = next_cards[i]
			next_cards.remove_at(i)
			return job
	return ""


func _draw_playable() -> String:
	for attempt in 2:
		for i in range(draw_pile.size() - 1, -1, -1):
			if can_draw(draw_pile[i]):
				var job: String = draw_pile[i]
				draw_pile.remove_at(i)
				return job
		refill_draw_pile()
	return ""


func can_draw(job: String) -> bool:
	if spot_smashed(job):
		return false
	if job == Balance.BREAD_CHAIN[0]:
		if rye_step != 0 or _doing(job):
			return false
		for card in hand_box.get_children():
			if card.job == job and not card.is_queued_for_deletion():
				return false
	return true


func spot_smashed(job: String) -> bool:
	return spots[Balance.JOBS[job]["spot"]].smashed


func refill_draw_pile() -> void:
	var refill := Run.shuffled(discard)
	discard.clear()
	if refill.is_empty() and draw_pile.is_empty():
		refill = Run.shuffled_deck()
		if refill.is_empty():
			var starter: Array[String] = []
			starter.assign(Balance.START_DECK)
			refill = Run.shuffled(starter)
	draw_pile.append_array(refill)


func fill_hand() -> void:
	for i in Balance.HAND_SIZE:
		if hand_box.get_child_count() >= Balance.HAND_SIZE:
			return
		draw_card()


func order_count() -> int:
	return orders.size() + (0 if current.is_empty() else 1)


func can_play_card(card: Variant, spot: Variant) -> bool:
	if not running or visit_state == "here":
		return false
	if card == null or not is_instance_valid(card) or card.get_parent() != hand_box:
		return false
	if spot.smashed or Balance.JOBS[card.job]["spot"] != spot.spot_id:
		return false
	return order_count() < Balance.QUEUE_MAX


func play_card(card: Variant, spot: Variant) -> bool:
	if not can_play_card(card, spot):
		return false
	var job: String = card.job
	orders.append({"job": job, "spot": spot.spot_id})
	played.append(card.job)
	if not card.extra:
		discard.append(card.job)
	day_started = true
	hand_box.remove_child(card)
	card.queue_free()
	draw_card()
	update_ui()
	card_played.emit(job)
	Sfx.play("card_place")
	return true


# --- the kratt ---

func map_node(id: String) -> Control:
	return barn_map if id == "barn" else farm_map


func place_kratt(map_id: String, feet: Vector2) -> void:
	if kratt.get_parent() != map_node(map_id):
		kratt.reparent(map_node(map_id), false)
	kratt_map = map_id
	kratt_feet = feet
	kratt.position = feet - Vector2(kratt.size.x * 0.5, kratt.size.y)


func exit_point(map_id: String) -> Vector2:
	var marker: Control = barn_exit if map_id == "barn" else farm_exit
	return marker.position


func walk_to(map_id: String, feet: Vector2, duration: float) -> void:
	var legs: Array = []
	if map_id == kratt_map:
		legs.append({"map": map_id, "from": kratt_feet, "to": feet, "dur": duration})
	else:
		legs.append({"map": kratt_map, "from": kratt_feet, "to": exit_point(kratt_map), "dur": duration * 0.5})
		legs.append({"map": map_id, "from": exit_point(map_id), "to": feet, "dur": duration * 0.5})
	walk = {"legs": legs, "i": 0, "t": 0.0}


func update_walk(delta: float) -> void:
	if walk.is_empty():
		return
	var legs: Array = walk["legs"]
	var leg: Dictionary = legs[walk["i"]]
	walk["t"] += delta
	var k := clampf(walk["t"] / maxf(leg["dur"], 0.01), 0.0, 1.0)
	var from: Vector2 = leg["from"]
	place_kratt(leg["map"], from.lerp(leg["to"], k))
	if k >= 1.0:
		walk["i"] += 1
		walk["t"] = 0.0
		if walk["i"] >= legs.size():
			walk = {}


func travel_time(spot_id: String) -> float:
	if spot_id == kratt_spot:
		return 0.3
	var spot_map: String = Balance.SPOTS[spot_id]["map"]
	return Balance.TRAVEL_SAME_MAP if spot_map == kratt_map else Balance.TRAVEL_OTHER_MAP


func begin_travel() -> void:
	var spot_id: String = current["spot"]
	current["phase"] = "travel"
	current["t"] = 0.0
	current["travel"] = travel_time(spot_id)
	walk_to(Balance.SPOTS[spot_id]["map"], spots[spot_id].work_point(), current["travel"])
	kratt_spot = ""


func update_orders(delta: float) -> void:
	if disguised:
		return
	if current.is_empty():
		if orders.is_empty():
			return
		var next: Dictionary = orders.pop_front()
		current = {"job": next["job"], "spot": next["spot"], "work_t": 0.0, "dur": Run.job_time(next["job"])}
		begin_travel()
		return
	if current["phase"] == "travel":
		current["t"] += delta
		if current["t"] >= current["travel"]:
			current["phase"] = "work"
			kratt_spot = current["spot"]
			if Balance.SPOTS[current["spot"]]["far"]:
				kratt.visible = false
				Sfx.play("forest_far")
	else:
		current["work_t"] += delta
		if current["work_t"] >= current["dur"]:
			finish_order()


func finish_order() -> void:
	var job: String = current["job"]
	var spot_id: String = current["spot"]
	var data: Dictionary = Balance.JOBS[job]
	var coins: int = data["coins"]
	if Run.has_charm("horseshoe"):
		coins += 1
	var bread: int = data["bread"]
	Run.coins += coins
	Run.bread += bread
	Run.skill[job] = Run.skill.get(job, 0) + 1
	Run.jobs_done += 1
	day_coins += coins
	day_bread += bread
	day_jobs += 1
	Sfx.reward(coins, bread)
	current = {}
	kratt.visible = true
	var bits := PackedStringArray()
	if coins > 0:
		bits.append("+%d coins" % coins)
	if bread > 0:
		bits.append("+%d bread" % bread)
	if job == Balance.BREAD_CHAIN[rye_step]:
		rye_step = (rye_step + 1) % Balance.BREAD_CHAIN.size()
		if rye_step > 0:
			var follow: String = Balance.BREAD_CHAIN[rye_step]
			give_card(follow)
			Sfx.play("card_chain")
			bits.append("%s next" % Balance.JOBS[follow]["title"])
	if job == "feed":
		Run.cows_fed_day = Run.day
		bits.append("milk tomorrow")
	if bits.is_empty():
		bits.append("done")
	popup(spot_id, ", ".join(bits))
	fill_hand()
	for card in hand_box.get_children():
		card.refresh()
	if spot_id == "field":
		field_mowed_at = elapsed
	if data["suspicion"] > 0:
		add_suspicion(data["suspicion"], data.get("rumor", "Someone noticed."))
	job_finished.emit(job)


func is_working() -> bool:
	return not disguised and not current.is_empty()


func kratt_hidden() -> bool:
	if disguised:
		return true
	return not current.is_empty() and current["phase"] == "work" and Balance.SPOTS[current["spot"]]["far"]


func toggle_disguise() -> void:
	if not running:
		return
	if disguised:
		if visit_state == "here":
			show_banner("Not while the pastor is watching!")
			return
		disguised = false
		kratt.mode = "normal"
		Sfx.play("disguise", -3.0)
		if not current.is_empty():
			begin_travel()
		show_banner("Back to work.")
	else:
		if not current.is_empty() and current["phase"] == "work" and Balance.SPOTS[current["spot"]]["far"]:
			show_banner("The kratt is far away. Nobody can see it.")
			return
		disguised = true
		kratt.visible = true
		kratt.mode = "scarecrow"
		Sfx.play("disguise")
		var trip := Balance.TRAVEL_SAME_MAP if kratt_map == "farm" else Balance.TRAVEL_OTHER_MAP
		walk_to("farm", scarecrow_point.position, trip)
		kratt_spot = ""
		show_banner("The kratt poses as a scarecrow. It can't work, so its fuse burns.")
	update_ui()


# --- idle fuse and rampage ---

func update_fuse(delta: float) -> void:
	if not day_started:
		return
	if is_working():
		fuse = minf(Run.fuse_today(), fuse + Balance.FUSE_REFILL * delta)
	else:
		var rate := Balance.ROWAN_BURN if Run.has_charm("rowan") else 1.0
		fuse -= delta * rate
		if fuse <= 0.0:
			rampage()


func rampage() -> void:
	fuse = Run.fuse_today()
	Run.rampages += 1
	Sfx.play("kratt_kills" if Run.rampages >= Balance.RAMPAGE_LIMIT else "rampage")
	var message := "RAMPAGE! The kratt ran out of work and went wild"
	var target := rampage_target()
	if target != "" and Run.has_charm("nail"):
		message = "RAMPAGE! The iron nail held: nothing was smashed"
		target = ""
	if target != "":
		smash_spot(target, true)
		var kept: Array = []
		for order in orders:
			if order["spot"] != target:
				kept.append(order)
		orders = kept
		if not current.is_empty() and current["spot"] == target:
			current = {}
		var burned := 0
		for card in hand_box.get_children():
			if Balance.JOBS[card.job]["spot"] == target:
				hand_box.remove_child(card)
				card.queue_free()
				burned += 1
		fill_hand()
		if burned > 0:
			Sfx.play("card_burn")
		var spot_name: String = Balance.SPOTS[target]["name"]
		message = "RAMPAGE! The kratt smashed the %s" % spot_name.to_lower()
		if burned > 0:
			message += " and burned %d of its cards" % burned
		popup(target, "SMASHED")
	if disguised:
		disguised = false
		kratt.mode = "normal"
		if visit_state == "here" and not seen_this_visit:
			seen_this_visit = true
			add_suspicion(Balance.SEEN_SUSPICION, "The pastor saw the scarecrow come alive!")
			if not running:
				return
	show_banner("%s. Rampage %d of %d." % [message, Run.rampages, Balance.RAMPAGE_LIMIT])
	if Run.rampages >= Balance.RAMPAGE_LIMIT:
		running = false
		Run.finish(false, "The kratt killed you", "It ran out of work for the third time, and this time it came for you.")
		return
	rampaged.emit(target)
	add_suspicion(Balance.RAMPAGE_SUSPICION, "")


func rampage_target() -> String:
	if kratt_spot != "" and can_smash(kratt_spot):
		return kratt_spot
	var nearest := ""
	var nearest_distance := INF
	for id in spots:
		if not can_smash(id):
			continue
		var distance := kratt_feet.distance_to(spots[id].work_point())
		if Balance.SPOTS[id]["map"] != kratt_map:
			distance += 100000.0
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = id
	return nearest


func can_smash(spot_id: String) -> bool:
	return spots[spot_id].visible and not spots[spot_id].smashed and not Balance.SPOTS[spot_id]["far"]


func smash_spot(spot_id: String, on: bool) -> void:
	for part in spot_parts[spot_id]:
		part.set_smashed(on)


func add_suspicion(amount: int, message: String) -> void:
	if amount <= 0:
		return
	day_suspicion += amount
	Run.suspicion = mini(Balance.SUSPICION_LIMIT, Run.suspicion + amount)
	if message != "":
		show_banner("%s  Suspicion +%d." % [message, amount])
	if Run.suspicion >= Balance.SUSPICION_LIMIT and running:
		running = false
		Sfx.play("torches")
		Run.finish(false, "The villagers came with torches",
			"Someone told the village about your kratt.")
		return
	Sfx.play("suspicion")
	suspicion_raised.emit(amount)


# --- the pastor's visit ---

func update_visit(delta: float) -> void:
	if not pastor_today:
		return
	if visit_state == "none":
		if elapsed >= visit_time - Balance.VISIT_WARNING:
			visit_state = "coming"
			Sfx.play("bell_far")
			if visit_number == 1:
				show_banner("The pastor is coming! Send the kratt far away, or disguise it.")
			else:
				show_banner("The pastor is coming back! Hide the kratt again.")
			visit_warning.emit(visit_number)
	elif visit_state == "coming":
		if elapsed >= visit_time:
			pastor_arrives()
	elif visit_state == "gone":
		schedule_second_visit()
	elif visit_state == "here":
		if not seen_this_visit and not kratt_hidden():
			pastor_sees_kratt()
			if not running:
				return
		if visit_leave >= 0.0:
			visit_leave -= delta
			if sermon:
				show_sermon_time()
			if visit_leave <= 0.0:
				pastor_leaves()
		else:
			visit_wait += delta
			patience_bar.value = Balance.VISIT_PATIENCE - visit_wait
			if visit_wait >= Balance.VISIT_PATIENCE:
				add_suspicion(1, "The pastor got tired of waiting and walked off, frowning.")
				if running:
					pastor_leaves()


func schedule_second_visit() -> void:
	if visit_number != 1 or Run.suspicion < Balance.SUSPICION_WATCHFUL:
		return
	var at: float = Balance.SECOND_VISIT_TIMES[clampi(Run.day - 1, 0, Balance.SECOND_VISIT_TIMES.size() - 1)]
	if at < 0.0:
		return
	at = maxf(at, elapsed + Balance.VISIT_WARNING + 3.0)
	if at > Balance.DAY_LENGTH - 8.0:
		return
	visit_number = 2
	visit_time = at
	visit_state = "none"
	seen_this_visit = false


func pastor_arrives() -> void:
	visit_state = "here"
	visit_wait = 0.0
	visit_leave = -1.0
	sermon = false
	seen_this_visit = false
	pastor.visible = true
	Sfx.play("pastor_steps")
	show_map("farm")
	dialogue.visible = true
	hand_box.visible = false
	patience_label.text = "His patience"
	patience_bar.max_value = Balance.VISIT_PATIENCE
	patience_bar.value = Balance.VISIT_PATIENCE
	for button in option_buttons:
		button.disabled = false
	option_buttons[0].disabled = Run.bread < 1
	var line := "\"Good day! I was on my way to the manor and thought I would look in on you.\""
	if visit_number == 2:
		line = "\"Me again. I couldn't stop thinking about your farm, so I came back to have a look.\""
	if disguised:
		line = "\"Good day! I was on my way to the manor. Is that a new scarecrow in your field?\""
	dialogue_line.text = line
	if not kratt_hidden():
		pastor_sees_kratt()
	if visit_state == "here" and running:
		pastor_arrived.emit()


func pastor_sees_kratt() -> void:
	seen_this_visit = true
	if Run.has_charm("salt"):
		Run.charms.erase("salt")
		Sfx.play("salt")
		pastor_leaves()
		add_suspicion(Balance.SALT_SUSPICION, "The salt line held: the pastor walked in on the kratt and left at once.")
		return
	var where := "in the barn" if kratt_map == "barn" else "in the yard"
	dialogue_line.text = "\"...Lord have mercy. What is that thing %s?\"" % where
	Sfx.play("seen_sting")
	add_suspicion(Balance.SEEN_SUSPICION, "The pastor saw the kratt %s!" % where)


func choose_option(index: int) -> void:
	if visit_state != "here" or visit_leave >= 0.0:
		return
	if index == 0:
		if Run.bread < 1:
			return
		Run.bread -= 1
		Sfx.play("bread")
		visit_leave = Balance.BRIBE_LEAVE
		dialogue_line.text = "\"Bless you, that smells wonderful!\" He tucks the loaf under his arm and turns to go."
	elif index == 1:
		visit_leave = Balance.SERMON_LEAVE
		sermon = true
		show_sermon_time()
		Sfx.play("pages")
		if seen_this_visit:
			dialogue_line.text = "You talk about Sunday's sermon for a long, long time. He nods along, but his eyes keep drifting to the barn."
		else:
			Run.suspicion = maxi(0, Run.suspicion - 1)
			Sfx.play("relief")
			dialogue_line.text = "You talk about Sunday's sermon for a long, long time. He seems pleased with you. Keep the kratt hidden until he goes."
	else:
		visit_leave = Balance.EXCUSE_LEAVE
		dialogue_line.text = "\"A sick cow, you say?\" He doesn't look convinced."
		add_suspicion(1, "The pastor didn't believe your excuse.")
	for button in option_buttons:
		button.disabled = true
	update_ui()


func show_sermon_time() -> void:
	patience_label.text = "Sermon %d s" % ceili(maxf(visit_leave, 0.0))
	patience_bar.max_value = Balance.SERMON_LEAVE
	patience_bar.value = maxf(visit_leave, 0.0)


func pastor_leaves() -> void:
	Sfx.play("pastor_leaves")
	visit_state = "gone"
	visit_leave = -1.0
	sermon = false
	pastor.visible = false
	dialogue.visible = false
	hand_box.visible = true
	show_banner("The pastor has gone. Back to work!")


# --- evening ---

func end_day() -> void:
	running = false
	pastor.visible = false
	dialogue.visible = false
	hand_box.visible = true
	var last := Run.day >= Balance.DAYS
	if last and Run.coins < Run.coin_quota():
		Sfx.play("thrown_off")
		Run.finish(false, "Thrown off the farm",
			"On the evening of day %d you had %d coins, but the manor lord wanted %d. He took the farm." % [Run.day, Run.coins, Run.coin_quota()])
		return
	var forgotten := 0
	var note := ""
	if Run.day < Balance.DAYS:
		if day_suspicion == 0:
			forgotten = mini(Run.suspicion, Balance.SUSPICION_DECAY)
			Run.suspicion -= forgotten
			if forgotten > 0:
				note = " (%d forgotten overnight)" % forgotten
		else:
			note = " (the village is talking)"
	var head := "You have the %d coins for the manor lord." % Run.coin_quota() if last \
		else "Day %d is over. The manor lord wants %d coins on day %d." % [Run.day, Run.coin_quota(), Balance.DAYS]
	evening_text.text = "%s\nToday: %d jobs, +%d coins, +%d bread.\nYou have %d/%d coins and %d/%d bread.\nSuspicion %d/%d%s · rampages %d/%d" % [
		head, day_jobs, day_coins, day_bread, Run.coins, Run.coin_quota(), Run.bread, Run.ladder_bread(),
		Run.suspicion, Balance.SUSPICION_LIMIT, note, Run.rampages, Balance.RAMPAGE_LIMIT]
	evening_button.text = "Go to the night market" if Run.day < Balance.DAYS else "Face the last night"
	evening_panel.visible = true
	Sfx.play("dusk_bell")
	banner.visible = false
	banner_time = 0.0
	update_ui()


func _on_evening_continue() -> void:
	if Run.day < Balance.DAYS:
		get_tree().change_scene_to_file("res://scenes/market.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ladder_night.tscn")


func field_state() -> String:
	if not current.is_empty() and current["spot"] == "field" and current.get("phase", "") == "work" and not disguised:
		return "half" if current["work_t"] > current["dur"] * 0.5 else ""
	if field_mowed_at >= 0.0:
		var since := elapsed - field_mowed_at
		if since < Balance.FIELD_REGROW:
			return "cut"
		if since < Balance.FIELD_REGROW * 2.0:
			return "half"
	return ""


# --- screen and HUD ---

func show_map(id: String) -> void:
	if id != shown_map:
		Sfx.play("map_switch")
	shown_map = id
	barn_map.visible = id == "barn"
	farm_map.visible = id == "farm"
	barn_tab.set_pressed_no_signal(id == "barn")
	farm_tab.set_pressed_no_signal(id == "farm")
	update_exit_hints()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		if data is Dictionary and data.get("type", "") == "card":
			set_drag_job(data["job"])
	elif what == NOTIFICATION_DRAG_END:
		set_drag_job("")


func set_drag_job(job: String) -> void:
	drag_job = job
	update_exit_hints()


func update_exit_hints() -> void:
	var to := ""
	if drag_job != "":
		var map_id: String = Balance.SPOTS[Balance.JOBS[drag_job]["spot"]]["map"]
		if map_id != shown_map:
			to = map_id
	barn_door.set_hint(to == "farm")
	farm_barn.set_hint(to == "barn")


func show_banner(text: String) -> void:
	banner.text = text
	banner.visible = true
	banner_time = 4.5


func popup(spot_id: String, text: String) -> void:
	var spot: Control = spots[spot_id]
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", ORANGE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.get_parent().add_child(label)
	label.position = spot.position + Vector2(10, -6)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 36.0, 1.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.4)
	tween.tween_callback(label.queue_free)


func _doing(job: String) -> bool:
	if not current.is_empty() and current["job"] == job:
		return true
	for order in orders:
		if order["job"] == job:
			return true
	return false


func update_ui() -> void:
	var left := maxf(0.0, Balance.DAY_LENGTH - elapsed)
	day_label.text = "Day %d of %d" % [Run.day, Balance.DAYS]
	clock_label.text = "%d:%02d left today" % [floori(left / 60.0), floori(left) % 60]
	if fast:
		clock_label.text = "%d:%02d left   >> x%d" % [floori(left / 60.0), floori(left) % 60, Balance.FAST_FORWARD]
	clock_label.modulate = Color(1.0, 0.62, 0.3) if fast else Color.WHITE
	coins_label.text = "%d/%d" % [Run.coins, Run.coin_quota()]
	coins_label.tooltip_text = "Coins / due on the evening of day %d" % Balance.DAYS
	bread_label.text = "%d/%d" % [Run.bread, Run.ladder_bread()]
	suspicion_label.text = "%d/%d" % [Run.suspicion, Balance.SUSPICION_LIMIT]
	rampage_label.text = "%d/%d" % [Run.rampages, Balance.RAMPAGE_LIMIT]
	timeline.now = clampf(elapsed / Balance.DAY_LENGTH, 0.0, 1.0)
	timeline.visit_at = -1.0 if visit_state == "gone" or not pastor_today else visit_time / Balance.DAY_LENGTH
	var who := "Pastor" if visit_number == 1 else "Pastor again"
	timeline.visit_text = who + " (here)" if visit_state == "here" else who
	timeline.queue_redraw()
	farm_tab.text = "Farmstead !" if visit_state == "coming" or visit_state == "here" else "Farmstead"

	var shown: Array = []
	if not current.is_empty():
		shown.append(current)
	shown.append_array(orders)
	for i in slot_labels.size():
		var text := "%d. empty" % (i + 1)
		if i < shown.size():
			var order: Dictionary = shown[i]
			text = "%d. %s" % [i + 1, Balance.JOBS[order["job"]]["title"]]
			if i == 0 and not current.is_empty():
				if disguised:
					text += "\non hold"
				elif current["phase"] == "travel":
					text += "\nwalking there"
				else:
					text += "\n%.1f s left" % maxf(0.0, current["dur"] - current["work_t"])
			else:
				text += "\n%.1f s" % Run.job_time(order["job"])
		slot_labels[i].text = text

	if disguised:
		status_label.text = "Disguised as a scarecrow. Not working!"
	elif current.is_empty() and not day_started:
		status_label.text = "Waiting for its first order. The fuse starts then."
	elif current.is_empty():
		status_label.text = "Idle! Give it an order."
	else:
		var job_title: String = Balance.JOBS[current["job"]]["title"]
		var spot_name: String = Balance.SPOTS[current["spot"]]["name"]
		if current["phase"] == "travel":
			status_label.text = "Walking to the %s" % spot_name.to_lower()
		elif Balance.SPOTS[current["spot"]]["far"]:
			status_label.text = "Away: %s (%.0f s)" % [job_title, current["dur"] - current["work_t"]]
		else:
			status_label.text = "%s at the %s" % [job_title, spot_name.to_lower()]
	kratt.burning = day_started and not is_working()
	kratt.heat = 1.0 - fuse / Run.fuse_today()
	kratt.working = is_working() and current["phase"] == "work"
	fuse_bar.max_value = Run.fuse_today()
	fuse_bar.value = fuse
	fuse_label.text = "%d s" % ceili(fuse)
	var burning_now := day_started and not is_working()
	if burning_now != fuse_burning_style:
		fuse_burning_style = burning_now
		var fill := StyleBoxFlat.new()
		fill.bg_color = ORANGE if burning_now else FUSE_CALM
		fill.set_border_width_all(2)
		fill.border_color = Color(0.07, 0.05, 0.035)
		fill.set_corner_radius_all(5)
		fuse_bar.add_theme_stylebox_override("fill", fill)
	disguise_button.text = "Back to work" if disguised else "Disguise as scarecrow"
	disguise_button.disabled = not running

	if spots.has("field"):
		for part in spot_parts["field"]:
			part.set_state(field_state())

	for id in spots:
		var info := PackedStringArray()
		if spots[id].smashed:
			info.append("Smashed until tomorrow")
		for i in shown.size():
			if shown[i]["spot"] == id:
				if i == 0 and not current.is_empty():
					if Balance.SPOTS[id]["far"] and current["phase"] == "work" and not disguised:
						info.append("#1 kratt away, %.0f s" % (current["dur"] - current["work_t"]))
					else:
						info.append("#1 " + ("on hold" if disguised else "working"))
				else:
					info.append("#%d waiting" % (i + 1))
		for part in spot_parts[id]:
			part.set_info("\n".join(info))

	var step_job: String = Balance.BREAD_CHAIN[rye_step]
	var step_down := spot_smashed(step_job)
	if step_down:
		rye_text.text = STEP_SMASHED[rye_step]
	elif _doing(step_job):
		rye_text.text = STEP_DOING[rye_step]
	else:
		rye_text.text = STEP_NEXT[rye_step]
	var lit := rye_step > 0 and not step_down
	rye_text.add_theme_color_override("font_color", DECK_LIT if lit else DECK_INK)
	for i in rye_icons.size():
		rye_icons[i].self_modulate = DECK_LIT if lit and i == rye_step else DECK_INK
	cow_row.visible = Run.cows
	if Run.cows:
		var fed_today := Run.cows_fed_day == Run.day
		var pen_down: bool = spots["cow_pen"].smashed
		if pen_down:
			cow_text.text = "Pen smashed till tomorrow"
		elif fed_today:
			cow_text.text = "Fed: milk tomorrow"
		elif Run.milk_today() and not played.has("milk"):
			cow_text.text = "Milk them today"
		else:
			cow_text.text = "Feed today, milk tomorrow"
		cow_text.add_theme_color_override("font_color", DECK_LIT if not pen_down and (fed_today or Run.milk_today()) else DECK_INK)
