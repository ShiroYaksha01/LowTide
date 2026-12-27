extends Node
## LT-062: the Diving Bell pickup and all three checkpoints, in one session.
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/checkpoint_route_test.tscn
##
## CP1 is the lamp in the real R2. CP2 and CP3 are fixture rooms registered as R5 and R6,
## because neither room exists yet: GDD section 14 places the CP3 check in an LT-062 fixture
## and leaves the real landing to LT-073, and the Archive is built under LT-064. Fixture
## results and room integration are separate evidence.
##
## Nothing here calls new_game() after the start. The point is that one session can light
## each lamp in turn, take the Bell, and always come back to the lamp it lit last.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const ARCHIVE := "res://scenes/tests/cp2_archive_fixture.tscn"
const CONDUIT := "res://scenes/tests/cp3_conduit_fixture.tscn"

var _checks := 0
var _failures := 0
var _respawns: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Leave current_scene, so the transitions below swap rooms without freeing this test.
	reparent(get_tree().root)
	Respawn.respawned.connect(func(reason, room_id, spawn_id): _respawns.append([reason, room_id, spawn_id]))
	RoomTransitions.register_room(Ids.R1, R1)
	RoomTransitions.register_room(Ids.R2, R2)
	RoomTransitions.register_room(Ids.R5, ARCHIVE)
	RoomTransitions.register_room(Ids.R6, CONDUIT)
	WorldState.new_game()

	await _cp1_in_the_hub()
	await _cp2_before_the_bell()
	await _the_bell_pickup()
	await _cp2_after_the_bell()
	await _cp3_at_high_tide()
	await _last_lamp_lit_wins()

	print("LT-062 checkpoints and Diving Bell: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


## CP1, the lamp in the real hub.
func _cp1_in_the_hub() -> void:
	await _go(Ids.R2, Ids.SPAWN_FROM_R1)
	_check(WorldState.checkpoint_room == Ids.R1, "a new game starts on the R1 start, with no lamp lit")
	await _touch_lamp()
	_check(_active(Ids.R2), "touching the hub lamp makes CP1 the checkpoint")
	_check(await _press_reset(), "the reset action is accepted in the hub")
	_check(_landed(Ids.R2, Respawn.REASON_RESET), "reset returns to CP1")
	_check(WorldState.tide == GameTypes.Tide.LOW, "CP1 recovers at Low Tide")


## CP2, the Archive landing, before the Bell is taken.
func _cp2_before_the_bell() -> void:
	await _go(Ids.R5, Ids.SPAWN_FROM_R4)
	_check(WorldState.tide == GameTypes.Tide.LOW, "the Archive is entered at Low Tide")
	_check(_active(Ids.R2), "walking into the Archive does not move the checkpoint")
	_check(not _lamp().call(&"is_active_checkpoint"), "and the Archive lamp starts unlit")

	# Hurt here before lighting CP2, and the player still belongs to CP1.
	await _touch_spikes()
	_check(_landed(Ids.R2, Respawn.REASON_HAZARD), "a hazard in the Archive before CP2 returns to CP1")

	await _go(Ids.R5, Ids.SPAWN_FROM_R4)
	await _touch_lamp()
	_check(_active(Ids.R5), "touching the Archive lamp makes CP2 the checkpoint")
	_check(_lamp().call(&"is_active_checkpoint"), "and the lamp shows itself lit")

	await _touch_spikes()
	_check(_landed(Ids.R5, Respawn.REASON_HAZARD), "a hazard after lighting CP2 returns to CP2")
	_check(WorldState.tide == GameTypes.Tide.LOW, "CP2 recovers at Low Tide")
	_check(not WorldState.has_ability(Ids.DIVING_BELL), "and the Bell is still not owned")
	_check(not _dives(), "so the player cannot deep-dive yet")
	_check(_bell().can_interact(), "and the pedestal still offers it")


## The pickup itself, through the real interact input rather than a direct call.
func _the_bell_pickup() -> void:
	var bell := _bell()
	_player().global_position = Vector2(bell.global_position.x - 8.0, 418.0)
	_player().velocity = Vector2.ZERO
	await _ticks(10)
	var taken := await _press_interact_until(func() -> bool: return WorldState.has_ability(Ids.DIVING_BELL))
	_check(taken, "pressing Interact at the pedestal grants the Diving Bell")
	_check(not bell.can_interact(), "the pedestal cannot be used twice")
	_check(not bell.get_node("BellDome").visible, "the Bell leaves the pedestal")
	_check(bell.get_node("Status").text == "Collected", "and the pedestal says it was collected")
	_check(_dives(), "the player can deep-dive straight after the pickup")
	_check(_active(Ids.R5), "taking the Bell leaves CP2 as the checkpoint")


## GDD section 14: verify CP2 recovery before and after acquiring the Bell.
func _cp2_after_the_bell() -> void:
	_check(await _press_reset(), "the reset action is accepted in the Archive")
	_check(_landed(Ids.R5, Respawn.REASON_RESET), "reset after taking the Bell returns to CP2")
	_check(WorldState.has_ability(Ids.DIVING_BELL), "the Bell is kept through recovery")
	_check(_dives(), "and the rebuilt player can still deep-dive after a reset")
	_check(not _bell().can_interact() and not _bell().get_node("BellDome").visible,
			"the rebuilt Archive still shows the Bell as taken")
	# Only the arrival spawn. A working door back to R4 cannot be tested yet: R4 has no
	# from_r5 landing to arrive at, and the Archive's door is LT-064's to build.
	_check(_room().find_spawn(Ids.SPAWN_FROM_R4) != null, "the Archive has its from_r4 arrival spawn")

	await _touch_spikes()
	_check(_landed(Ids.R5, Respawn.REASON_HAZARD), "a hazard after taking the Bell returns to CP2")
	_check(_dives(), "and the player can still deep-dive after the hazard")

	# Below the floor and above the out-of-bounds strip (y 700 to 820), so gravity carries
	# the player into it the way a real fall would.
	_player().global_position = Vector2(480.0, 600.0)
	_check(await _wait_for_respawn(120), "falling out of the Archive triggers recovery")
	_check(_landed(Ids.R5, Respawn.REASON_OUT_OF_BOUNDS), "an out-of-bounds fall returns to CP2")
	_check(_dives(), "and the player can still deep-dive after the fall")


## CP3, the Conduit landing, which unlike the other two is a High Tide checkpoint.
func _cp3_at_high_tide() -> void:
	await _go(Ids.R6, Ids.SPAWN_FROM_R2)
	_check(WorldState.tide == GameTypes.Tide.HIGH, "the Conduit is entered at High Tide")
	_check(_active(Ids.R5), "walking into the Conduit does not move the checkpoint")
	await _touch_lamp()
	_check(_active(Ids.R6), "touching the Conduit lamp makes CP3 the checkpoint")

	await _touch_spikes()
	_check(_landed(Ids.R6, Respawn.REASON_HAZARD), "a hazard in the Conduit returns to CP3")
	_check(WorldState.tide == GameTypes.Tide.HIGH and _room().get_meta("ready_tide") == GameTypes.Tide.HIGH,
			"CP3 recovers at High Tide, applied before the room loaded")
	_check(WorldState.has_ability(Ids.DIVING_BELL), "and the Bell is still owned")
	_check(_dives(), "so the player can deep-dive at CP3")

	_player().global_position = Vector2(480.0, 600.0)
	_check(await _wait_for_respawn(120), "falling out of the Conduit triggers recovery")
	_check(_landed(Ids.R6, Respawn.REASON_OUT_OF_BOUNDS), "an out-of-bounds fall returns to CP3")
	_check(WorldState.tide == GameTypes.Tide.HIGH, "still at High Tide")
	_check(_dives(), "and still able to deep-dive")


## Whichever lamp was lit last is the one recovery uses, from any room.
func _last_lamp_lit_wins() -> void:
	# Back to the hub by the dock. R2 has no from_r6 landing yet; that is LT-071's.
	await _go(Ids.R2, Ids.SPAWN_FROM_R4)
	_check(_active(Ids.R6), "returning to the hub keeps CP3")
	_check(await _press_reset(), "reset is accepted in the hub with CP3 active")
	_check(_landed(Ids.R6, Respawn.REASON_RESET), "reset in the hub returns to CP3, not CP1")
	_check(WorldState.tide == GameTypes.Tide.HIGH, "at CP3's High Tide")

	await _go(Ids.R2, Ids.SPAWN_FROM_R4)
	await _touch_lamp()
	_check(_active(Ids.R2), "lighting CP1 again takes the checkpoint back")
	_check(await _press_reset(), "and reset is accepted")
	_check(_landed(Ids.R2, Respawn.REASON_RESET), "reset then returns to CP1")
	_check(WorldState.tide == GameTypes.Tide.LOW, "at CP1's Low Tide")
	_check(WorldState.has_ability(Ids.DIVING_BELL) and _dives(),
			"with the Bell, and deep diving, kept for the whole session")


func _go(room_id: StringName, spawn_id: StringName) -> void:
	var arrived := [false]
	var on_arrival := func(id: StringName, _spawn: StringName, _room: TransitionRoom) -> void:
		if id == room_id:
			arrived[0] = true
	RoomTransitions.transition_completed.connect(on_arrival)
	_check(RoomTransitions.go_to(room_id, spawn_id), "travel to %s/%s accepted" % [room_id, spawn_id])
	for tick in 90:
		await get_tree().physics_frame
		if arrived[0]:
			break
	RoomTransitions.transition_completed.disconnect(on_arrival)
	_check(arrived[0], "arrived in %s" % room_id)
	await _ticks(6)


func _touch_lamp() -> void:
	var lamp := _lamp()
	_player().global_position = lamp.global_position + Vector2(0, -2)
	_player().velocity = Vector2.ZERO
	await _ticks(6)


func _touch_spikes() -> void:
	var spikes := _room().get_node("Spikes") as Node2D
	_player().global_position = spikes.global_position + Vector2(0, 8)
	await _wait_for_respawn(120)


## The reset action through the input system: R, as a player presses it.
func _press_reset() -> bool:
	# Count from before the press. Recovery can start inside the very next frame, and counting
	# after it missed the respawn it was waiting for.
	var start := _respawns.size()
	_send(&"player_reset", true)
	await get_tree().process_frame
	_send(&"player_reset", false)
	return await _wait_for_respawn(120, start)


## Interact plays an animation and fires part-way through, so press and wait for the result.
func _press_interact_until(done: Callable) -> bool:
	for attempt in 3:
		_send(&"player_interact", true)
		await _ticks(2)
		_send(&"player_interact", false)
		for tick in 60:
			await get_tree().physics_frame
			if done.call():
				return true
	return false


func _send(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_for_respawn(max_ticks: int, start := -1) -> bool:
	if start < 0:
		start = _respawns.size()
	for tick in max_ticks:
		await get_tree().physics_frame
		if _respawns.size() > start:
			await _ticks(6)
			return true
	return false


## The last recovery went to `room_id`'s checkpoint for `reason`, and the player is standing on it.
func _landed(room_id: StringName, reason: StringName) -> bool:
	if _respawns.is_empty() or _respawns[-1] != [reason, room_id, Ids.SPAWN_CHECKPOINT]:
		return false
	var spawn := _room().find_spawn(Ids.SPAWN_CHECKPOINT)
	return spawn != null and _player().global_position.distance_to(spawn.global_position) < 24.0


func _active(room_id: StringName) -> bool:
	return WorldState.checkpoint_room == room_id and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT


func _room() -> TransitionRoom:
	return get_tree().current_scene as TransitionRoom


func _player() -> CharacterBody2D:
	return _room().player


func _lamp() -> Area2D:
	return _room().get_node("CheckpointLamp") as Area2D


## The player's own deep-dive check, which is what actually lets them under the barrier.
## Asked of the current player every time: each recovery builds a new one.
func _dives() -> bool:
	return _player().call(&"can_deep_dive")


func _bell() -> Interactable:
	return _room().get_node("DivingBellPedestal") as Interactable


func _ticks(count: int) -> void:
	for index in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)
	return condition
