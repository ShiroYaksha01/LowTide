extends Node2D

@onready var _player: CharacterBody2D = $Player
@onready var _bell: Interactable = $DivingBellPedestal
@onready var _barrier: DeepWaterBarrier = $DeepPassageBarrier

var _failures: Array[String] = []


func _ready() -> void:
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
	print("=== LT-059 Diving Bell Underwater Traversal Verification ===")
	WorldState.new_game()
	await _wait_physics(6)

	# 1. Before Diving Bell pickup: deep diving is restricted to surface depth, horizontal swim still works
	_assert_true(not _player.can_deep_dive(), "Test 1a: can_deep_dive() is false before Diving Bell pickup")
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(460.0, 270.0) # depth = 30 px below surface (surface y = 240)
	await _wait_physics(4)
	var x0 := _player.position.x
	_set_action(&"player_down", true)
	_set_action(&"player_right", true)
	await _wait_physics(35)
	_set_action(&"player_down", false)
	_set_action(&"player_right", false)
	var pre_bell_depth: float = _player.get_water_depth()
	_assert_true(pre_bell_depth <= _player.max_surface_swim_depth + 20.0, "Test 1b: Without Bell, diving stays capped near surface (depth=%.1f <= %.1f)" % [pre_bell_depth, _player.max_surface_swim_depth + 20.0])
	_assert_true(_player.position.x > x0 + 40.0, "Test 1c: Without Bell, horizontal surface swim still works (dx=%.1f)" % (_player.position.x - x0))

	var pre_bell_vx: float = await _measure_horizontal_swim_speed()

	# 2. Collect Diving Bell on pedestal via E -> unlocks deep diving & barrier live
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_bell.position.x, 224.0)
	await _wait_physics(16)
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(_player.can_deep_dive() and _barrier.can_enter(), "Test 2: Collecting Diving Bell unlocked deep diving and DeepPassageBarrier live")

	# 3. After Diving Bell pickup: player dives freely into deep chamber (>220 px depth) and swims faster
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(460.0, 270.0)
	await _wait_physics(4)
	_set_action(&"player_down", true)
	await _wait_physics(55)
	_set_action(&"player_down", false)
	var post_bell_depth: float = _player.get_water_depth()
	_assert_true(post_bell_depth > 220.0 and _player.position.y > 460.0, "Test 3a: With Bell, player dove freely into deep chamber (depth=%.1f, y=%.1f)" % [post_bell_depth, _player.position.y])

	var post_bell_vx: float = await _measure_horizontal_swim_speed()
	_assert_true(is_equal_approx(post_bell_vx, pre_bell_vx * _player.diving_bell_swim_multiplier) and post_bell_vx > pre_bell_vx,
			"Test 3b: With Bell, horizontal swim speed increased by the configured multiplier (post=%.1f vs pre=%.1f)" % [post_bell_vx, pre_bell_vx])

	# 4. WorldState.new_game() revokes deep dive and buoyancy lifts player back toward surface
	WorldState.new_game()
	await _wait_physics(4)
	_assert_true(not _player.can_deep_dive() and not _barrier.can_enter(), "Test 4a: WorldState.new_game() revoked deep-dive ability")
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(460.0, 360.0) # deeper than max_surface_swim_depth (120 px deep)
	await _wait_physics(30)
	_assert_true(_player.get_water_depth() < 100.0, "Test 4b: Without Bell, buoyancy lifted player back toward surface (depth=%.1f)" % _player.get_water_depth())

	if _failures.is_empty():
		print("=== ALL LT-059 DIVING BELL TRAVERSAL TESTS PASSED ===")
	else:
		print("=== LT-059 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)


func _measure_horizontal_swim_speed() -> float:
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(460.0, 270.0)
	await _wait_physics(4)
	_set_action(&"player_right", true)
	await _wait_physics(25)
	var horizontal_speed: float = _player.velocity.x
	_set_action(&"player_right", false)
	return horizontal_speed
