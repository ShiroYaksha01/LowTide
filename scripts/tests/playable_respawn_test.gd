extends Node
## LT-039 recovery, LT-040 arrivals, LT-047 lock persistence, LT-052 traversal and LT-061 shortcuts.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const R3 := "res://scenes/rooms/r3_flooded_street.tscn"
const R4 := "res://scenes/rooms/r4_market_entrance.tscn"

var _doors: Array[Array] = []
var _arrivals: Array[Array] = []
var _checks := 0
var _failures := 0


func _ready() -> void:
	# Progression routes only: combat_test covers the enemies. Stripping them keeps this
	# suite measuring geometry rather than a fight, but it also means a boss that closes a
	# required route would not fail here. The guard for that lives in combat_test, which
	# asserts the auction stairs stay usable while the Tollkeeper is alive.
	get_tree().node_added.connect(func(node: Node):
		if node.is_in_group(&"enemies"):
			node.queue_free())
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	Respawn.respawned.connect(_record_arrival)
	WorldState.new_game()
	tree.change_scene_to_file(R1)
	if not await _require_room(R1):
		return
	await _tap_key(KEY_R)
	await _check_arrival(1, Respawn.REASON_RESET, Ids.R1, R1, "R before CP1 returns to the R1 start")

	# Position at the tutorial switch to exercise the existing door action.
	var tutorial := tree.current_scene as TransitionRoom
	while tutorial.player.sprite.animation == &"respawn":
		await get_tree().physics_frame
	# R1's door stays sealed until all three stair lamps burn (r1_puzzle_test covers lighting them).
	WorldState.set_flag(Ids.R1_LAMP_STAIR)
	WorldState.set_flag(Ids.R1_LAMP_LEDGE)
	WorldState.set_flag(Ids.R1_LAMP_CELLS)
	_place_player(Vector2(2120, -56))
	await _ticks(6)
	await _tap_key(KEY_E)
	if not await _require_room(R2):
		return

	_check(WorldState.checkpoint_room == Ids.R1, "CP1 starts inactive on R2 entry")
	# Two jumps over the moorings, then along the quay past its mite.
	await _walk_to_x(-1090.0)
	await _walk_to_x(-870.0, true)
	await _walk_to_x(-740.0)
	await _walk_to_x(-520.0, true)
	await _walk_to_x(-80.0, true)
	_send_key(KEY_D, true)
	for tick in 240:
		if WorldState.checkpoint_room == Ids.R2:
			break
		await tree.physics_frame
	_send_key(KEY_D, false)
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT,
			"walking into the real CP1 lamp activates it")
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	WorldState.gain_ability(Ids.DIVING_BELL)
	# The loft door now asks the hoist flag rather than trusting that the player reached the
	# doorway, so the route tests have to seed it like the other prerequisites above. This
	# suite checks routes, not puzzles; r2_puzzle_test is what proves the gate itself.
	WorldState.set_flag(Ids.R2_HOIST_SOLVED)

	WorldState.tide = GameTypes.Tide.HIGH
	await _tap_key(KEY_R)
	await _check_arrival(2, Respawn.REASON_RESET, Ids.R2, R2, "R in R2 reloads at CP1")

	# R2 has continuous flooring. Seed a fall past the floor and let physics cross the boundary.
	WorldState.tide = GameTypes.Tide.HIGH
	_place_player(Vector2(800, 990))
	await _check_arrival(3, Respawn.REASON_OUT_OF_BOUNDS, Ids.R2, R2, "R2 boundary recovery reloads at CP1")

	await _enter_r3()
	if not await _require_room(R3):
		return
	await _tap_key(KEY_R)
	await _check_arrival(4, Respawn.REASON_RESET, Ids.R2, R2, "R in R3 returns to CP1")

	await _enter_r3()
	if not await _require_room(R3):
		return
	# Start on the workshop floor and walk into the spikes with the normal movement binding.
	await _walk_into_spikes()
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT
			and WorldState.has_flag(Ids.R3_HANDLE_COLLECTED) and WorldState.has_ability(Ids.DIVING_BELL),
			"repeated recovery preserves the active lamp, puzzle flag and ability")
	await _test_doors()
	_finish()


func _walk_into_spikes() -> void:
	var expected: int = _arrivals.size() + 1
	_place_player(Vector2(900, 679))
	await _ticks(6)
	_send_key(KEY_D, true)
	for tick: int in 90:
		if _arrivals.size() >= expected:
			break
		await _ticks(1)
	_send_key(KEY_D, false)
	await _check_arrival(expected, Respawn.REASON_HAZARD, Ids.R2, R2, "walking into the R3 spikes returns to CP1")


