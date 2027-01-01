extends Node
## Takes every way between the real rooms with the real interact button, and the reset, and watches the screen on
## each frame: it must be fully dark when the room changes, never jump, and always open again.

const BIGGEST_STEP := 0.2
## [room, where the player stands, destination, spawn there]
const WAYS: Array = [
	[Ids.R1, ^"", Ids.R2, Ids.SPAWN_FROM_R1],
	[Ids.R2, ^"Spawns/from_r1", Ids.R1, Ids.SPAWN_FROM_R2],
	[Ids.R2, ^"Spawns/from_r3", Ids.R3, Ids.SPAWN_FROM_R2],
	[Ids.R2, ^"Spawns/from_r4", Ids.R4, Ids.SPAWN_FROM_R2],
	[Ids.R3, ^"Spawns/from_r2", Ids.R2, Ids.SPAWN_FROM_R3],
	[Ids.R3, ^"Spawns/from_r4", Ids.R4, Ids.SPAWN_FROM_R3],
	[Ids.R4, ^"Spawns/from_r3", Ids.R3, Ids.SPAWN_FROM_R4],
	[Ids.R4, ^"Spawns/from_r2", Ids.R2, Ids.SPAWN_FROM_R4],
	[Ids.R4, ^"Spawns/from_r5", Ids.R5, Ids.SPAWN_FROM_R4],
	[Ids.R5, ^"Spawns/from_r4", Ids.R4, Ids.SPAWN_FROM_R5],
]
const R1_SWITCH := Vector2(2120, -56)

var _checks := 0
var _failures := 0
var _watching := false
var _last_dark := 0.0
var _biggest_step := 0.0
var _dark_at_change := 0.0


func _ready() -> void:
	_run.call_deferred()


func _process(_delta: float) -> void:
	var dark := _darkness()
	if _watching:
		_biggest_step = maxf(_biggest_step, absf(dark - _last_dark))
	_last_dark = dark


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().node_added.connect(func(node: Node) -> void:
		if node.is_in_group(&"enemies"):
			node.queue_free())
	RoomTransitions.transition_completed.connect(func(_room: StringName, _spawn: StringName, _scene: TransitionRoom) -> void:
		_dark_at_change = _darkness())
	_no_shortcuts()
	WorldState.new_game()
	for flag: StringName in [Ids.R1_LAMP_STAIR, Ids.R1_LAMP_LEDGE, Ids.R1_LAMP_CELLS, Ids.R2_HOIST_SOLVED,
			Ids.R3_LEVER_RELEASED, Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH, Ids.R4_TOLLKEEPER_DEFEATED]:
		WorldState.set_flag(flag)
	get_tree().change_scene_to_file("res://scenes/rooms/r1_shallows_tutorial.tscn")
	await _frames(5)
	for way: Array in WAYS:
		await _take(way)
	await _hurry()
	print("Door fade tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


## go_to() swaps rooms in one frame. Only the fade, in travel_to(), and the return to the lamp may use it.
func _no_shortcuts() -> void:
	for dir: String in ["res://scenes/rooms", "res://scripts/rooms", "res://scripts/interactables", "res://scripts/props"]:
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() in ["gd", "tscn"]:
				_check(not FileAccess.get_file_as_string(dir.path_join(file)).contains("RoomTransitions.go_to("),
						"%s leaves no room without a fade" % file)


func _take(way: Array) -> void:
	var title := "%s to %s" % [way[0], way[2]]
	RoomTransitions.go_to(way[0], Ids.SPAWN_CHECKPOINT if way[0] in [Ids.R1, Ids.R2] else Ids.SPAWN_FROM_R4 if way[0] != Ids.R4 else Ids.SPAWN_FROM_R3)
	await _until_open()
	var room := get_tree().current_scene as TransitionRoom
	# The market door of the street opens at High Tide only.
	WorldState.tide = GameTypes.Tide.HIGH if way[0] == Ids.R3 else WorldState.tide
	await _frames(150)
	room.player.global_position = R1_SWITCH if way[1].is_empty() else (room.get_node(way[1]) as Node2D).global_position
	room.player.velocity = Vector2.ZERO
	await _frames(20)
	_watch()
	await _press(&"player_interact")
	await _arrived(title, way[2], way[3])


## The next order comes while the last fade is still opening. Nothing may get stuck in the dark.
func _hurry() -> void:
	RoomTransitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3)
	await _frames(3)
	RoomTransitions.travel_to(Ids.R3, Ids.SPAWN_FROM_R4)
	for frame: int in 120:
		if _is_in(Ids.R3):
			break
		await _frames(1)
	await _frames(1)
	_watch()
	await _press(&"player_reset")
	await _arrived("a reset in the first moment after a door", WorldState.checkpoint_room, Ids.SPAWN_CHECKPOINT)
	_check(not Respawn.is_respawning() and not RoomTransitions.is_travelling(), "nothing is left unfinished")
	await _frames(40)
	_watch()
	await _press(&"player_reset")
	await _arrived("a reset", WorldState.checkpoint_room, Ids.SPAWN_CHECKPOINT)


func _watch() -> void:
	_biggest_step = 0.0
	_dark_at_change = 0.0
	_last_dark = _darkness()
	_watching = true


func _arrived(title: String, room_id: StringName, spawn: StringName) -> void:
	var source := get_tree().current_scene
	for frame: int in 240:
		if get_tree().current_scene != source:
			break
		await _frames(1)
	var room := get_tree().current_scene as TransitionRoom
	_check(room != source and _is_in(room_id) and room.arrival_spawn_id == spawn, "%s arrives" % title)
	await _until_open()
	_watching = false
	_check(_dark_at_change > 0.99, "%s: dark when the room changes (%.2f)" % [title, _dark_at_change])
	_check(_biggest_step < BIGGEST_STEP, "%s: no jump in the fade (%.2f)" % [title, _biggest_step])
	_check(not ScreenFade.visible, "%s: the screen opens again" % title)


func _until_open() -> void:
	await _frames(3)
	for frame: int in 240:
		if not ScreenFade.visible:
			return
		await _frames(1)


func _is_in(room_id: StringName) -> bool:
	var room := get_tree().current_scene
	return room != null and room.scene_file_path.get_file().begins_with(String(room_id) + "_")


func _darkness() -> float:
	return (ScreenFade.get_child(0) as ColorRect).modulate.a if ScreenFade.visible else 0.0


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _check(passed: bool, description: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", description)
