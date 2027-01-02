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
	WorldState.new_game()
	Health.invincible = false
	Health.refill()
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

	# 3. Telegraph precedes damage and stepping out of range dodges the strike
	_player.position = Vector2(_enemy.position.x - 30.0, 440.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(4)
	var telegraph_visible: bool = _enemy.get_node("Visual/Telegraph").visible
	var flames_during_windup: int = Health.flames
	# Step out of AttackZone before windup finishes -> strike must miss
	_player.position = Vector2(_enemy.position.x - 140.0, 440.0)
	await _wait_physics(28)
	_assert_true(telegraph_visible and flames_during_windup == Health.MAX_FLAMES, "Test 3a: Attack telegraph precedes damage (flames=%d)" % flames_during_windup)
	_assert_true(Health.flames == Health.MAX_FLAMES and _enemy_attacks == 0, "Test 3b: Stepping out of AttackZone during windup avoids damage")

	# 3c. Crossing behind the enemy during windup (unmarked back side of AttackZone) avoids damage
	_enemy._attack_cooldown_timer = 0.0
	_player.position = Vector2(_enemy.position.x - 30.0, 440.0) # enemy faces left (-1)
	_player.velocity = Vector2.ZERO
	await _wait_physics(4)
	_player.position = Vector2(_enemy.position.x + 24.0, 440.0) # cross behind enemy, still inside AttackZone
	await _wait_physics(24)
	_assert_true(Health.flames == Health.MAX_FLAMES and _enemy_attacks == 0, "Test 3c: Crossing behind enemy during windup avoids unmarked back-side hit")

	# 4. Staying in front inside AttackZone through windup routes damage through Health.damage() (5 -> 4 flames)
	_enemy._attack_cooldown_timer = 0.0
	_player.position = Vector2(_enemy.position.x - 30.0, 440.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(24)
	_assert_true(_enemy_attacks == 1 and Health.flames == Health.MAX_FLAMES - 1, "Test 4: Enemy strike dealt 1 flame via Health.damage() (flames=%d/%d)" % [Health.flames, Health.MAX_FLAMES])

	# 5. Dash immunity & Health.invincible protect the player
	Health.refill()
	_enemy._attack_cooldown_timer = 0.0
	_player._dash_safe = 1.0
	_player.position = Vector2(_enemy.position.x - 30.0, 440.0)
	_player.velocity = Vector2.ZERO
	await _wait_physics(24)
	_assert_true(Health.flames == Health.MAX_FLAMES, "Test 5a: Dash invulnerability blocked enemy strike (flames=%d)" % Health.flames)
	_player._dash_safe = 0.0

	# 6. Damage-free player.take_hit() (Tollkeeper shove compatibility) leaves Health.flames intact
	_player.position = Vector2(120.0, 440.0)
	await _wait_physics(4)
	var flames_before_shove: int = Health.flames
	_player.take_hit(200.0)
	await _wait_physics(4)
	_assert_true(Health.flames == flames_before_shove, "Test 5b: player.take_hit() applies knockback without deducting Health flames (%d)" % Health.flames)

	# 7. Player slash hits Hurtbox.take_slash(), deals 1 damage and awards +1 lantern oil;
	#    Lantern Flare (Hurtbox.take_flare()) deals 2 wounds, defeats enemy, and frees it cleanly.
	_enemy._attack_cooldown_timer = 5.0
	await _wait_physics(30)
	var oil_before: int = Health.oil
	_player.velocity = Vector2.ZERO
	_player.position = Vector2(_enemy.position.x - 56.0, 440.0)
	_player._face(1.0)
	await _wait_physics(4)
	await _tap_action(&"player_hook")
	await _wait_physics(32)
	_assert_true(_enemy.health == 2 and Health.oil == oil_before + 1, "Test 6a: Player slash dealt 1 damage and awarded +1 oil (hp=%d, oil=%d->%d)" % [_enemy.health, oil_before, Health.oil])

	var hurtbox := _enemy.get_node("Hurtbox")
	hurtbox.call(&"take_flare", _player)
	await _wait_physics(4)
	_assert_true(_enemy_defeated and not is_instance_valid(_enemy), "Test 6b: Hurtbox.take_flare() dealt 2 wounds, emitted defeated, and freed enemy")

	# 7. DevMenu compatibility: _enemy_line() reads CharacterBody2D SimpleEnemy cleanly
	var fresh_enemy := (load("res://scenes/enemies/simple_enemy.tscn") as PackedScene).instantiate() as SimpleEnemy
	fresh_enemy.position = Vector2(500.0, 440.0)
	add_child(fresh_enemy)
	await _wait_physics(2)
	var dev_menu_node := get_node_or_null("/root/DevMenu")
	if dev_menu_node != null and dev_menu_node.has_method(&"_enemy_line"):
		var enemy_line: String = dev_menu_node.call(&"_enemy_line", _player)
		_assert_true(enemy_line.contains("SimpleEnemy") and enemy_line.contains("health 3"), "Test 7: DevMenu._enemy_line() supports CharacterBody2D SimpleEnemy ('%s')" % enemy_line)
	fresh_enemy.queue_free()

	if _failures.is_empty():
		print("=== ALL LT-080 SIMPLE ENEMY AI TESTS PASSED ===")
	else:
		print("=== LT-080 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self and DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failures.is_empty() else 1)
