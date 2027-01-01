extends Node2D

@onready var _player: CharacterBody2D = $Player
@onready var _enemy: SimpleEnemy = $SimpleEnemy

var _failures: Array[String] = []
var _enemy_attacks := 0
var _enemy_defeated := false


func _ready() -> void:
	_enemy.attacked.connect(func(_t): _enemy_attacks += 1)
	_enemy.defeated.connect(func(): _enemy_defeated = true)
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
	print("=== LT-080 Simple Enemy AI Verification ===")
	await _wait_physics(6)

	# 1. Patrols when player is outside DetectZone
	var start_x := _enemy.position.x
	await _wait_physics(25)
	_assert_true(_enemy.state == SimpleEnemy.State.PATROL and absf(_enemy.position.x - start_x) > 10.0, "Test 1: Enemy patrols when player is far (dx=%.1f)" % (_enemy.position.x - start_x))

	# 2. Detects and chases player when player enters DetectZone
	_player.position = Vector2(_enemy.position.x - 130.0, 440.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(6)
	var chase_start_x := _enemy.position.x
	var detected_chase := _enemy.state == SimpleEnemy.State.CHASE
	await _wait_physics(20)
	_assert_true(detected_chase and _enemy.position.x < chase_start_x - 15.0, "Test 2: Enemy detected player and chased left (dx=%.1f)" % (_enemy.position.x - chase_start_x))

	# 3. Attacks player when in AttackZone and deals damage (integrates with LT-069)
	_player.position = Vector2(_enemy.position.x - 30.0, 440.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(15)
	_assert_true(_enemy_attacks >= 1 and _player.health == _player.max_health - 1, "Test 3: Enemy attacked player and dealt damage (attacks=%d, player_hp=%d)" % [_enemy_attacks, _player.health])

	# 4. Player attacks enemy 3 times from weapon reach -> defeats enemy and frees node
	_player.reset_health()
	_enemy._attack_cooldown_timer = 5.0
	await _wait_physics(30)
	for _hit_num in range(3):
		if not is_instance_valid(_enemy):
			break
		_player.velocity = Vector2.ZERO
		_player.position = Vector2(_enemy.position.x - 56.0, 440.0)
		_player._face(1.0)
		await _wait_physics(4)
		await _tap_action(&"player_hook")
		await _wait_physics(32)
	_assert_true(_enemy_defeated and not is_instance_valid(_enemy), "Test 4: Enemy took 3 player attacks, emitted defeated, and freed cleanly")

	if _failures.is_empty():
		print("=== ALL LT-080 SIMPLE ENEMY AI TESTS PASSED ===")
	else:
		print("=== LT-080 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self and DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failures.is_empty() else 1)
