extends Node2D

const Player = preload("res://scripts/player/player.gd")

@onready var _player: Player = $Player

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
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _run_all_tests() -> void:
	print("=== LT-048 Deep-Water Movement Verification ===")
	WorldState.new_game()
	WorldState.gain_ability(Ids.DIVING_BELL)
	await _wait_physics(6)

	# 1. Starts dry on left deck
	_assert_true(not _player.is_underwater() and _player.is_on_floor(), "Test 1: Starts dry and grounded on LeftDeck")

	# Cross the surface at terminal velocity. A floor collision must not count as drag.
	_player.position = Vector2(300.0, 180.0)
	_player.velocity = Vector2(0.0, _player.max_fall_speed)
	var peak_speed: float = 0.0
	var hit_floor: bool = false
	for frame in range(75):
		await get_tree().physics_frame
		if _player.is_underwater():
			peak_speed = maxf(peak_speed, _player.velocity.length())
			hit_floor = hit_floor or _player.is_on_floor()
	_assert_true(peak_speed > 0.0 and peak_speed <= _player.swim_speed.y,
			"Water entry limits fall speed (peak=%.1f)" % peak_speed)
	_assert_true(_player.is_underwater() and _player.get_water_depth() > 30.0
			and not hit_floor and _player.velocity.is_zero_approx(),
			"Drag stopped the fall above the floor (depth=%.1f)" % _player.get_water_depth())

	# 3. 4-axis & diagonal underwater movement + drag settling
	_player.position = Vector2(320.0, 480.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(4)

	var x0: float = _player.position.x
	var y0: float = _player.position.y
	_set_action(&"player_right", true)
	_set_action(&"player_down", true)
	await _wait_physics(24)
	var diagonal: Vector2 = _player.velocity
	_set_action(&"player_right", false)
	_set_action(&"player_down", false)
	_assert_true(_player.position.x > x0 + 25.0 and _player.position.y > y0 + 25.0, "Test 3a: Diagonal swim moved right and down (dx=%.1f, dy=%.1f)" % [_player.position.x - x0, _player.position.y - y0])
	var expected_diagonal: Vector2 = Vector2.ONE.normalized() * _player.swim_speed * _player.diving_bell_swim_multiplier
	_assert_true(diagonal.is_equal_approx(expected_diagonal),
			"Diagonal swim reached normalized Bell-equipped speed (%.1f)" % diagonal.length())

	# Release input -> drag brings velocity smoothly to zero
	await _wait_physics(30)
	_assert_true(_player.velocity.length() < 2.0, "Test 3c: Water drag settled velocity cleanly to rest (speed=%.2f)" % _player.velocity.length())

	# Swim left & up
	var x1: float = _player.position.x
	var y1: float = _player.position.y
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
	var hit_ceil: bool = _player.is_on_ceiling()
	var top_edge: float = _player.position.y - _body_box(_player).y
	_set_action(&"player_up", false)
	_assert_true(hit_ceil and top_edge >= 398.5, "Test 4a: Submerged ceiling stopped upward swim cleanly (top=%.1f, ceiling=400.0)" % top_edge)

	_player.velocity = Vector2.ZERO
	_player.position = Vector2(700.0, 540.0) # left of SubmergedPillar (left face x = 760)
	await _wait_physics(4)
	_set_action(&"player_right", true)
	await _wait_physics(30)
	var hit_wall: bool = _player.is_on_wall()
	var right_edge: float = _player.position.x + _body_box(_player).x * 0.5
	_set_action(&"player_right", false)
	_assert_true(hit_wall and right_edge <= 761.5, "Test 4b: Submerged wall stopped horizontal swim cleanly (right=%.1f, wall=760.0)" % right_edge)

	# 5. Surface breach & exit onto dry RightDeck (y = 224)
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(920.0, 290.0)
	await _wait_physics(4)
	_set_action(&"player_up", true)
	_set_action(&"player_right", true)
	var breached: bool = false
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

	await _test_interrupted_dash()

	if _failures.is_empty():
		print("=== ALL LT-048 DEEP-WATER MOVEMENT TESTS PASSED ===")
	else:
		print("=== LT-048 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)


func _test_interrupted_dash() -> void:
	WorldState.gain_ability(Ids.LANTERN_DASH)
	# Put the surface just above the deck so a horizontal dash can meet it.
	$DeepPool.high_depth = 380.0
	$DeepPool.initialize_tide(GameTypes.Tide.HIGH)
	_player.position = Vector2(150.0, 224.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(10)
	_set_action(&"player_right", true)
	await _wait_physics(2)
	_set_action(&"player_right", false)
	_set_action(&"player_sprint", true)
	await _wait_physics(2)
	_set_action(&"player_sprint", false)
	for frame: int in 3:
		await _wait_physics(1)
		if _player._dash_left > 0.0:
			break
	_assert_true(_player._dash_left > 0.0 and not _player.is_underwater(), "the burst starts on dry ground")
	for frame: int in 10:
		if _player.is_underwater():
			break
		await _wait_physics(1)
	_assert_true(_player.is_underwater() and _player._dash_left == 0.0 and _player._ghost_wait == 0.0
			and _player._dash_wait > 0.0, "water cancels the burst and ghost timer while the cooldown continues")
	_set_action(&"player_up", true)
	for frame: int in 24:
		if not _player.is_underwater():
			break
		await _wait_physics(1)
	_set_action(&"player_up", false)
	_assert_true(not _player.is_underwater() and _player.velocity.y < -250.0
			and absf(_player.velocity.x) < _player.DASH_SPEED, "surfacing keeps the vertical boost and leaves Dash canceled")


## The body box is read from the player scene instead of hard-coded, so a collider
## resize cannot silently invalidate these edge assertions. It did once: the box
## went 34x76 -> 28x66 and these two tests failed on stale numbers.
func _body_box(node: Node) -> Vector2:
	var shape := node.get_node(^"BodyShape") as CollisionShape2D
	return (shape.shape as RectangleShape2D).size
