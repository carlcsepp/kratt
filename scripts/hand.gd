extends Control
## The hand of task cards, fanned out along a gentle arc like cards held in a hand, peeking up
## from the bottom of the screen. The card under the mouse comes up, straightens and grows so it
## can be read, but never so far that it covers a work spot (it stops just below the lowest one
## above it), and its neighbours move aside to make room. Cards glide into place when they are
## drawn, played or burned. The day adds and removes the cards: this node is its hand_box.

const LIFT_SCALE := 1.32
const SPACING := 116.0          # between card middles along the fan
const FIT := 5                  # this many cards fit between the panels at full spacing (more crowd in)
const ARC_RADIUS := 1300.0      # how strongly the fan curves
const REST_BOTTOM := 250.0      # the middle card's bottom edge: the bottom of the screen (the hand is 250 tall)
const LIFT_BOTTOM := 244.0      # where the lifted card's bottom edge goes, if nothing is in the way
const ROOM := 34.0              # how far the lifted card's neighbours move aside
const SPOT_GAP := 8.0           # the lifted card stops this far below a work spot above it
const OVERHANG := 8.0           # a card never sticks out further past the ends of the hand (the panels are further)
const SPEED := 16.0             # how quickly cards glide to their places

var day: Node = null            # set by the day, for its work spots
var hovered: Control = null     # the lifted card
var featured: Control = null    # the card the tutorial points at: drawn above its neighbours
var _order: Array[Control] = [] # the cards in fan order, left to right


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_entered_tree.connect(_on_card_added)
	child_exiting_tree.connect(_on_card_removed)
	for child in get_children():
		_on_card_added(child)


func _on_card_added(card: Node) -> void:
	if card is Control and not _order.has(card):
		_order.append(card)
		card.position = Vector2(size.x * 0.5 - 75.0, size.y + 40.0)   # it rises into place


func _on_card_removed(card: Node) -> void:
	_order.erase(card)
	if hovered == card:
		hovered = null
	if featured == card:
		featured = null


func cards() -> Array[Control]:
	return _order.duplicate()


## Draws a card above its neighbours (the tutorial's example card), or none again with null.
func feature(card: Control) -> void:
	featured = card
	_restack()


func _process(delta: float) -> void:
	var mouse_free := is_visible_in_tree() and not get_viewport().gui_is_dragging()
	hover(card_under(get_local_mouse_position()) if mouse_free else null)
	layout(delta)


## Lifts a card (the one under the mouse), or none with null.
func hover(card: Control) -> void:
	if card != hovered:
		hovered = card
		_restack()


## Glides the cards toward their places: the fan, or the lifted card up with its neighbours aside.
func layout(delta: float) -> void:
	var top: Control = hovered if hovered != null else featured
	if top != null and top.get_parent() == self and top.get_index() != get_child_count() - 1:
		_restack()   # a card drawn since then went on top of it
	var n := _order.size()
	var up := _order.find(hovered) if hovered != null else -1
	var k := 1.0 - exp(-delta * SPEED)
	for i in n:
		var card := _order[i]
		var place := rest(i, n)
		var bottom: Vector2 = place["bottom"]
		var turn: float = place["turn"]
		var size_to := 1.0
		if i == up:
			bottom.y = lift_bottom(card, bottom.x)
			turn = 0.0
			size_to = LIFT_SCALE
		elif up >= 0:
			bottom.x += _room(card, place, ROOM * signf(i - up) * (1.0 if absi(i - up) == 1 else 0.6))
		card.pivot_offset = Vector2(card.size.x * 0.5, card.size.y)
		var now := card.position + card.pivot_offset
		card.position = now.lerp(bottom, k) - card.pivot_offset
		card.rotation = lerp_angle(card.rotation, turn, k)
		var grow := lerpf(card.scale.x, size_to, k)
		card.scale = Vector2(grow, grow)
		if "lifted" in card:
			card.lifted = clampf((grow - 1.0) / (LIFT_SCALE - 1.0), 0.0, 1.0)


