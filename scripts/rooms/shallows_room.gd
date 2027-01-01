extends TransitionRoom

const RoomCamera = preload("res://scripts/world/room_camera.gd")
const CAPTIONS: Array[String] = ["Status", "Hint", "Locks", "Message", "EnemyLabel"]
const R1_SCENE := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2_SCENE := "res://scenes/rooms/r2_shallows_hub.tscn"
const R3_SCENE := "res://scenes/rooms/r3_flooded_street.tscn"
const R4_SCENE := "res://scenes/rooms/r4_market_entrance.tscn"
const R5_SCENE := "res://scenes/rooms/r5_sunken_archive.tscn"


func _enter_tree() -> void:
	# The playable rooms can be launched directly during development.
	RoomTransitions.register_room(Ids.R1, R1_SCENE)
	RoomTransitions.register_room(Ids.R2, R2_SCENE)
	RoomTransitions.register_room(Ids.R3, R3_SCENE)
	RoomTransitions.register_room(Ids.R4, R4_SCENE)
	RoomTransitions.register_room(Ids.R5, R5_SCENE)


func _ready() -> void:
	# The rooms explain themselves with light and shape. The props' captions are for test scenes.
	for caption in CAPTIONS:
		for label: CanvasItem in find_children(caption, "Control"):
			label.hide()
	RoomTransitions.transition_completed.connect(_align_camera)


func _show_prompt(label: RichTextLabel, message: String) -> void:
	label.prompt_text = message
	label.visible = not message.is_empty()


func _ferry_prompt(destination: String) -> String:
	if Rules.are_r4_locks_open():
		return "{interact} · Ferry to " + destination
	return _ferry_requirement()


## Both docks describe the same puzzle, even when the player returns via R3.
func _ferry_requirement() -> String:
	if WorldState.has_flag(Ids.R4_SWITCH_HIGH):
		return "Needs SW1"
	if WorldState.has_flag(Ids.R4_SWITCH_LOW):
		return "Needs Tide Sigil"
	return "Both locks needed"


func _align_camera(_room_id: StringName, _spawn_id: StringName, room: TransitionRoom) -> void:
	if room == self:
		var camera := get_viewport().get_camera_2d() as RoomCamera
		if camera:
			camera.snap()
