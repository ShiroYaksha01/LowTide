extends Node2D

const R3: String = "res://scenes/rooms/r3_flooded_street.tscn"
const R4: String = "res://scenes/rooms/r4_market_entrance.tscn"
const TideController = preload("res://scripts/tests/tide_test_controller.gd")

@onready var _controller = $TideController
@onready var _pool = $TidePool
@onready var _raft = $TideRaft
@onready var _anchor = $TideAnchor
@onready var _blocker: TideBlocker = $HighTideBlocker
@onready var _low_ceiling: StaticBody2D = $LowCeiling
@onready var _player: CharacterBody2D = $Player

var _failures: Array[String] = []
var _refused_count := 0
var _last_refused_target: GameTypes.Tide = GameTypes.Tide.LOW


func _ready() -> void:
	_controller.change_refused.connect(_on_change_refused)
	call_deferred("_run_all_tests")


func _on_change_refused(target: GameTypes.Tide) -> void:
	_refused_count += 1
	_last_refused_target = target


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
	print("=== LT-038 Tide-Switch Collision & Softlock Guard Verification ===")
	await _wait_physics(6)

	# Disable low ceiling initially for Tests 1-3
	_low_ceiling.get_node("Shape").disabled = true
	await _wait_physics(2)

	# Test 1: TideBlocker refuses HIGH tide when player overlaps blocker zone, then succeeds when clear
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_blocker.position.x, 460.0)
	await _wait_physics(6)
	var before_refusals := _refused_count
	var accepted1: bool = _controller.request_toggle()
	_assert_true(not accepted1 and WorldState.tide == GameTypes.Tide.LOW, "Test 1a: TideBlocker refused LOW->HIGH while player inside zone")
	_assert_true(_refused_count == before_refusals + 1 and _last_refused_target == GameTypes.Tide.HIGH, "Test 1b: change_refused signal emitted for HIGH tide")

	# Move player out of blocker to TideAnchor and press E
	_player.position = Vector2(_anchor.position.x, 460.0)
	await _wait_physics(6)
	await _tap_action(&"player_interact")
	await _wait_physics(45)
	_assert_true(WorldState.tide == GameTypes.Tide.HIGH and not _controller.is_changing, "Test 1c: After moving clear, E on TideAnchor switched to HIGH and settled")

	# Test 2: Rapid repeat toggle during transition (S-01) does not desync state
	var start_ok: bool = _controller.request_toggle() # HIGH -> LOW
	var mid_ok: bool = _controller.request_toggle() # must be rejected while is_changing
	await _wait_physics(30)
	_assert_true(start_ok and not mid_ok, "Test 2a: Mid-transition toggle rejected while is_changing")
	_assert_true(WorldState.tide == GameTypes.Tide.LOW and not _controller.is_changing, "Test 2b: Water, raft, and WorldState settled cleanly to LOW")

	# Test 3: TideRaft underside overlap refuses HIGH -> LOW lowering
	_controller.request_toggle() # LOW -> HIGH
	await _wait_physics(30)
	_assert_true(WorldState.tide == GameTypes.Tide.HIGH, "Test 3a: Setup at HIGH tide for underside overlap check")
	# Place player directly at the LOW-tide raft destination position (underneath raised raft)
	var low_deck_y: float = _pool.to_global(Vector2(0.0, -_pool.low_depth)).y - _raft.freeboard
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_raft.global_position.x, low_deck_y + 12.0)
	await _wait_physics(4)
	before_refusals = _refused_count
	var lower_ok: bool = _controller.request_toggle()
	_assert_true(not lower_ok and WorldState.tide == GameTypes.Tide.HIGH, "Test 3b: TideRaft refused HIGH->LOW when player occupies lower destination")
	_assert_true(_refused_count == before_refusals + 1 and _last_refused_target == GameTypes.Tide.LOW, "Test 3c: change_refused emitted for unsafe LOW transition")

	# Move player clear and lower to LOW
	_player.position = Vector2(_anchor.position.x, 460.0)
	await _wait_physics(6)
	_assert_true(_controller.request_toggle(), "Test 3d: Moving clear allows HIGH->LOW transition")
	await _wait_physics(30)
	_assert_true(WorldState.tide == GameTypes.Tide.LOW and not _controller.is_changing, "Test 3e: Settled back to LOW cleanly")

	# Test 4: TideRaft rider ceiling-crush refusal (LOW -> HIGH)
	_low_ceiling.get_node("Shape").disabled = false
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_raft.global_position.x, _raft.global_position.y - 16.0)
	await _wait_physics(8)
	before_refusals = _refused_count
	var crush_ok: bool = _controller.request_toggle()
	_assert_true(not crush_ok and WorldState.tide == GameTypes.Tide.LOW, "Test 4a: TideRaft refused LOW->HIGH when rising would crush rider into ceiling")
	_assert_true(_refused_count == before_refusals + 1 and _last_refused_target == GameTypes.Tide.HIGH, "Test 4b: change_refused emitted for rider ceiling crush")

	# Remove ceiling obstruction -> rider is safely carried up to HIGH tide
	_low_ceiling.get_node("Shape").disabled = true
	await _wait_physics(4)
	var safe_ride_ok: bool = _controller.request_toggle()
	await _wait_physics(30)
	_assert_true(safe_ride_ok and WorldState.tide == GameTypes.Tide.HIGH and not _controller.is_changing, "Test 4c: With clear headroom, TideRaft safely carried rider to HIGH tide")
	_assert_true(_player.global_position.y <= _raft.global_position.y + 4.0, "Test 4d: Rider remained on/above raft deck (player_y=%.1f, raft_y=%.1f)" % [_player.global_position.y, _raft.global_position.y])

	for child: Node in get_children():
		child.queue_free()
	await _wait_physics(3)
	await _test_room_feedback(R3, ^"TideSocket", ^"FloatingLog", "log", Vector2(982, 374))
	await _test_room_feedback(R4, ^"Sluice", ^"FishCrate", "fish crate", Vector2(1910, 405))

	if _failures.is_empty():
		print("=== ALL LT-038 TIDE SOFTLOCK GUARD TESTS PASSED ===")
	else:
		print("=== LT-038 TESTS FAILED: %d ===" % _failures.size())
	if get_tree().current_scene == self:
		get_tree().quit(int(not _failures.is_empty()))