func _test_doors() -> void:
	RoomTransitions.transition_completed.connect(_record_door)
	WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	var hub: TransitionRoom = get_tree().current_scene
	hub.get_node("Chest").activated.emit()
	if not await _door(Vector2(-1400, 700), Ids.R1, Ids.SPAWN_FROM_R2):
		return
	if not await _door(Vector2(2120, -56), Ids.R2, Ids.SPAWN_FROM_R1):
		return
	if not await _door(Vector2(1390, -59), Ids.R3, Ids.SPAWN_FROM_R2):
		return
	if not await _door(Vector2(-1130, 374), Ids.R2, Ids.SPAWN_FROM_R3):
		return
	for low_first: bool in [true, false]:
		if not low_first:
			# Recreate the pre-market prerequisites after New Game. Both R4 locks
			# must be earned again through their actual interactions.
			WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
			WorldState.gain_ability(Ids.DIVING_BELL)
			WorldState.set_flag(Ids.R2_HOIST_SOLVED)
			WorldState.set_flag(Ids.R2_CHEST_OPENED)
			WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
			WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
			WorldState.set_flag(Ids.R3_LEVER_RELEASED)
		if not await _expect_locked_ferry("Both locks needed"):
			return
		if not await _enter_market_from_hub() or not await _test_market_routes(low_first):
			return
		if not await _use_door(Ids.R2, Ids.SPAWN_FROM_R4, GameTypes.Tide.LOW):
			return
		_check(Rules.are_r4_locks_open(), "both locks persist on arrival at the R2 dock")
		var expected: int = _arrivals.size() + 1
		await _tap_key(KEY_R)
		await _check_arrival(expected, Respawn.REASON_RESET, Ids.R2, R2, "reset after ferry returns to CP1")
		await _ticks(60)
		if not await _round_trip():
			return
		if not await _door(Vector2(1390, -59), Ids.R3, Ids.SPAWN_FROM_R2):
			return
		await _walk_into_spikes()
		await _ticks(60)
		if not await _round_trip():
			return
		WorldState.new_game()
		await _ticks(2)
		_check(not WorldState.has_flag(Ids.R4_SWITCH_LOW) and not WorldState.has_flag(Ids.R4_SWITCH_HIGH)
				and not Rules.are_r4_locks_open()
				and get_tree().current_scene.get_node("HUD/ActionPrompt").prompt_text.contains("Both locks needed"),
				"new game clears both locks and refreshes the loaded dock")
		_check(not WorldState.has_flag(Ids.R3_LEVER_RELEASED) and not WorldState.has_ability(Ids.DIVING_BELL)
				and WorldState.checkpoint_room == Ids.R1 and not get_tree().current_scene.get_node("Chest").used,
				"new game clears session progress")


func _round_trip() -> bool:
	var hub: TransitionRoom = get_tree().current_scene
	if not await _door(hub.find_spawn(Ids.SPAWN_FROM_R4).position, Ids.R4, Ids.SPAWN_FROM_R2):
		return false
	_check_gate(true, true)
	return await _use_door(Ids.R2, Ids.SPAWN_FROM_R4, GameTypes.Tide.LOW)


func _enter_market_from_hub() -> bool:
	if not await _door(Vector2(1390, -59), Ids.R3, Ids.SPAWN_FROM_R2):
		return false
	var street: TransitionRoom = get_tree().current_scene
	_check(street.get_node("TideController").request_toggle(), "released log can rise")
	await _ticks(160)
	return await _door(Vector2(1710, 374), Ids.R4, Ids.SPAWN_FROM_R3)


func _revisit_market() -> bool:
	if not await _door(get_tree().current_scene.get_node("Door").position, Ids.R3, Ids.SPAWN_FROM_R4, GameTypes.Tide.HIGH):
		return false
	return await _door(Vector2(1710, 374), Ids.R4, Ids.SPAWN_FROM_R3)


func _check_gate(low: bool, high: bool) -> void:
	var market: TransitionRoom = get_tree().current_scene
	var gate: ConditionalGate = market.get_node("Floodgate")
	var unlocked: bool = low and high
	var status: String = "Open" if unlocked else "Locked %d/2" % (int(low) + int(high))
	_check(WorldState.has_flag(Ids.R4_SWITCH_LOW) == low and WorldState.has_flag(Ids.R4_SWITCH_HIGH) == high
			and Rules.are_r4_locks_open() == unlocked and gate.is_open() == unlocked
			and gate.get_node("Status").text == status and gate.get_node("Blocker").disabled == unlocked
			and market.get_node("ArchiveDoor/StoneArch").left_lit == unlocked
			and market.get_node("ArchiveDoor/StoneArch").right_lit == unlocked,
			"Floodgate display, collision and Archive match SW1=%s SW2=%s" % [low, high])
	_check((market.get_node("SW1/Status").text.contains("Activated") == low)
			and market.get_node("SigilChest").used == high
			and market.get_node("SigilChest/Sigil").visible != high
			and market.get_node("Geometry/CashierGate").visible != high,
			"switch and booth reflect the active locks")


