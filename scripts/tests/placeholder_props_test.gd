extends Node2D

@onready var _tiles: TileMapLayer = $PlaceholderTiles
@onready var _player: CharacterBody2D = $Player
@onready var _checkpoint: Interactable = $CheckpointLamp
@onready var _switch: Interactable = $PuzzleSwitch
@onready var _bell: Interactable = $DivingBellPedestal
@onready var _gate: StaticBody2D = $PlaceholderGate

var _failures: Array[String] = []


func _ready() -> void:
	_build_showcase_layout()
	call_deferred("_run_all_tests")


func _build_showcase_layout() -> void:
	# Floor row at y = 14 (top surface y = 448), fill below at y = 15..16
	for x in range(0, 32):
		_tiles.set_cell(Vector2i(x, 14), 0, Vector2i(0, 0))
		_tiles.set_cell(Vector2i(x, 15), 0, Vector2i(1, 0))
		_tiles.set_cell(Vector2i(x, 16), 0, Vector2i(1, 0))
	# Left/right pillar walls
	for y in range(6, 14):
		_tiles.set_cell(Vector2i(0, y), 0, Vector2i(3, 0))
		_tiles.set_cell(Vector2i(31, y), 0, Vector2i(3, 0))
	# One-way platform at y = 12 (top surface y = 384, 64px above floor)
	for x in range(4, 9):
		_tiles.set_cell(Vector2i(x, 12), 0, Vector2i(2, 0))
	# Visual hazard strip & background accent showcase
	for x in range(26, 29):
		_tiles.set_cell(Vector2i(x, 13), 0, Vector2i(4, 0))
	for x in range(10, 22):
		_tiles.set_cell(Vector2i(x, 11), 0, Vector2i(5, 0))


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


func _tap_action(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().physics_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _run_all_tests() -> void:
	print("=== LT-032 Placeholder Tiles & Props Verification ===")
	WorldState.new_game()
	await _wait_physics(6)

	# 1. TileSet solid ground & one-way platform collision
	_assert_true(_tiles.tile_set != null and _tiles.tile_set.get_source_count() == 1, "Test 1a: Placeholder TileSet loaded")
	_assert_true(_player.is_on_floor() and absf(_player.position.y - 448.0) < 1.0, "Test 1b: Player grounded on solid ground tile (y=%.1f)" % _player.position.y)

	_player.position = Vector2(208.0, 448.0)
	await _wait_physics(4)
	await _tap_action(&"player_jump")
	await _wait_physics(56)
	_assert_true(_player.is_on_floor() and absf(_player.position.y - 384.0) < 1.5, "Test 1c: Player jumped through and landed on one-way platform tile (y=%.1f)" % _player.position.y)

	# 2. CheckpointLamp interaction
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_checkpoint.position.x, 448.0)
	await _wait_physics(25)
	_assert_true(_checkpoint.can_interact(), "Test 2a: CheckpointLamp starts usable")
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.checkpoint_room == &"r2" and not _checkpoint.can_interact(), "Test 2b: CheckpointLamp activated via E and updated WorldState")

	# 3. PuzzleSwitch tide-gated interaction
	_player.position = Vector2(_switch.position.x, 448.0)
	await _wait_physics(6)
	_assert_true(not _switch.can_interact(), "Test 3a: High-tide PuzzleSwitch disabled at LOW tide")
	WorldState.tide = GameTypes.Tide.HIGH
	await _wait_physics(2)
	_assert_true(_switch.can_interact(), "Test 3b: High-tide PuzzleSwitch enabled at HIGH tide")
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.has_flag(Ids.R4_SWITCH_HIGH) and not _switch.can_interact(), "Test 3c: PuzzleSwitch set flag on E and disabled itself")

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

	if _failures.is_empty():
		print("=== ALL LT-032 PLACEHOLDER TILES & PROPS TESTS PASSED ===")
	else:
		print("=== LT-032 TESTS FAILED: %d ===" % _failures.size())
