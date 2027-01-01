extends Node2D

@onready var _tiles: TileMapLayer = $PlaceholderTiles
@onready var _player: CharacterBody2D = $Player
@onready var _checkpoint: Area2D = $CheckpointLamp
@onready var _tide_controller = $TideController
@onready var _tide_pool = $TidePool
@onready var _tide_anchor: Interactable = $TideAnchor
@onready var _tide_label: Label = $TideLabel
@onready var _switch: Interactable = $PuzzleSwitch
@onready var _bell: Interactable = $DivingBellPedestal
@onready var _gate: StaticBody2D = $PlaceholderGate
@onready var _spike_hazard: Area2D = $SpikeHazard

var _failures: Array[String] = []
var _checkpoint_signals := 0
var _hazard_hits := 0


func _ready() -> void:
	_build_showcase_layout()
	_spike_hazard.body_entered.connect(_on_spike_hazard_body_entered)
	WorldState.checkpoint_changed.connect(_on_checkpoint_changed)
	WorldState.tide_changed.connect(_on_tide_changed)
	_on_tide_changed(WorldState.tide)
	call_deferred("_run_all_tests")


func _build_showcase_layout() -> void:
	# Main solid floor x = 0..28 (y = 14, top surface y = 448), fill below at y = 15..19
	for x in range(0, 29):
		_tiles.set_cell(Vector2i(x, 14), 0, Vector2i(0, 0))
		for y in range(15, 20):
			_tiles.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
	# Recessed tide basin floor x = 29..34 (top surface y = 576, matching TidePool bottom)
	for x in range(29, 35):
		_tiles.set_cell(Vector2i(x, 18), 0, Vector2i(0, 0))
		_tiles.set_cell(Vector2i(x, 19), 0, Vector2i(1, 0))
	# Left & right pillar walls inside the default 1152x648 viewport
	for y in range(4, 14):
		_tiles.set_cell(Vector2i(0, y), 0, Vector2i(3, 0))
	for y in range(4, 19):
		_tiles.set_cell(Vector2i(35, y), 0, Vector2i(3, 0))
	# One-way platform at y = 12 (top surface y = 384, 64px above floor)
	for x in range(4, 9):
		_tiles.set_cell(Vector2i(x, 12), 0, Vector2i(2, 0))
	# Visual hazard spike strip aligned with SpikeHazard Area2D beyond the gate (x = 26..28 -> 832..928)
	for x in range(26, 29):
		_tiles.set_cell(Vector2i(x, 13), 0, Vector2i(4, 0))
	# Recessed background accent row for depth contrast
	for x in range(10, 22):
		_tiles.set_cell(Vector2i(x, 11), 0, Vector2i(5, 0))


func _on_spike_hazard_body_entered(body: Node2D) -> void:
	if body.has_method(&"take_hit"):
		_hazard_hits += 1
		body.call(&"take_hit")


func _on_checkpoint_changed(_room: StringName, _spawn: StringName) -> void:
	_checkpoint_signals += 1


func _on_tide_changed(tide: GameTypes.Tide) -> void:
	_tide_label.text = "Tide Basin (High)" if tide == GameTypes.Tide.HIGH else "Tide Basin (Low)"


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		push_error("[FAIL] " + msg)
		print("[FAIL] ", msg)
		_failures.append(msg)


func _wait_physics(frames: int) -> void:
	for _i in range(frames):
		await get_tree().physics_frame


