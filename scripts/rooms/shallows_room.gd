extends TransitionRoom

const R1_SCENE := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2_SCENE := "res://scenes/rooms/r2_shallows_hub.tscn"
const R3_SCENE := "res://scenes/rooms/r3_flooded_street.tscn"
const R4_SCENE := "res://scenes/rooms/r4_market_entrance.tscn"
const R5_SCENE := "res://scenes/rooms/r5_sunken_archive.tscn"

# Keep the optional chest open across room changes and checkpoint recovery.
static var hub_chest_opened: bool = false


func _enter_tree() -> void:
	# The playable rooms can be launched directly during development.
	RoomTransitions.register_room(Ids.R1, R1_SCENE)
	RoomTransitions.register_room(Ids.R2, R2_SCENE)
	RoomTransitions.register_room(Ids.R3, R3_SCENE)
	RoomTransitions.register_room(Ids.R4, R4_SCENE)
	RoomTransitions.register_room(Ids.R5, R5_SCENE)


func _ready() -> void:
	WorldState.state_reset.connect(_clear_room_progress)
	RoomTransitions.transition_completed.connect(_align_camera)


func _clear_room_progress() -> void:
	hub_chest_opened = false


func _align_camera(_room_id: StringName, _spawn_id: StringName, room: TransitionRoom) -> void:
	if room == self:
		var camera: Camera2D = get_viewport().get_camera_2d()
		if camera:
			camera.align()
