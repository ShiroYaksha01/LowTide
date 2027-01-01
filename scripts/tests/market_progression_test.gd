extends Node
## Exercises the required market route with every enemy active and the Tollkeeper undefeated.

const R2: String = "res://scenes/rooms/r2_shallows_hub.tscn"
const R3: String = "res://scenes/rooms/r3_flooded_street.tscn"
const R4: String = "res://scenes/rooms/r4_market_entrance.tscn"
const Tollkeeper = preload("res://scripts/enemies/tollkeeper.gd")
const TidePool = preload("res://scripts/world/tide_pool.gd")

var _checks: int = 0
var _failures: int = 0
var _recoveries: Array[StringName] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	Respawn.respawned.connect(_record_recovery)
	WorldState.new_game()
	await _play_route()
	print("Combat-enabled market progression: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


func _play_route() -> void:
	get_tree().change_scene_to_file(R2)
	var hub: TransitionRoom = await _wait_for_room(R2)
	if hub == null:
		return
	var lamp: Node2D = hub.get_node("CheckpointLamp")
	# Two jumps over the moorings, then along the quay past its mite.
	await _move_to(hub.player, -1090.0)
	await _move_to(hub.player, -870.0, true)
	await _move_to(hub.player, -740.0)
	await _move_to(hub.player, -520.0, true)
	await _move_to(hub.player, -80.0, true)
	await _move_to(hub.player, lamp.position.x)
	if not _check(_cp1_active(), "walking into the Ferry Hall lamp activates CP1"):
		return

	# Start the market test at the R3 doorway with the prior puzzles already solved.
	WorldState.set_flag(Ids.R2_HOIST_SOLVED)
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	RoomTransitions.go_to(Ids.R3, Ids.SPAWN_FROM_R4)
	var street: TransitionRoom = await _wait_for_room(R3)
	if street == null:
		return
	await _ticks(8)
	await _tap(KEY_E)
	var market: TransitionRoom = await _wait_for_room(R4)
	if market == null:
		return

	var player: CharacterBody2D = market.player
	var boss: Tollkeeper = market.get_node("Tollkeeper")
	var initial_position: Vector2 = boss.position
	var switch_low: Node2D = market.get_node("SW1")
	var wheel: Node2D = market.get_node("Sluice")
	var pool: TidePool = market.get_node("TidePool")
	var fish_crate: Node2D = market.get_node("FishCrate")
	var balcony: Node2D = market.get_node("Geometry/AuctionBalcony")
	var sigil: Node2D = market.get_node("SigilChest")
	var ferry: Node2D = market.get_node("FerryDoor")
	_check(boss.is_physics_processing() and market.get_node("WalkwaySentry").is_physics_processing()
			and market.get_node("WalkwayMoth").is_physics_processing(), "all R4 enemies start active")
	_check(not Rules.are_r4_locks_open(), "the ferry is locked on entry")

	# Across the two jetties of the smugglers' quay first.
	await _move_to(player, -480.0)
	await _move_to(player, -300.0, true)
	await _move_to(player, -250.0)
	await _move_to(player, -80.0, true)
	await _move_to(player, switch_low.position.x, false, true)
	await _tap(KEY_E)
	await _ticks(32)
	if not _check(WorldState.tide == GameTypes.Tide.LOW and WorldState.has_flag(Ids.R4_SWITCH_LOW),
			"the lower walkway reaches SW1 at Low Tide"):
		return
	_check(not Rules.are_r4_locks_open(), "one switch alone leaves the ferry locked")

	var low_crate_y: float = fish_crate.position.y
	await _move_to(player, wheel.position.x)
	await _tap(KEY_E)
	for tick: int in 240:
		if WorldState.tide == GameTypes.Tide.HIGH and not pool.is_transitioning:
			break
		await _ticks(1)
	if not _check(WorldState.tide == GameTypes.Tide.HIGH and not pool.is_transitioning
			and fish_crate.position.y < low_crate_y, "the wheel raises the fish crate to settled High Tide"):
		return

	await _move_to(player, 2460.0, false, true)
	if not _check(is_instance_valid(player) and player.is_on_floor()
			and absf(player.position.y - balcony.position.y) < 2.0
			and not WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED),
			"the auction stairs reach the balcony with the Tollkeeper alive"):
		return
	await _move_to(player, 2024.0, false, true)
	await _move_to(player, 1620.0, true)
	if not _check(is_instance_valid(boss) and boss.state == Tollkeeper.State.SLEEP and boss.position == initial_position
			and boss.health == Tollkeeper.MAX_HEALTH, "nothing on the market's route wakes the Tollkeeper"):
		return
	await _move_to(player, 1295.0, true)
	if not _check(is_instance_valid(player) and player.is_on_floor()
			and absf(player.position.y - fish_crate.position.y) < 2.0,
			"the balcony and catwalk route lands on the raised fish crate"):
		return
	await _move_to(player, sigil.position.x, true)
	await _tap(KEY_E)
	await _ticks(36)
	if not _check(WorldState.has_flag(Ids.R4_SWITCH_HIGH) and Rules.are_r4_locks_open(),
			"SW2 unlocks the ferry at High Tide"):
		return

	await _move_to(player, 1090.0)
	await _move_to(player, ferry.position.x)
	await _tap(KEY_E)
	hub = await _wait_for_room(R2, Ids.SPAWN_FROM_R4)
	if hub == null:
		return
	_check(_recoveries.is_empty() and _market_lamp_active() and Rules.are_r4_locks_open(),
			"the ferry reaches R2 with both locks and the market lamp intact and no intervening recovery")
	await _tap(KEY_R)
	for tick: int in 180:
		if not _recoveries.is_empty():
			break
		await _ticks(1)
	market = get_tree().current_scene as TransitionRoom
	_check(market != null and _recoveries == [Respawn.REASON_RESET] and _market_lamp_active()
			and market.scene_file_path == R4 and market.arrival_spawn_id == Ids.SPAWN_CHECKPOINT
			and market.player.position.distance_to(market.find_spawn(Ids.SPAWN_CHECKPOINT).position) < 2.0,
			"Reset returns to the market lamp, the last one passed")
	_check(WorldState.has_flag(Ids.R4_SWITCH_LOW) and WorldState.has_flag(Ids.R4_SWITCH_HIGH)
			and Rules.are_r4_locks_open() and not WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED),
			"both switch flags and the unlocked shortcut persist with the boss undefeated")