func _cross_quay() -> void:
	# Cross both jetties after each arrival from the workshop.
	await _walk_to_x(-480.0)
	await _walk_to_x(-300.0, true)
	await _walk_to_x(-250.0)
	await _walk_to_x(-80.0, true)
	await _walk_to_x(240.0)


func _expect_locked_ferry(requirement: String) -> bool:
	var room: TransitionRoom = get_tree().current_scene
	var hub: bool = room.scene_file_path == R2
	var dock: Node2D = room.find_spawn(Ids.SPAWN_FROM_R4) if hub else room.get_node("FerryDoor")
	var sign: RichTextLabel = room.get_node("HUD/ActionPrompt")
	if hub:
		# The workshop door returns to the upper gallery, well above the dock.
		_place_player(dock.position)
		await _ticks(10)
	else:
		await _cross_quay()
		await _walk_to_x(dock.position.x)
	var in_reach: bool = room.player.is_on_floor() and room.player.position.distance_to(dock.position) < (44 if hub else 60)
	_check(sign.is_visible_in_tree() and sign.get_parsed_text().contains(requirement),
			"%s shows %s" % [room.name, requirement])
	var trips: int = _doors.size()
	await _tap_key(KEY_E)
	await _ticks(10)
	var blocked: bool = in_reach and _doors.size() == trips and get_tree().current_scene == room
	_check(blocked, "E at the dock refuses departure with fewer than two locks")
	return blocked


func _test_market_routes(low_first: bool) -> bool:
	if not await _revisit_market():
		return false
	_check_gate(false, false)
	if not await _expect_locked_ferry("Both locks needed"):
		return false
	if not await _check_closed_archive():
		return false
	# The lowered crate normally prevents reaching the chest at Low Tide.
	var room: TransitionRoom = get_tree().current_scene
	_place_player(room.get_node("SigilChest").position)
	await _ticks(10)
	await _tap_key(KEY_E)
	await _ticks(45)
	_check(room.player.is_on_floor() and room.get_node("HUD/ActionPrompt").prompt_text == "Needs High Tide"
			and not WorldState.has_flag(Ids.R4_SWITCH_HIGH), "wrong tide blocks SW2 and explains why")
	_place_player(room.get_node("FerryDoor").position)
	await _ticks(10)
	if low_first:
		await _use_low_switch()
	elif not await _use_high_switch():
		return false
	_check_gate(low_first, not low_first)
	if not await _revisit_market():
		return false
	_check_gate(low_first, not low_first)
	var missing: String = "Needs Tide Sigil" if low_first else "Needs SW1"
	if not await _expect_locked_ferry(missing):
		return false
	if not await _check_closed_archive():
		return false

	var expected: int = _arrivals.size() + 1
	await _tap_key(KEY_R)
	await _check_arrival(expected, Respawn.REASON_RESET, Ids.R2, R2, "partial puzzle returns to CP1")
	await _ticks(60)
	if not await _expect_locked_ferry(missing) or not await _enter_market_from_hub():
		return false
	await _cross_quay()
	_check_gate(low_first, not low_first)
	if low_first:
		if not await _use_high_switch():
			return false
	else:
		await _use_low_switch()
	_check_gate(true, true)
	var market: TransitionRoom = get_tree().current_scene
	await _walk_to_x(market.get_node("Sluice").position.x)
	await _tap_key(KEY_E)
	await _ticks(180)
	_check(WorldState.tide == (GameTypes.Tide.LOW if low_first else GameTypes.Tide.HIGH),
			"the sluice still changes tide after both locks")
	_check_gate(true, true)
	await _walk_to_x(market.get_node("FerryDoor").position.x)
	return true


