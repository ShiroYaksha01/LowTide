extends Node2D

@onready var _player: CharacterBody2D = $Player
@onready var _barrier: DeepWaterBarrier = $DeepWaterBarrier
@onready var _bell: Interactable = $DivingBellPedestal

var _failures: Array[String] = []
var _access_events: Array[bool] = []


func _ready() -> void:
	_barrier.access_changed.connect(func(allowed: bool): _access_events.append(allowed))
	call_deferred("_run_all_tests")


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
	print("=== LT-049 Diving Bell Water Access Checks Verification ===")
	WorldState.new_game()
	_access_events.clear()
	await _wait_physics(6)

	# 1. Barrier starts blocked before Diving Bell pickup
	_assert_true(not _barrier.can_enter() and not _barrier.get_node("CollisionShape2D").disabled, "Test 1a: DeepWaterBarrier starts locked before Diving Bell pickup")

	# Attempt to dive past barrier at y = 320 -> must be stopped above y = 320
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(560.0, 290.0)
	await _wait_physics(4)
	_set_action(&"player_down", true)
	await _wait_physics(30)
	_set_action(&"player_down", false)
	_assert_true(_player.position.y <= 321.5, "Test 1b: Player blocked from diving past DeepWaterBarrier without Bell (y=%.1f <= 321.5)" % _player.position.y)

	# 2. Collect Diving Bell on pedestal via E -> barrier unlocks live
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_bell.position.x, 224.0)
	await _wait_physics(16)
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.has_ability(Ids.DIVING_BELL), "Test 2a: DivingBellPedestal granted DIVING_BELL")
	_assert_true(_barrier.can_enter() and _barrier.get_node("CollisionShape2D").disabled, "Test 2b: DeepWaterBarrier unlocked live and disabled collision")
	_assert_true(_access_events == [true], "Test 2c: access_changed(true) emitted once on unlock")

	# 3. Dive through unlocked barrier into deep chamber
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(560.0, 290.0)
	await _wait_physics(4)
	_set_action(&"player_down", true)
	await _wait_physics(40)
	_set_action(&"player_down", false)
	_assert_true(_player.is_underwater() and _player.position.y > 400.0, "Test 3: Player swam freely through unlocked DeepWaterBarrier (y=%.1f)" % _player.position.y)

	# 4. High-tide combined check (R2->R6 predicate)
	_barrier.require_high_tide = true
	WorldState.tide = GameTypes.Tide.LOW
	await _wait_physics(2)
	_assert_true(not _barrier.can_enter() and not _barrier.get_node("CollisionShape2D").disabled, "Test 4a: With require_high_tide=true, LOW tide re-blocks even with Bell")
	WorldState.tide = GameTypes.Tide.HIGH
	await _wait_physics(2)
	_assert_true(_barrier.can_enter() and _barrier.get_node("CollisionShape2D").disabled, "Test 4b: HIGH tide + Bell unlocks combined barrier")

	# 5. WorldState.new_game() re-locks barrier cleanly
	_barrier.require_high_tide = false
	WorldState.new_game()
	await _wait_physics(2)
	_assert_true(not _barrier.can_enter() and not _barrier.get_node("CollisionShape2D").disabled, "Test 5: WorldState.new_game() re-locked DeepWaterBarrier")

	if _failures.is_empty():
		print("=== ALL LT-049 DIVING BELL WATER ACCESS TESTS PASSED ===")
	else:
		print("=== LT-049 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)
