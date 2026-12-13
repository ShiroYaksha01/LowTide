extends Node2D

@onready var _player: CharacterBody2D = $Player
@onready var _bell: Interactable = $DivingBellPedestal
@onready var _anchor: Interactable = $TideAnchor
@onready var _controller = $TideController
@onready var _barrier: DeepWaterBarrier = $R6Barrier
@onready var _r6_zone: Area2D = $R6EntranceZone
@onready var _from_r6: Marker2D = $FromR6Spawn

var _failures: Array[String] = []
var _r6_entered := false


func _ready() -> void:
	_r6_zone.body_entered.connect(_on_r6_zone_entered)
	call_deferred("_run_all_tests")


func _on_r6_zone_entered(body: Node2D) -> void:
	if body == _player:
		_r6_entered = true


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
	print("=== LT-060 R6 Deep-Water Entrance Physics Verification ===")
	WorldState.new_game()
	_r6_entered = false
	await _wait_physics(6)

	# 1. Unowned Bell + LOW tide -> R6 conduit barrier blocked
	_assert_true(not _barrier.can_enter(), "Test 1: R6Barrier blocked when Bell unowned and tide is LOW")

	# 2. Collect Diving Bell at LOW tide -> still blocked until HIGH tide
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_bell.position.x, 240.0)
	await _wait_physics(8)
	await _tap_action(&"player_interact")
	await _wait_physics(40)
	_assert_true(WorldState.has_ability(Ids.DIVING_BELL) and not _barrier.can_enter(), "Test 2: With Bell at LOW tide, R6Barrier remains blocked until HIGH tide")

	# 3. Raise tide at TideAnchor -> HIGH tide + Bell unlocks R6Barrier
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_anchor.position.x, 240.0)
	await _wait_physics(8)
	await _tap_action(&"player_interact")
	await _wait_physics(45)
	_assert_true(WorldState.tide == GameTypes.Tide.HIGH and not _controller.is_changing and _barrier.can_enter(), "Test 3: HIGH tide + Bell unlocked R6Barrier cleanly")

	# 4. Traverse underwater entrance route: dive down vertical shaft -> turn right through conduit -> reach R6EntranceZone
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(490.0, 310.0) # inside flooded vertical shaft
	await _wait_physics(4)
	_set_action(&"player_down", true)
	await _wait_physics(50)
	_set_action(&"player_down", false)
	_assert_true(_player.is_underwater() and _player.position.y > 490.0, "Test 4a: Dove cleanly down vertical R6 entrance shaft (y=%.1f)" % _player.position.y)

	_set_action(&"player_right", true)
	for _f in range(180):
		await get_tree().physics_frame
		if _r6_entered:
			break
	_set_action(&"player_right", false)
	_assert_true(_r6_entered and _player.position.x > 960.0, "Test 4b: Swam through submerged R6 conduit and reached R6EntranceZone (x=%.1f)" % _player.position.x)

	# 5. Simulate R6 -> R2 safe High-Tide return landing (LT-018 §7)
	_player.velocity = Vector2.ZERO
	_player.position = _from_r6.position
	await _wait_physics(10)
	_assert_true(not _player.is_underwater() and _player.is_on_floor() and WorldState.tide == GameTypes.Tide.HIGH and WorldState.has_ability(Ids.DIVING_BELL), "Test 5a: R6->R2 return landed safely at HIGH tide with Bell retained")

	# Walk from return landing to TideAnchor to verify hub access
	_set_action(&"player_left", true)
	await _wait_physics(25)
	_set_action(&"player_left", false)
	_assert_true(absf(_player.position.x - _anchor.position.x) < 40.0, "Test 5b: Return landing has direct route back to R2 TideAnchor (x=%.1f, anchor=%.1f)" % [_player.position.x, _anchor.position.x])

	if _failures.is_empty():
		print("=== ALL LT-060 R6 DEEP-WATER ENTRANCE TESTS PASSED ===")
	else:
		print("=== LT-060 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)