func _set_action(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap_action(action: StringName) -> void:
	_set_action(action, true)
	await get_tree().physics_frame
	_set_action(action, false)


func _run_all_tests() -> void:
	print("=== LT-032 Placeholder Tiles & Props Verification ===")
	WorldState.new_game()
	_checkpoint_signals = 0
	_hazard_hits = 0
	await _wait_physics(6)

	# 1. TileSet solid ground & one-way platform collision
	_assert_true(_tiles.tile_set != null and _tiles.tile_set.get_source_count() == 1, "Test 1a: Placeholder TileSet loaded")
	_assert_true(_player.is_on_floor() and absf(_player.position.y - 448.0) < 1.0, "Test 1b: Player grounded on solid ground tile (y=%.1f)" % _player.position.y)

	_player.position = Vector2(208.0, 448.0)
	await _wait_physics(4)
	_set_action(&"player_jump", true)
	await _wait_physics(57)
	_set_action(&"player_jump", false)
	_assert_true(_player.is_on_floor() and absf(_player.position.y - 384.0) < 1.5, "Test 1c: Player jumped through and landed on one-way platform tile (y=%.1f)" % _player.position.y)

	# 2. Touch-activated CheckpointLamp (no E press) + repeat contact idempotency (LT-018)
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_checkpoint.position.x - 56.0, 448.0)
	await _wait_physics(10)
	_assert_true(WorldState.checkpoint_room == Ids.R1 and not _checkpoint.call(&"is_active_checkpoint"), "Test 2a: Checkpoint starts at R1 before touching lamp")

	_set_action(&"player_right", true)
	await _wait_physics(22)
	_set_action(&"player_right", false)
	await _wait_physics(4)
	_assert_true(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT and _checkpoint_signals == 1, "Test 2b: Walking into CheckpointLamp activated R2 checkpoint without E (signals=%d)" % _checkpoint_signals)

	# Walk out and touch again -> state unchanged, no extra signal
	_set_action(&"player_left", true)
	await _wait_physics(22)
	_set_action(&"player_left", false)
	await _wait_physics(4)
	_set_action(&"player_right", true)
	await _wait_physics(22)
	_set_action(&"player_right", false)
	await _wait_physics(4)
	_assert_true(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT and _checkpoint_signals == 1, "Test 2c: Repeat contact left checkpoint state unchanged (signals=%d)" % _checkpoint_signals)

	# 3. TideAnchor visibly raises TidePool waterline + enables high-tide PuzzleSwitch
	var low_surface_y: float = _tide_pool.get_surface_y()
	_assert_true(not _switch.can_interact(), "Test 3a: High-tide PuzzleSwitch disabled at LOW tide")
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_tide_anchor.position.x, 448.0)
	await _wait_physics(16)
	await _tap_action(&"player_interact")
	await _wait_physics(45)
	var high_surface_y: float = _tide_pool.get_surface_y()
	_assert_true(WorldState.tide == GameTypes.Tide.HIGH and not _tide_controller.is_changing and high_surface_y < low_surface_y - 60.0, "Test 3b: TideAnchor raised TidePool waterline (low_y=%.1f -> high_y=%.1f)" % [low_surface_y, high_surface_y])

	_player.position = Vector2(_switch.position.x, 448.0)
	await _wait_physics(6)
	_assert_true(_switch.can_interact(), "Test 3c: High-tide PuzzleSwitch enabled at HIGH tide")
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.has_flag(Ids.R4_SWITCH_HIGH) and not _switch.can_interact(), "Test 3d: PuzzleSwitch set flag on E and disabled itself")

	# 4. PlaceholderGate still locked before Diving Bell
	_assert_true(not _gate.call(&"is_open"), "Test 4a: PlaceholderGate stays locked until all requirements met")

	# 5. DivingBellPedestal pickup & gate unlock
	_player.position = Vector2(_bell.position.x, 448.0)
	await _wait_physics(6)
	_assert_true(_bell.can_interact(), "Test 5a: DivingBellPedestal starts usable")
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.has_ability(Ids.DIVING_BELL) and not _bell.can_interact(), "Test 5b: DivingBellPedestal granted DIVING_BELL and disabled itself")
	_assert_true(not _bell.get_node("BellDome").visible, "Test 5c: DivingBellPedestal hid BellDome after pickup")

	await _wait_physics(2)
	_assert_true(_gate.call(&"is_open") and _gate.get_node("Collider").disabled, "Test 6: PlaceholderGate opened and disabled collision once flag + ability met")

	# 7. Spike hazard beyond gate triggers player.take_hit() on contact
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_gate.position.x + 28.0, 448.0)
	await _wait_physics(6)
	_set_action(&"player_right", true)
	var hurt_triggered := false
	for _f in range(30):
		await get_tree().physics_frame
		if _hazard_hits > 0 and _player._action == &"hurt":
			hurt_triggered = true
			break
	_set_action(&"player_right", false)
	await _wait_physics(25)
	_assert_true(hurt_triggered and _hazard_hits >= 1, "Test 7: Walking into red spikes triggered hazard take_hit() (hits=%d)" % _hazard_hits)

	if _failures.is_empty():
		print("=== ALL LT-032 PLACEHOLDER TILES & PROPS TESTS PASSED ===")
	else:
		print("=== LT-032 TESTS FAILED: %d ===" % _failures.size())
