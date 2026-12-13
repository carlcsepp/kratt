extends Button
## A screen name in the top bar (Barn / Farmstead). It only shows where you are: the day presses
## the one for the screen being shown, which lights it up. It can't be clicked or hovered; the
## barn door and the barn on the map lead to the other screen (map_exit.gd).

@export var map_id := "barn"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