func _check_closed_archive() -> bool:
	var market: TransitionRoom = get_tree().current_scene
	var gate: ConditionalGate = market.get_node("Floodgate")
	var door: Marker2D = market.get_node("ArchiveDoor")
	var start: Vector2 = market.player.position
	_place_player(gate.position - Vector2(80, 0))
	await _ticks(10)
	_send_key(KEY_D, true)
	await _ticks(60)
	_send_key(KEY_D, false)
	_check(market.player.position.x < gate.position.x and market.player.is_on_wall(),
			"the closed Floodgate stops the player")
	# Verify the departure guard separately from the physical barrier.
	_place_player(door.position)
	await _ticks(10)
	await _tap_key(KEY_E)
	await _ticks(15)
	var blocked: bool = get_tree().current_scene == market
	_check(blocked, "the Archive refuses departure behind a closed gate")
	if not blocked:
		return false
	_place_player(start)
	await _ticks(10)
	return true


func _use_low_switch() -> void:
	var market: TransitionRoom = get_tree().current_scene
	await _walk_to_x(market.get_node("SW1").position.x)
	_check(market.get_node("HUD/ActionPrompt").prompt_text == "{interact} · Activate switch",
			"Low Tide offers SW1 in reach")
	await _tap_key(KEY_E)
	await _ticks(45)
	await _tap_key(KEY_E)
	await _ticks(45)
	_check(WorldState.tide == GameTypes.Tide.LOW and WorldState.has_flag(Ids.R4_SWITCH_LOW),
			"repeating SW1 at Low Tide keeps it activated")


func _use_high_switch() -> bool:
	var market: TransitionRoom = get_tree().current_scene
	var pool: Node = market.get_node("TidePool")
	var sluice: Node2D = market.get_node("Sluice")
	var chest: Node2D = market.get_node("SigilChest")
	var crate: Node2D = market.get_node("FishCrate")
	var low_crate_y: float = crate.position.y
	await _walk_to_x(sluice.position.x)
	_check(market.get_node("HUD/ActionPrompt").prompt_text == "{interact} · Raise tide",
			"the sluice shows the available tide change")
	await _tap_key(KEY_E)
	await _ticks(30)
	_check(pool.is_transitioning and market.get_node("HUD/ActionPrompt").prompt_text == "Wait for tide"
			and not chest.get_collision_layer_value(3), "SW2 waits while the water rises")
	for tick: int in 240:
		if WorldState.tide == GameTypes.Tide.HIGH and not pool.is_transitioning:
			break
		await _ticks(1)
	var raised: bool = (WorldState.tide == GameTypes.Tide.HIGH and not pool.is_transitioning
			and crate.position.y < low_crate_y)
	_check(raised and chest.get_collision_layer_value(3),
			"the raised crate and SW2 are ready at settled High Tide")
	if not raised:
		return false
	if not WorldState.has_flag(Ids.R4_SWITCH_LOW):
		await _walk_to_x(market.get_node("SW1").position.x)
		await _tap_key(KEY_E)
		await _ticks(45)
		_check(not WorldState.has_flag(Ids.R4_SWITCH_LOW) and market.get_node("HUD/ActionPrompt").prompt_text == "Needs Low Tide",
				"wrong tide blocks SW1 and explains why")

	# Climb the east stairs, then jump from the balcony to the catwalk, crate and roof.
	await _walk_to_x(2460)
	await _walk_to_x(2024)
	await _walk_to_x(1620, true)
	await _walk_to_x(1295, true)
	var landed: bool = (market.player.is_on_floor()
			and absf(market.player.position.y - crate.position.y) < 1.0)
	_check(landed, "Right Shift reaches the raised fish crate")
	if not landed:
		return false
	await _walk_to_x(chest.position.x, true)
	_check(market.get_node("HUD/ActionPrompt").prompt_text == "{interact} · Take Tide Sigil",
			"settled High Tide offers the sigil at the chest")
	await _tap_key(KEY_E)
	await _ticks(45)
	await _tap_key(KEY_E)
	await _ticks(45)
	_check(WorldState.has_flag(Ids.R4_SWITCH_HIGH) and chest.used, "SW2 stays active after repeated use at High Tide")
	await _walk_to_x(1090)
	return true


func _walk_to_x(target_x: float, jump: bool = false) -> void:
	var room: TransitionRoom = get_tree().current_scene
	var player: CharacterBody2D = room.player
	var travel: float = signf(target_x - player.position.x)
	var direction: Key = KEY_A if travel < 0.0 else KEY_D
	_send_key(direction, true)
	if jump:
		_send_key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)
	for tick in 480:
		if (target_x - player.position.x) * travel <= 0.0:
			break
		await _ticks(1)
	_send_key(direction, false)
	if jump:
		_send_key(KEY_SHIFT, false, KEY_LOCATION_RIGHT)
	# Let the player finish the drop and landing animation before interacting.
	await _ticks(45)


