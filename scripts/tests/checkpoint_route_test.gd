extends Node
## LT-062: the Diving Bell pickup and all three checkpoints, in one session.
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/checkpoint_route_test.tscn
##
## CP1 and CP2 use the playable hub and archive. CP3 still uses the LT-062
## Conduit fixture until LT-073 supplies the real landing.
##
## Nothing here calls new_game() after the start. The point is that one session can light
## each lamp in turn, take the Bell, and always come back to the lamp it lit last.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const ARCHIVE := "res://scenes/rooms/r5_sunken_archive.tscn"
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
	RoomTransitions.register_room(Ids.R6, CONDUIT)
	WorldState.new_game()

	# Entering the hub registers the playable rooms, including R5.
	await _cp1_in_the_hub()
	await _cp2_before_the_bell()
	await _the_bell_pickup()
	await _cp2_after_the_bell()
	await _open_vault()
	await _check_market_reset(Ids.R5)
	_check(_dives(), "reset from the Market keeps the Bell at CP2")
	_check(_room().scene_file_path == ARCHIVE and _bridge_open(),
			"the Archive restores the open bridge on return to CP2")
	await _cp3_at_high_tide()
	await _last_lamp_lit_wins()
	await _check_dock_and_anchor()

	print("LT-062 checkpoints and Diving Bell: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


## CP1, the lamp in the real hub.
func _cp1_in_the_hub() -> void:
	await _go(Ids.R2, Ids.SPAWN_FROM_R1)
	_check(WorldState.checkpoint_room == Ids.R1, "a new game starts on the R1 start, with no lamp lit")
	# Seed the workshop and SW1 only. The market progression test earns both switches.
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.set_flag(Ids.R4_SWITCH_LOW)
	await _check_market_reset(Ids.R1)
	await _go(Ids.R2, Ids.SPAWN_FROM_R1)
	await _touch_lamp()
	_check(_active(Ids.R2), "touching the hub lamp makes CP1 the checkpoint")
	_check(await _press_reset(), "the reset action is accepted in the hub")
	_check(_landed(Ids.R2, Respawn.REASON_RESET), "reset returns to CP1")
	_check(WorldState.tide == GameTypes.Tide.LOW, "CP1 recovers at Low Tide")
	await _check_market_reset(Ids.R2)
	WorldState.set_flag(Ids.R4_SWITCH_HIGH)


## Isolate the former lamp site from the jetty jumps covered by the Market route.
func _check_market_reset(expected_room: StringName) -> void:
	var had_sigil: bool = WorldState.has_flag(Ids.R4_SWITCH_HIGH)
	await _go(Ids.R4, Ids.SPAWN_FROM_R3)
	_player().position = Vector2(48, 405)
	_player().velocity = Vector2.ZERO
	await _ticks(6)
	_check(_player().position.x < 100.0 and _player().is_on_floor(), "started west of the old lamp")
	_send(&"player_right", true)
	for tick: int in 90:
		if _player().position.x >= 220.0:
			break
		await _ticks(1)
	_send(&"player_right", false)
	await _ticks(6)
	_check(_player().position.x >= 220.0 and _player().is_on_floor(), "crossed the old lamp site")
	_check(not _room().has_node("CheckpointLamp") and _room().find_spawn(Ids.SPAWN_CHECKPOINT) == null
			and _active(expected_room), "R4 has no checkpoint and keeps %s active" % expected_room)
	var reset: bool = await _press_reset()
	_check(reset and _landed(expected_room, Respawn.REASON_RESET)
			and WorldState.tide == GameTypes.Tide.LOW, "Market reset returns to %s at Low Tide" % expected_room)
	_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.has_flag(Ids.R4_SWITCH_LOW)
			and WorldState.has_flag(Ids.R4_SWITCH_HIGH) == had_sigil,
			"Market reset preserves the workshop and earned locks")


## CP2, the Archive landing, before the Bell is taken.
func _cp2_before_the_bell() -> void:
	await _go(Ids.R5, Ids.SPAWN_FROM_R4)
	_check(_room().scene_file_path == ARCHIVE, "CP2 uses the playable Sunken Archive")
	_check(WorldState.tide == GameTypes.Tide.LOW, "the Archive is entered at Low Tide")
	_check(_active(Ids.R2), "walking into the Archive does not move the checkpoint")
	_check(not _lamp().call(&"is_active_checkpoint"), "and the Archive lamp starts unlit")

	# Hurt here before lighting CP2, and the player still belongs to CP1.
	await _archive_fall(Respawn.REASON_HAZARD)
	_check(_landed(Ids.R2, Respawn.REASON_HAZARD), "a hazard in the Archive before CP2 returns to CP1")

	await _go(Ids.R5, Ids.SPAWN_FROM_R4)
	await _touch_lamp()
	_check(_active(Ids.R5), "touching the Archive lamp makes CP2 the checkpoint")
	_check(_lamp().call(&"is_active_checkpoint"), "and the lamp shows itself lit")

	await _archive_fall(Respawn.REASON_HAZARD)
	_check(_landed(Ids.R5, Respawn.REASON_HAZARD), "a hazard after lighting CP2 returns to CP2")
	_check(WorldState.tide == GameTypes.Tide.LOW, "CP2 recovers at Low Tide")
	_check(not WorldState.has_ability(Ids.DIVING_BELL), "and the Bell is still not owned")
	_check(not _dives(), "so the player cannot deep-dive yet")
	_check(_bell().can_interact(), "and the pedestal still offers it")
	_check(await _press_reset(), "reset before pickup is accepted")
	_check(_landed(Ids.R5, Respawn.REASON_RESET) and _bell().can_interact(),
			"reset before pickup returns to CP2 with the Bell available")