func _cp1_active() -> bool:
	return WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT


## The way in from R3 leads past this lamp, so everyone who fights the Tollkeeper has lit it.
func _market_lamp_active() -> bool:
	return WorldState.checkpoint_room == Ids.R4 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT


func _record_recovery(reason: StringName, _room: StringName, _spawn: StringName) -> void:
	_recoveries.append(reason)


func _move_to(player: CharacterBody2D, x: float, jump: bool = false, sprint: bool = false) -> void:
	if not is_instance_valid(player):
		return
	var direction: float = signf(x - player.position.x)
	var key: Key = KEY_A if direction < 0.0 else KEY_D
	_send_key(key, true)
	if sprint:
		_send_key(KEY_SPACE, true)
	if jump:
		_send_key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)
	for tick: int in 360:
		if not is_instance_valid(player) or (x - player.position.x) * direction <= 0.0:
			break
		await _ticks(1)
	_send_key(key, false)
	if sprint:
		_send_key(KEY_SPACE, false)
	if jump:
		_send_key(KEY_SHIFT, false, KEY_LOCATION_RIGHT)
	await _ticks(42 if jump else 10)


func _tap(key: Key) -> void:
	await get_tree().process_frame
	_send_key(key, true)
	await _ticks(2)
	_send_key(key, false)
	await get_tree().process_frame


func _send_key(key: Key, pressed: bool, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.location = location
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for tick: int in count:
		await get_tree().physics_frame


func _wait_for_room(path: String, spawn: StringName = &"") -> TransitionRoom:
	for tick: int in 180:
		var room: TransitionRoom = get_tree().current_scene as TransitionRoom
		if room != null and room.scene_file_path == path and (spawn == &"" or room.arrival_spawn_id == spawn):
			_check(true, "arrived in %s" % path.get_file())
			return room
		await _ticks(1)
	_check(false, "arrived in %s" % path.get_file())
	return null


func _check(passed: bool, description: String) -> bool:
	_checks += 1
	if passed:
		print("PASS ", description)
	else:
		_failures += 1
		var room: TransitionRoom = get_tree().current_scene as TransitionRoom
		printerr("FAIL ", description, " (player at ", room.player.position if room != null else Vector2.ZERO, ")")
	return passed
