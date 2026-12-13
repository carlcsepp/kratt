extends Control

const Balance = preload("res://scripts/balance.gd")

const ORANGE := Color(0.91, 0.35, 0.05)
const INK := Color(0.2, 0.13, 0.07)

@export var pictures := {}


func _ready() -> void:
	Sfx.ambience("title")
	Sfx.play("end_win" if Run.won else "end_lose")
	$Title.text = Run.end_title if Run.end_title != "" else "The end"
	if Run.won:
		$Title.add_theme_color_override("font_color", ORANGE)
	$Reason.text = Run.end_reason
	$Counts/Coins/Label.text = "%d/%d" % [Run.coins, Run.coin_quota()]
	$Counts/Bread/Label.text = "%d/%d" % [Run.bread, Run.ladder_bread()]
	$Counts/Suspicion/Label.text = "%d/%d" % [Run.suspicion, Balance.SUSPICION_LIMIT]
	$Counts/Rampages/Label.text = "%d/%d" % [Run.rampages, Balance.RAMPAGE_LIMIT]
	$Days.text = "Day %d of %d · %d jobs done" % [Run.day, Balance.DAYS, Run.jobs_done]
	var items: Array = Run.charms.duplicate()
	if Run.cows:
		items.append("cows")
	for id in items:
		$Items.add_child(_item(id))
	$NoItems.visible = items.is_empty()
	$Again.pressed.connect(_on_again)
	$TitleButton.pressed.connect(_on_title)


func _item(id: String) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(100, 0)
	box.add_theme_constant_override("separation", 2)
	box.tooltip_text = "Two cows in a pen on the farmstead." if id == "cows" else Balance.CHARMS[id]["text"]
	var picture := TextureRect.new()
	picture.texture = pictures.get(id)
	picture.custom_minimum_size = Vector2(84, 84)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var label := Label.new()
	label.text = "Two cows" if id == "cows" else Balance.CHARMS[id]["name"]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box


func _on_again() -> void:
	Run.new_run()
	get_tree().change_scene_to_file("res://scenes/day.tscn")


func _on_title() -> void:
	get_tree().change_scene_to_file("res://scenes/title.tscn")