func _record_door(id: StringName, spawn: StringName, room: TransitionRoom) -> void:
	var marker: RoomSpawn = room.find_spawn(spawn)
	_doors.append([id, spawn, WorldState.tide, room.player.global_position == marker.global_position
			and room.player.velocity == Vector2.ZERO and room.arrival_spawn_id == spawn])
	if id == Ids.R3:
		var pool: Node = room.get_node("TidePool")
		var high: bool = spawn == Ids.SPAWN_FROM_R4
		var depth: float = pool.high_depth if high else pool.low_depth
		var floating_log: Node2D = room.get_node("FloatingLog")
		_check(not pool.is_transitioning and pool.target_is_high == high
				and pool.get_node("WaterShape").shape.size.y == depth
				and is_equal_approx(floating_log.position.y, pool.position.y - depth - floating_log.freeboard),
				"water, collision and log settled at handoff")
		_check(room.get_node("MaintenanceChest").used and not room.get_node("BrassHandle").visible
				and room.get_node("TideSocket/Handle").visible, "workshop progress restored")
	if id == Ids.R2:
		_check(room.get_node("Chest").used, "hub chest stays open")


func _door(at: Vector2, id: StringName, spawn: StringName,
		tide: GameTypes.Tide = GameTypes.Tide.LOW) -> bool:
	_place_player(at)
	await _ticks(8)
	return await _use_door(id, spawn, tide)


func _use_door(id: StringName, spawn: StringName, tide: GameTypes.Tide) -> bool:
	var count: int = _doors.size()
	var recoveries: int = _arrivals.size()
	await _tap_key(KEY_E)
	for tick in 150:
		if _doors.size() > count:
			break
		await _ticks(1)
	var arrived: bool = _doors.size() == count + 1 and _doors.back() == [id, spawn, tide, true]
	_check(arrived, "named arrival %s/%s" % [id, spawn])
	if not arrived:
		return false
	await _ticks(10)
	var room: TransitionRoom = get_tree().current_scene
	_check(room.player.is_on_floor() and room.player.position.distance_to(room.find_spawn(spawn).position) < 2
			and not room.player.is_underwater() and _doors.size() == count + 1
			and _arrivals.size() == recoveries, "stable dry landing without recovery")
	_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.has_flag(Ids.R3_HANDLE_INSTALLED)
			and WorldState.has_flag(Ids.R3_HANDLE_COLLECTED) and WorldState.has_ability(Ids.DIVING_BELL)
			and WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT,
			"flags, Bell and the last lamp retained")
	var start_x: float = room.player.position.x
	_send_key(KEY_D, true)
	await _ticks(8)
	_send_key(KEY_D, false)
	_check(room.player.position.x > start_x, "movement restored")
	return true


func _enter_r3() -> void:
	_place_player(Vector2(1390, -59))
	await _ticks(6)
	await _tap_key(KEY_E)


func _place_player(position: Vector2) -> void:
	var room := get_tree().current_scene as TransitionRoom
	room.player.global_position = position
	room.player.velocity = Vector2.ZERO


func _record_arrival(reason: StringName, room_id: StringName, spawn_id: StringName) -> void:
	var room := get_tree().current_scene as TransitionRoom
	var marker := room.find_spawn(spawn_id)
	_arrivals.append([reason, room_id, spawn_id, room.scene_file_path, WorldState.tide,
			room.player.global_position == marker.global_position and room.player.velocity == Vector2.ZERO])


func _check_arrival(count: int, reason: StringName, room_id: StringName, path: String, description: String) -> void:
	for tick in 600:
		if _arrivals.size() >= count:
			break
		await get_tree().physics_frame
	_check(_arrivals.size() == count and _arrivals[-1] == [
			reason, room_id, Ids.SPAWN_CHECKPOINT, path, GameTypes.Tide.LOW, true], description)


func _tap_key(key: Key) -> void:
	await get_tree().process_frame
	_send_key(key, true)
	await _ticks(2)
	_send_key(key, false)
	await get_tree().process_frame


func _send_key(key: Key, pressed: bool, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.location = location
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame


func _require_room(path: String) -> bool:
	for tick in 120:
		var room := get_tree().current_scene as TransitionRoom
		if room != null and room.scene_file_path == path:
			_check(true, "loaded %s" % path.get_file())
			return true
		await get_tree().physics_frame
	_check(false, "loaded %s" % path.get_file())
	_finish()
	return false


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)


func _finish() -> void:
	print("LT-039 / LT-040 / LT-047 / LT-052 / LT-061 playable rooms: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))
