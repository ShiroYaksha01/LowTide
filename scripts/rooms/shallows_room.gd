extends TransitionRoom

const R1_SCENE := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2_SCENE := "res://scenes/rooms/r2_shallows_hub.tscn"


func _enter_tree() -> void:
	# The playable rooms can be launched directly during development.
	RoomTransitions.register_room(Ids.R1, R1_SCENE)
	RoomTransitions.register_room(Ids.R2, R2_SCENE)