func _test_room_feedback(path: String, anchor_path: NodePath, raft_path: NodePath,
	raft_name: String, anchor_feet: Vector2) -> void:
	WorldState.new_game()
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	var room: TransitionRoom = (load(path) as PackedScene).instantiate()
	add_child(room)
	var controller: TideController = room.get_node("TideController")
	var anchor: Interactable = room.get_node(anchor_path)
	var raft: Node2D = room.get_node(raft_path)
	var guide: Label = room.get_node("HUD/Guide")
	var player: CharacterBody2D = room.player
	player.position = anchor_feet
	await _wait_physics(8)
	_assert_true(anchor.can_interact() and anchor.prompt == "Raise tide",
			"%s shows the settled Low Tide prompt" % raft_name)
	await _tap_action(&"player_interact")
	await _wait_for_tide(controller, true)
	_assert_true(controller.is_changing and guide.is_visible_in_tree() and guide.text.contains("is rising")
			and not anchor.can_interact() and anchor.prompt.is_empty(),
			"%s shows rising feedback and hides the reverse action" % raft_name)
	await _tap_action(&"player_interact")
	_assert_true(controller.is_changing and WorldState.tide == GameTypes.Tide.HIGH
			and guide.text.contains("is rising"), "%s ignores repeated input while rising" % raft_name)
	await _wait_for_tide(controller, false)
	_assert_true(anchor.can_interact() and anchor.prompt == "Lower tide",
			"%s restores the action at settled High Tide" % raft_name)

	var pool_bottom: float = controller.tide_pool.global_position.y
	var low_deck: float = pool_bottom - controller.tide_pool.low_depth - raft.freeboard
	player.set_physics_process(false)
	player.position = Vector2(raft.position.x, low_deck + 12.0)
	await _wait_physics(4)
	_assert_true(not controller.request_toggle() and guide.text.contains("path blocked")
			and anchor.prompt == "Lower tide" and WorldState.tide == GameTypes.Tide.HIGH,
			"%s explains the refusal and lets the player retry" % raft_name)
	player.position = anchor_feet
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	await _wait_physics(6)
	await _tap_action(&"player_interact")
	await _wait_for_tide(controller, true)
	_assert_true(controller.is_changing and guide.text.contains("is lowering")
			and not anchor.can_interact() and anchor.prompt.is_empty(),
			"%s shows lowering feedback and hides the reverse action" % raft_name)
	await _tap_action(&"player_interact")
	_assert_true(controller.is_changing and WorldState.tide == GameTypes.Tide.LOW
			and guide.text.contains("is lowering"), "%s ignores repeated input while lowering" % raft_name)
	await _wait_for_tide(controller, false)
	_assert_true(anchor.can_interact() and anchor.prompt == "Raise tide",
			"%s restores the action at settled Low Tide" % raft_name)
	room.queue_free()
	await _wait_physics(3)


func _wait_for_tide(controller: TideController, changing: bool) -> void:
	for frame: int in 240:
		if controller.is_changing == changing:
			return
		await _wait_physics(1)
