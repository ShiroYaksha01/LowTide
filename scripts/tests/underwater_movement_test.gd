extends Node2D

@onready var _player: CharacterBody2D = $Player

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


func _run_all_tests() -> void:
	print("=== LT-048 Deep-Water Movement Verification ===")
	WorldState.new_game()
	WorldState.gain_ability(Ids.DIVING_BELL)
	await _wait_physics(6)

	# 1. Starts dry on left deck
	_assert_true(not _player.is_underwater() and _player.is_on_floor(), "Test 1: Starts dry and grounded on LeftDeck")

	# 2. Drop into deep water -> enters underwater state and damps fall cleanly
	_player.velocity = Vector2(0.0, 600.0)
	_player.position = Vector2(300.0, 290.0)
	await _wait_physics(65)
	_assert_true(_player.is_underwater() and _player.get_water_depth() > 60.0, "Test 2a: Entered deep water cleanly (depth=%.1f)" % _player.get_water_depth())
	_assert_true(_player.velocity.length() < 5.0 and _player.position.y < 600.0, "Test 2b: Fall momentum damped to rest without tunneling (speed=%.1f, y=%.1f)" % [_player.velocity.length(), _player.position.y])

	# 3. 4-axis & diagonal underwater movement + drag settling
	_player.position = Vector2(320.0, 480.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(4)

	var x0 := _player.position.x
	var y0 := _player.position.y
	_set_action(&"player_right", true)
	_set_action(&"player_down", true)
	await _wait_physics(24)
	var diag_speed := _player.velocity.length()
	var max_axis := maxf(_player.swim_speed.x, _player.swim_speed.y)
	_set_action(&"player_right", false)
	_set_action(&"player_down", false)
	_assert_true(_player.position.x > x0 + 25.0 and _player.position.y > y0 + 25.0, "Test 3a: Diagonal swim moved right and down (dx=%.1f, dy=%.1f)" % [_player.position.x - x0, _player.position.y - y0])
	_assert_true(diag_speed <= max_axis + 2.0, "Test 3b: Diagonal speed normalized (speed=%.1f <= %.1f)" % [diag_speed, max_axis])

	# Release input -> drag brings velocity smoothly to zero
	await _wait_physics(30)
	_assert_true(_player.velocity.length() < 2.0, "Test 3c: Water drag settled velocity cleanly to rest (speed=%.2f)" % _player.velocity.length())

	# Swim left & up
	var x1 := _player.position.x
	var y1 := _player.position.y
	_set_action(&"player_left", true)
	_set_action(&"player_up", true)
	await _wait_physics(24)
	_set_action(&"player_left", false)
	_set_action(&"player_up", false)
	_assert_true(_player.position.x < x1 - 25.0 and _player.position.y < y1 - 25.0, "Test 3d: Diagonal swim moved left and up (dx=%.1f, dy=%.1f)" % [_player.position.x - x1, _player.position.y - y1])

	# 4. Submerged ceiling & wall collision (no clipping)
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(560.0, 510.0) # beneath SubmergedCeiling (bottom y = 400)
	await _wait_physics(4)
	_set_action(&"player_up", true)
	await _wait_physics(30)
	var hit_ceil := _player.is_on_ceiling()
	var top_edge := _player.position.y - 76.0
	_set_action(&"player_up", false)
	_assert_true(hit_ceil and top_edge >= 398.5, "Test 4a: Submerged ceiling stopped upward swim cleanly (top=%.1f, ceiling=400.0)" % top_edge)

	_player.velocity = Vector2.ZERO
	_player.position = Vector2(700.0, 540.0) # left of SubmergedPillar (left face x = 760)
	await _wait_physics(4)
	_set_action(&"player_right", true)
	await _wait_physics(30)
	var hit_wall := _player.is_on_wall()
	var right_edge := _player.position.x + 17.0
	_set_action(&"player_right", false)
	_assert_true(hit_wall and right_edge <= 761.5, "Test 4b: Submerged wall stopped horizontal swim cleanly (right=%.1f, wall=760.0)" % right_edge)

	# 5. Surface breach & exit onto dry RightDeck (y = 224)
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(920.0, 290.0)
	await _wait_physics(4)
	_set_action(&"player_up", true)
	_set_action(&"player_right", true)
	var breached := false
	for _f in range(55):
		await get_tree().physics_frame
		if not _player.is_underwater():
			breached = true
		if breached and _player.is_on_floor() and _player.position.x > 952.0:
			break
	_set_action(&"player_up", false)
	_set_action(&"player_right", false)
	await _wait_physics(15)
	_assert_true(breached and not _player.is_underwater() and _player.is_on_floor() and absf(_player.position.y - 224.0) < 2.0, "Test 5: Breached surface and exited cleanly onto dry RightDeck (x=%.1f, y=%.1f)" % [_player.position.x, _player.position.y])

	if _failures.is_empty():
		print("=== ALL LT-048 DEEP-WATER MOVEMENT TESTS PASSED ===")
	else:
		print("=== LT-048 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)
