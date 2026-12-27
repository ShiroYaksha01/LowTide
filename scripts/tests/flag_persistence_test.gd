extends Node
## LT-051: persistent puzzle flags live in WorldState and survive room transitions.
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/flag_persistence_test.tscn
##
## A room is rebuilt from its .tscn every time the player walks back into it, so a mechanism's
## "I am open" state cannot live on the node or on its room script. It has to be read back out
## of WorldState in _ready(). These tests open each mechanism, throw the room away exactly as
## a transition does, rebuild it, and check it came back open.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const R3 := "res://scenes/rooms/r3_flooded_street.tscn"
const R4 := "res://scenes/rooms/r4_market_entrance.tscn"

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null

	await _test_hub_chest_persists()
	await _test_new_game_closes_the_hub_chest()
	await _test_new_game_shuts_the_loaded_hub_chest()
	await _test_r3_handle_chest_persists()
	await _test_every_room_rebuilds_clean()

	print("LT-051 flag persistence: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## The optional hub chest is the one mechanism whose open state used to live on a static var
## instead of in WorldState. Opening it must set a flag, and the flag must reopen it.
func _test_hub_chest_persists() -> void:
	WorldState.new_game()
	var room: TransitionRoom = await _load(R2)
	var chest: Interactable = room.get_node("Chest")
	_check(not WorldState.has_flag(Ids.R2_CHEST_OPENED), "a new game starts with the hub chest shut")
	_check(chest.can_interact(), "and the shut chest can be opened")

	chest.interact()
	await _frames(2)
	_check(WorldState.has_flag(Ids.R2_CHEST_OPENED), "opening the hub chest records a WorldState flag")

	# Leaving and coming back rebuilds the room from disk.
	await _unload(room)
	room = await _load(R2)
	chest = room.get_node("Chest")
	_check(not chest.can_interact(), "the rebuilt hub chest is still open")
	_check(chest.get_node("Hint").text == "Opened", "and still presents itself as opened")
	_check(is_equal_approx(chest.get_node("Lid").rotation, deg_to_rad(-62)), "with its lid still raised")
	await _unload(room)


## The flag belongs to WorldState, so new_game() must clear it on its own, with no room alive
## to hear state_reset and no caller having to remember a second line.
func _test_new_game_closes_the_hub_chest() -> void:
	WorldState.set_flag(Ids.R2_CHEST_OPENED)
	WorldState.new_game()
	await _frames(1)
	_check(not WorldState.has_flag(Ids.R2_CHEST_OPENED),
			"new_game() closes the hub chest with no room in the tree")

	var room: TransitionRoom = await _load(R2)
	var chest: Interactable = room.get_node("Chest")
	_check(chest.can_interact(), "so a brand new game finds the chest shut again")
	_check(chest.get_node("Hint").text != "Opened", "and not labelled as opened")
	await _unload(room)


## The same reset with the hub still loaded. new_game() clears flags without emitting
## flag_changed, so only state_reset can tell the live chest to shut.
func _test_new_game_shuts_the_loaded_hub_chest() -> void:
	WorldState.new_game()
	var room: TransitionRoom = await _load(R2)
	var chest: Interactable = room.get_node("Chest")
	chest.interact()
	await _frames(2)
	WorldState.new_game()
	await _frames(1)
	_check(chest.can_interact(), "new_game() shuts the chest in the hub that is loaded")
	_check(is_equal_approx(chest.get_node("Lid").rotation, 0.0), "and lowers its lid")
	await _unload(room)


## R3 already restored its chest from R3_HANDLE_COLLECTED. Guard that, so the LT-051 change
## does not quietly regress the room that was already doing it correctly.
func _test_r3_handle_chest_persists() -> void:
	WorldState.new_game()
	var room: TransitionRoom = await _load(R3)
	var chest: Interactable = room.get_node("MaintenanceChest")
	_check(chest.can_interact(), "the maintenance chest starts shut")

	chest.interact()
	await _frames(2)
	_check(WorldState.has_flag(Ids.R3_HANDLE_COLLECTED), "opening it collects the brass handle")
	_check(not room.get_node("BrassHandle").visible, "and takes the handle off the shelf")

	await _unload(room)
	room = await _load(R3)
	_check(not room.get_node("MaintenanceChest").can_interact(), "the rebuilt chest is still open")
	_check(not room.get_node("BrassHandle").visible, "and the handle is still gone")
	await _unload(room)


## Nothing that persists may be carried on a room script or a node. Rebuilding every room on a
## cleared state must present every mechanism shut.
func _test_every_room_rebuilds_clean() -> void:
	for path in [R1, R2, R3, R4]:
		WorldState.new_game()
		var room: TransitionRoom = await _load(path)
		var latches := _latches(room)
		# A sweep that finds nothing would pass this check for free. Every room has at least
		# one chest or page, so an empty list means the finder broke, not that the room is clean.
		_check(not latches.is_empty(), "%s has latching mechanisms to sweep (%d found)"
				% [path.get_file(), latches.size()])
		var open: Array[String] = []
		for node in latches:
			if _is_latched(node):
				open.append(str(room.get_path_to(node)))
		_check(open.is_empty(), "%s starts with every mechanism shut%s"
				% [path.get_file(), "" if open.is_empty() else " (open: %s)" % ", ".join(open)])
		await _unload(room)


## Every mechanism that latches: once used it stays used, so a flag is what has to bring it
## back on a revisit. Chests latch on `used` and Keeper's pages on their flag.
##
## can_interact() is deliberately not the test. It is false for three unrelated reasons, only
## one of which is progress: already used, gated by an ability (the R2 tide anchor needs the
## Diving Bell), or waiting on a tide that is mid-change. Reading it as "open" reported the
## anchor as progress on a fresh game.
func _latches(root: Node) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for node in root.find_children("*", "Interactable", true, false):
		var mechanism := node as Interactable
		if mechanism != null and (&"used" in mechanism or &"page_text" in mechanism):
			found.append(mechanism)
	return found


func _is_latched(mechanism: Interactable) -> bool:
	if &"used" in mechanism:
		return mechanism.get(&"used")
	return WorldState.has_flag(mechanism.get(&"flag"))


func _load(path: String) -> TransitionRoom:
	var room: TransitionRoom = load(path).instantiate()
	get_tree().root.add_child(room)
	await _frames(6)
	return room


## Throws the room away the way a transition does, and waits for it to actually leave the tree.
func _unload(room: TransitionRoom) -> void:
	room.queue_free()
	await _frames(3)


func _frames(count: int) -> void:
	for frame in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)
