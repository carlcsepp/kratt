extends RefCounted

# --- The run ---
const DAYS := 5
const DAY_LENGTH := 120.0
const START_COINS := 0
const START_BREAD := 2
const COIN_QUOTA := 224
const LADDER_BREAD := 21
const SUSPICION_DECAY := 1

# --- Cards and the kratt ---
const HAND_SIZE := 5
const QUEUE_MAX := 3
const LEARN_FACTOR := 0.85
const MIN_JOB_TIME := 1.5
const TRAVEL_SAME_MAP := 1.0
const TRAVEL_OTHER_MAP := 2.0
const FUSE_TIMES := [20.0, 16.0, 13.0, 10.0, 8.0]
const FUSE_REFILL := 3.0
const RAMPAGE_LIMIT := 3
const SUSPICION_LIMIT := 5
const SEEN_SUSPICION := 2
const RAMPAGE_SUSPICION := 2
const SUSPICION_WATCHFUL := 3

# --- The pastor's visits ---
const VISIT_TIMES := [-1.0, 60.0, 40.0, 75.0, 50.0]
const SECOND_VISIT_TIMES := [-1.0, -1.0, -1.0, -1.0, -1.0]
const VISIT_WARNING := 12.0
const VISIT_PATIENCE := 15.0
const BRIBE_LEAVE := 2.0
const SERMON_LEAVE := 12.0
const EXCUSE_LEAVE := 1.0

# --- Looks ---
const FIELD_REGROW := 30.0

# --- Speed ---
const FAST_FORWARD := 3

# --- Night market ---
const CHARM_OFFERS := 2
const CHARM_PRICE := 16
const COW_PRICE := 20
const OVERTIME_PRICE := 3
const OVERTIME_SKILL := 5
const ROWAN_BURN := 0.7
const TESTIMONY_SUSPICION := 2
const TESTIMONY_FROM_NIGHT := 3
const SALT_SUSPICION := 1

# --- Work spots ---
const SPOTS := {
	"threshing_floor": {"name": "Threshing floor", "map": "barn", "far": false},
	"oven": {"name": "Oven", "map": "barn", "far": false},
	"workbench": {"name": "Workbench", "map": "barn", "far": false},
	"hay_pile": {"name": "Hay pile", "map": "barn", "far": false},
	"woodpile": {"name": "Woodpile", "map": "farm", "far": false},
	"well": {"name": "Well", "map": "farm", "far": false},
	"field": {"name": "Rye field", "map": "farm", "far": false},
	"forest": {"name": "Forest (far)", "map": "farm", "far": true},
	"cow_pen": {"name": "Cow pen", "map": "farm", "far": false},
}

# --- Task cards ---
const JOBS := {
	"thresh": {"title": "Thresh Rye", "spot": "threshing_floor", "kind": "Chore", "time": 8.0, "coins": 0, "bread": 0, "suspicion": 0},
	"bake": {"title": "Bake Bread", "spot": "oven", "kind": "Bake", "time": 12.0, "coins": 6, "bread": 4, "suspicion": 0},
	"mend": {"title": "Sharpen Tools", "spot": "workbench", "kind": "Chore", "time": 6.0, "coins": 3, "bread": 0, "suspicion": 0},
	"straws": {"title": "Count the Straws", "spot": "hay_pile", "kind": "Busywork", "time": 12, "coins": 0, "bread": 0, "suspicion": 0},
	"chop": {"title": "Chop Firewood", "spot": "woodpile", "kind": "Chore", "time": 7.0, "coins": 3, "bread": 0, "suspicion": 0},
	"water": {"title": "Fetch Water", "spot": "well", "kind": "Chore", "time": 5.0, "coins": 2, "bread": 0, "suspicion": 0},
	"mow": {"title": "Mow Rye", "spot": "field", "kind": "Chore", "time": 9.0, "coins": 0, "bread": 0, "suspicion": 0},
	"forest_wood": {"title": "Haul Forest Wood", "spot": "forest", "kind": "Far chore", "time": 16.0, "coins": 5, "bread": 0, "suspicion": 0},
	"steal": {"title": "Steal From the Village", "spot": "forest", "kind": "Theft", "time": 18.0, "coins": 8, "bread": 0, "suspicion": 1, "rumor": "The neighbours are missing their butter."},
	"feed": {"title": "Feed the Cows", "spot": "cow_pen", "kind": "Chore", "time": 6.0, "coins": 0, "bread": 0, "suspicion": 0},
	"milk": {"title": "Milk the Cows", "spot": "cow_pen", "kind": "Chore", "time": 30.0, "coins": 20, "bread": 0, "suspicion": 0},
}

const START_DECK := ["chop", "chop", "chop", "water", "water", "mend", "mend", "mow", "mow", "mow", "straws", "forest_wood", "steal", "straws"]

const BREAD_CHAIN := ["mow", "thresh", "bake"]

# --- Folk charms ---
const CHARMS := {
	"rowan": {"name": "Rowan Twig", "text": "The idle fuse burns 30% slower."},
	"salt": {"name": "Salt Line", "text": "When the pastor walks in on an active kratt, he leaves instantly. Increases suspicion by 1 instead of 2.", "price": 12},
	"nail": {"name": "Iron Nail", "text": "Rampages don't smash anything."},
	"horseshoe": {"name": "Horseshoe", "text": "+1 coin for every finished job."},
	"crust": {"name": "Blessed Crust", "text": "The bread ladder needs 2 fewer loaves."},
	"testimony": {"name": "Testimony", "text": "Lowers suspicion by 2. One use.", "one_use": true},
}


static func charm_price(id: String) -> int:
	return CHARMS[id].get("price", CHARM_PRICE)


static func reward_text(job: String) -> String:
	var data: Dictionary = JOBS[job]
	var parts := PackedStringArray()
	if data["coins"] > 0:
		parts.append("+%d coins" % data["coins"])
	if data["bread"] > 0:
		parts.append("+%d bread" % data["bread"])
	if data["suspicion"] > 0:
		parts.append("+%d suspicion" % data["suspicion"])
	return ", ".join(parts)
