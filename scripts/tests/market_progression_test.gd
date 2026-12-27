extends Node
## Exercises the required market route with every enemy active and the Tollkeeper undefeated.

const R2: String = "res://scenes/rooms/r2_shallows_hub.tscn"
const R3: String = "res://scenes/rooms/r3_flooded_street.tscn"
const R4: String = "res://scenes/rooms/r4_market_entrance.tscn"
const R5: String = "res://scenes/rooms/r5_sunken_archive.tscn"
const Tollkeeper = preload("res://scripts/enemies/tollkeeper.gd")
const TidePool = preload("res://scripts/world/tide_pool.gd")
const DoorHint = preload("res://scripts/ui/input_hint.gd")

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
	var initial_direction: float = boss._direction
	var switch_low: Node2D = market.get_node("SW1")
	var wheel: Node2D = market.get_node("Sluice")
	var pool: TidePool = market.get_node("TidePool")
	var fish_crate: Node2D = market.get_node("FishCrate")
	var balcony: Node2D = market.get_node("Geometry/AuctionBalcony")
	var sigil: Node2D = market.get_node("SigilChest")
	var ferry: Node2D = market.get_node("FerryDoor")
	var return_sign: DoorHint = market.get_node("Door/Sign")
	var ferry_sign: DoorHint = market.get_node("FerryDoor/Sign")
	_check(boss.is_physics_processing() and market.get_node("WalkwaySentry").is_physics_processing()
			and market.get_node("WalkwayMoth").is_physics_processing(), "all R4 enemies start active")
	_check(return_sign.is_visible_in_tree() and return_sign.prompt_text == "{interact} Return to R3"
			and ferry_sign.is_visible_in_tree() and ferry_sign.prompt_text.contains("Both locks needed"),
			"the R3 return prompt and ferry requirements are visible on entry")

	await _move_to(player, switch_low.position.x, false, true)
	await _tap(KEY_E)
	await _ticks(32)
	if not _check(WorldState.tide == GameTypes.Tide.LOW and WorldState.has_flag(Ids.R4_SWITCH_LOW),
			"the lower walkway reaches SW1 at Low Tide"):
		return
	_check(ferry_sign.is_visible_in_tree() and ferry_sign.prompt_text.contains("Needs Tide Sigil"),
			"the ferry prompt lists the remaining lock")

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

	await _move_to(player, 2010.0, false, true)
	if not _check(is_instance_valid(boss) and boss.state != Tollkeeper.State.SLEEP
			and boss.health > 0 and _cp1_active(),
			"walking onto the arena floor starts the fight and keeps CP1"):
		return
	await _move_to(player, 2460.0, false, true)
	if not _check(is_instance_valid(player) and player.is_on_floor()
			and absf(player.position.y - balcony.position.y) < 2.0
			and not WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED),
			"the auction stairs reach the balcony during the encounter"):
		return
	await _move_to(player, 2024.0, false, true)
	await _move_to(player, 1620.0, true)
	if not _check(is_instance_valid(boss) and boss.state == Tollkeeper.State.SLEEP and boss.position == initial_position
			and boss._direction == initial_direction and boss.health == Tollkeeper.MAX_HEALTH
			and boss.waves.is_empty() and boss.bells.is_empty(), "leaving the arena resets the encounter"):
		return
	await _move_to(player, 1295.0, true)
	if not _check(is_instance_valid(player) and player.is_on_floor()
			and absf(player.position.y - fish_crate.position.y) < 2.0,
			"the balcony and catwalk route lands on the raised fish crate"):
		return
	await _move_to(player, sigil.position.x, true)
	await _tap(KEY_E)
	await _ticks(36)
	if not _check(WorldState.has_flag(Ids.R4_SWITCH_HIGH) and Rules.are_r4_locks_open()
			and ferry_sign.prompt_text == "{interact} Boat to R2", "SW2 unlocks the ferry at High Tide"):
		return

	await _move_to(player, 1090.0)
	await _move_to(player, ferry.position.x)
	await _tap(KEY_E)
	hub = await _wait_for_room(R2, Ids.SPAWN_FROM_R4)
	if hub == null:
		return
	_check(_recoveries.is_empty() and _cp1_active() and Rules.are_r4_locks_open(),
			"the ferry reaches R2 with both locks and CP1 intact and no intervening recovery")
	# Board again at each arrival without moving, before any checkpoint reload or Bell pickup.
	await _ticks(10)
	await _tap(KEY_E)
	market = await _wait_for_room(R4, Ids.SPAWN_FROM_R2)
	if market == null:
		return
	await _ticks(10)
	_check(WorldState.tide == GameTypes.Tide.LOW and not WorldState.has_ability(Ids.DIVING_BELL)
			and market.get_node("Floodgate/Blocker").disabled, "immediate return restores the open gate")
	await _tap(KEY_E)
	hub = await _wait_for_room(R2, Ids.SPAWN_FROM_R4)
	if hub == null:
		return
	await _ticks(10)
	_check(hub.player.is_on_floor() and not hub.player.is_underwater()
			and WorldState.tide == GameTypes.Tide.LOW and hub.get_node("BoatRoute").visible,
			"Low Tide ferry returns to a dry, usable R2 dock")
	await _tap(KEY_R)
	for tick: int in 180:
		if not _recoveries.is_empty():
			break
		await _ticks(1)
	hub = get_tree().current_scene as TransitionRoom
	_check(hub != null and _recoveries == [Respawn.REASON_RESET] and _cp1_active()
			and hub.arrival_spawn_id == Ids.SPAWN_CHECKPOINT
			and hub.player.position.distance_to(hub.find_spawn(Ids.SPAWN_CHECKPOINT).position) < 2.0,
			"Reset returns to CP1 after the ferry")
	_check(WorldState.has_flag(Ids.R4_SWITCH_LOW) and WorldState.has_flag(Ids.R4_SWITCH_HIGH)
			and Rules.are_r4_locks_open() and not WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED),
			"both switch flags and the unlocked shortcut persist with the boss undefeated")
	if hub == null or not _cp1_active():
		return
	await _ticks(60)
	await _move_to(hub.player, hub.find_spawn(Ids.SPAWN_FROM_R4).position.x)
	if not _check(hub.get_node("BoatRoute").visible and not WorldState.has_ability(Ids.DIVING_BELL),
			"the R2 ferry is available after reset before collecting the Bell"):
		return
	await _tap(KEY_E)
	market = await _wait_for_room(R4, Ids.SPAWN_FROM_R2)
	if market == null:
		return
	await _ticks(10)
	player = market.player
	_check(player.is_on_floor() and not player.is_underwater() and WorldState.tide == GameTypes.Tide.LOW
			and player.position.distance_to(market.get_node("FerryDoor").position) < 2.0
			and market.get_node("Floodgate/Blocker").disabled,
			"return ferry lands dry at the Low Tide dock with the gate already clear")
	# Walk from the dock across the balcony, drop past the lift, and cross the gate.
	await _move_to(player, 2460.0, false, true)
	await _move_to(player, market.get_node("ArchiveDoor").position.x, false, true)
	if not _check(is_instance_valid(player) and player.is_on_floor()
			and player.position.x > market.get_node("Floodgate").position.x
			and not WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED)
			and not WorldState.has_ability(Ids.LANTERN_DASH),
			"the open Floodgate is passable without defeating the Tollkeeper or using Dash"):
		return
	await _tap(KEY_E)
	var archive: TransitionRoom = await _wait_for_room(R5, Ids.SPAWN_FROM_R4)
	if archive == null:
		return
	await _ticks(10)
	_check(archive.player.is_on_floor() and not archive.player.is_underwater()
			and WorldState.tide == GameTypes.Tide.LOW and not WorldState.has_ability(Ids.DIVING_BELL),
			"the shortcut leads to a dry Archive arrival before pickup")
	await _move_to(archive.player, archive.get_node("MarketDoor").position.x)
	await _tap(KEY_E)
	market = await _wait_for_room(R4, Ids.SPAWN_FROM_R5)
	if market == null:
		return
	await _ticks(10)
	_check(Rules.are_r4_locks_open() and market.get_node("Floodgate/Blocker").disabled
			and market.get_node("FerryDoor/Sign").prompt_text == "{interact} Boat to R2"
			and _recoveries == [Respawn.REASON_RESET], "Archive return keeps both routes open")


func _cp1_active() -> bool:
	return WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT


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
