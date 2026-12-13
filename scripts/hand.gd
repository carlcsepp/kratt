extends Control

const LIFT_SCALE := 1.32
const SPACING := 116.0
const FIT := 5
const ARC_RADIUS := 1300.0
const REST_BOTTOM := 250.0
const LIFT_BOTTOM := 244.0
const ROOM := 34.0
const SPOT_GAP := 8.0
const OVERHANG := 8.0
const SPEED := 16.0

var day: Node = null
var hovered: Control = null
var featured: Control = null
var _order: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_entered_tree.connect(_on_card_added)
	child_exiting_tree.connect(_on_card_removed)
	for child in get_children():
		_on_card_added(child)


func _on_card_added(card: Node) -> void:
	if card is Control and not _order.has(card):
		_order.append(card)
		card.position = Vector2(size.x * 0.5 - 75.0, size.y + 40.0)


func _on_card_removed(card: Node) -> void:
	_order.erase(card)
	if hovered == card:
		hovered = null
	if featured == card:
		featured = null


func cards() -> Array[Control]:
	return _order.duplicate()


func feature(card: Control) -> void:
	featured = card
	_restack()


func _process(delta: float) -> void:
	var mouse_free := is_visible_in_tree() and not get_viewport().gui_is_dragging()
	hover(card_under(get_local_mouse_position()) if mouse_free else null)
	layout(delta)


func hover(card: Control) -> void:
	if card != hovered:
		hovered = card
		if card != null:
			Sfx.play("card_hover")
		_restack()


func layout(delta: float) -> void:
	var top: Control = hovered if hovered != null else featured
	if top != null and top.get_parent() == self and top.get_index() != get_child_count() - 1:
		_restack()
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


func rest(i: int, n: int) -> Dictionary:
	var step := SPACING * minf(1.0, (FIT - 1.0) / maxf(1.0, n - 1.0))
	var angle := (float(i) - (n - 1) * 0.5) * step / ARC_RADIUS
	var bottom := Vector2(size.x * 0.5 + sin(angle) * ARC_RADIUS, REST_BOTTOM + (1.0 - cos(angle)) * ARC_RADIUS)
	return {"bottom": bottom, "turn": angle}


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


func spot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if day == null or not ("spots" in day):
		return rects
	for spot in day.spots.values():
		if not is_instance_valid(spot) or not spot.is_visible_in_tree() or spot.background:
			continue
		rects.append(spot.get_global_transform() * spot.art_rect())
	return rects


func card_under(point: Vector2) -> Control:
	if hovered != null and _order.has(hovered) and _shown_rect(hovered).grow(4.0).has_point(point):
		return hovered
	return card_at(point)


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


func _rest_transform(card: Control, place: Dictionary) -> Transform2D:
	var turn: float = place["turn"]
	var bottom: Vector2 = place["bottom"]
	return Transform2D(turn, bottom) * Transform2D(0.0, -Vector2(card.size.x * 0.5, card.size.y))


func _room(card: Control, place: Dictionary, shift: float) -> float:
	var box := _rest_transform(card, place) * Rect2(Vector2.ZERO, card.size)
	if shift < 0.0:
		return maxf(shift, minf(0.0, -OVERHANG - box.position.x))
	return minf(shift, maxf(0.0, size.x + OVERHANG - box.end.x))


func _shown_rect(card: Control) -> Rect2:
	return card.get_transform() * Rect2(Vector2.ZERO, card.size)


func _restack() -> void:
	var i := 0
	for card in _order:
		if card != hovered and card != featured and card.get_parent() == self:
			move_child(card, i)
			i += 1
	for card in [featured, hovered]:
		if card != null and card.get_parent() == self:
			move_child(card, get_child_count() - 1)