## Where a card sits in the fan when nothing is lifted: its bottom middle, and how it leans.
func rest(i: int, n: int) -> Dictionary:
	var step := SPACING * minf(1.0, (FIT - 1.0) / maxf(1.0, n - 1.0))
	var angle := (float(i) - (n - 1) * 0.5) * step / ARC_RADIUS
	var bottom := Vector2(size.x * 0.5 + sin(angle) * ARC_RADIUS, REST_BOTTOM + (1.0 - cos(angle)) * ARC_RADIUS)
	return {"bottom": bottom, "turn": angle}


## The lifted card's bottom edge: as high as LIFT_BOTTOM, unless that would put its top over a
## work spot; then it stays just below the lowest spot above it.
func lift_bottom(card: Control, x: float) -> float:
	var height := card.size.y * LIFT_SCALE
	var half := card.size.x * LIFT_SCALE * 0.5 + 4.0
	var bottom := LIFT_BOTTOM
	for r in spot_rects():
		var left := r.position.x - global_position.x
		var right := r.end.x - global_position.x
		if right < x - half or left > x + half:
			continue
		bottom = maxf(bottom, r.end.y - global_position.y + SPOT_GAP + height)
	return bottom


## Screen rectangles of the work spots on the screen being shown (only their drawn part).
func spot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if day == null or not ("spots" in day):
		return rects
	for spot in day.spots.values():
		if not is_instance_valid(spot) or not spot.is_visible_in_tree() or spot.background:
			continue
		rects.append(spot.get_global_transform() * spot.art_rect())
	return rects


## The card under a point of the hand: the lifted card while the point is anywhere on it,
## otherwise the top card of the resting fan there.
func card_under(point: Vector2) -> Control:
	if hovered != null and _order.has(hovered) and _shown_rect(hovered).grow(4.0).has_point(point):
		return hovered
	return card_at(point)


## The top card of the resting fan at a point: cards further right lie on top, the featured card
## on all of them. It goes by the resting fan, so neighbours moving aside don't change it.
func card_at(point: Vector2) -> Control:
	var stack := _order.duplicate()
	if featured != null and stack.has(featured):
		stack.erase(featured)
		stack.append(featured)
	for j in range(stack.size() - 1, -1, -1):
		var card: Control = stack[j]
		var at_rest := _rest_transform(card, rest(_order.find(card), _order.size()))
		if Rect2(Vector2.ZERO, card.size).has_point(at_rest.affine_inverse() * point):
			return card
	return null


## A card's transform in the hand where it rests.
func _rest_transform(card: Control, place: Dictionary) -> Transform2D:
	var turn: float = place["turn"]
	var bottom: Vector2 = place["bottom"]
	return Transform2D(turn, bottom) * Transform2D(0.0, -Vector2(card.size.x * 0.5, card.size.y))


## How much of a move aside a resting card can make without sticking out past the ends of the
## hand (over the kratt panel or the deck panel) further than OVERHANG or than it already does.
func _room(card: Control, place: Dictionary, shift: float) -> float:
	var box := _rest_transform(card, place) * Rect2(Vector2.ZERO, card.size)
	if shift < 0.0:
		return maxf(shift, minf(0.0, -OVERHANG - box.position.x))
	return minf(shift, maxf(0.0, size.x + OVERHANG - box.end.x))


func _shown_rect(card: Control) -> Rect2:
	return card.get_transform() * Rect2(Vector2.ZERO, card.size)


## Draw order: the fan's order, with the featured card above it and the lifted card on top (it
## is also first to get the mouse).
func _restack() -> void:
	var i := 0
	for card in _order:
		if card != hovered and card != featured and card.get_parent() == self:
			move_child(card, i)
			i += 1
	for card in [featured, hovered]:
		if card != null and card.get_parent() == self:
			move_child(card, get_child_count() - 1)