## The pickup itself, through the real interact input rather than a direct call.
func _the_bell_pickup() -> void:
	var bell := _bell()
	_player().global_position = bell.global_position + Vector2(-8, -2)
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
	_check(_room().find_spawn(Ids.SPAWN_FROM_R4) != null, "the Archive has its from_r4 arrival spawn")

	await _archive_fall(Respawn.REASON_HAZARD)
	_check(_landed(Ids.R5, Respawn.REASON_HAZARD), "a hazard after taking the Bell returns to CP2")
	_check(_dives(), "and the player can still deep-dive after the hazard")

	_check(await _archive_fall(Respawn.REASON_OUT_OF_BOUNDS), "falling out of the Archive triggers recovery")
	_check(_landed(Ids.R5, Respawn.REASON_OUT_OF_BOUNDS), "an out-of-bounds fall returns to CP2")
	_check(_dives(), "and the player can still deep-dive after the fall")


## Exercise the chest interaction and allow the pearl flight and bridge reveal to finish.
func _open_vault() -> void:
	await _ticks(60)
	var chest: Node2D = _room().get_node("VaultChest")
	_player().global_position = chest.global_position + Vector2(-8, -2)
	_player().velocity = Vector2.ZERO
	await _ticks(10)
	var opened: bool = await _press_interact_until(func() -> bool: return WorldState.has_flag(Ids.R5_VAULT_OPENED))
	await _ticks(100)
	_check(opened and _bridge_open(), "the vault chest reveals a solid return bridge")


func _bridge_open() -> bool:
	var bridge: StaticBody2D = _room().get_node("ReturnBridge")
	var deck: CollisionShape2D = bridge.get_node("Deck")
	return bridge.is_visible_in_tree() and not deck.disabled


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
	_check(await _wait_for_respawn(600), "falling out of the Conduit triggers recovery")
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


func _check_dock_and_anchor() -> void:
	# Reproduce the overlap with the Bell owned and both ferry locks open.
	WorldState.set_flag(Ids.R4_SWITCH_LOW)
	WorldState.set_flag(Ids.R4_SWITCH_HIGH)
	await _go(Ids.R2, Ids.SPAWN_FROM_R4)
	var hub: TransitionRoom = _room()
	var dock: RoomSpawn = hub.find_spawn(Ids.SPAWN_FROM_R4)
	var glint: Node2D = _player().get_node("Glint")
	var prompt: RichTextLabel = hub.get_node("HUD/ActionPrompt")
	_player().global_position = Vector2(1216.166, dock.global_position.y)
	_player().velocity = Vector2.ZERO
	await _ticks(10)
	_check(glint.visible and not hub._at_ferry() and prompt.visible
			and prompt.prompt_text == "{interact} · Raise tide",
			"only the anchor is in reach at x=1216.166")
	await _press_interact()
	await _ticks(60)
	if not _check(_room() == hub and WorldState.tide == GameTypes.Tide.HIGH,
			"one interaction raises the tide without boarding the ferry"):
		return
	_player().global_position = dock.global_position + Vector2(-100, 0)
	await _ticks(10)
	_check(not prompt.visible, "leaving the interaction range hides the prompt")
	_player().global_position = dock.global_position
	await _ticks(10)
	_check(hub._at_ferry() and not glint.visible and prompt.visible
			and prompt.prompt_text == "{interact} · Ferry to Market",
			"only the ferry is in reach on the dock")
	await _press_interact()
	await _ticks(60)
	_check(_room().arrival_spawn_id == Ids.SPAWN_FROM_R2 and _room().has_node("FerryDoor"),
			"one interaction at the dock takes the ferry to R4")


## The playable archive has a solid floor and no spikes. Drop through a test-only
## RespawnZone below the room to exercise collision and recovery without adding hazards to R5.
func _archive_fall(reason: StringName) -> bool:
	var zone: RespawnZone = RespawnZone.new()
	zone.reason = String(reason)
	zone.collision_layer = 0
	zone.collision_mask = _player().collision_layer
	zone.position = Vector2(480, 1024)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(160, 64)
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	zone.add_child(collider)
	_room().add_child(zone)
	_player().global_position = zone.global_position - Vector2(0, 140)
	_player().velocity = Vector2.ZERO
	return await _wait_for_respawn(600)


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
	await _wait_for_respawn(600)


## The reset action through the input system: R, as a player presses it.
func _press_reset() -> bool:
	# Count from before the press. Recovery can start inside the very next frame, and counting
	# after it missed the respawn it was waiting for.
	var start := _respawns.size()
	_send(&"player_reset", true)
	await get_tree().process_frame
	_send(&"player_reset", false)
	return await _wait_for_respawn(600, start)


func _press_interact() -> void:
	_send(&"player_interact", true)
	await _ticks(2)
	_send(&"player_interact", false)


## Interact plays an animation and fires part-way through, so press and wait for the result.
func _press_interact_until(done: Callable) -> bool:
	for attempt in 3:
		await _press_interact()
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
