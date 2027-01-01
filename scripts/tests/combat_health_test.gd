extends TransitionRoom

class DamageableTarget extends Area2D:
	var hp := 3
	var hits := 0

	func take_damage(amount: int, _from: Vector2 = Vector2.ZERO) -> void:
		hits += 1
		hp = maxi(hp - amount, 0)


static var _phase := 0
static var _failures: Array[String] = []
static var _defeated_emitted := false
static var _respawn_reason: StringName = &""


func _enter_tree() -> void:
	RoomTransitions.register_room(Ids.R1, "res://scenes/tests/combat_health_test.tscn")


func _ready() -> void:
	if _phase == 0:
		_failures.clear()
		_defeated_emitted = false
		_respawn_reason = &""
		WorldState.new_game()
		Respawn.respawned.connect(_on_respawned, CONNECT_ONE_SHOT)
		call_deferred("_run_phase_one")
	else:
		call_deferred("_run_phase_two")


func _on_respawned(reason: StringName, _room_id: StringName, _spawn_id: StringName) -> void:
	_respawn_reason = reason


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


func _run_phase_one() -> void:
	print("=== LT-069 Player Attack, Damage & Health Verification ===")
	await _wait_physics(6)

	# 1. Player attack deals damage to a Layer 2 hurtbox target
	var target := DamageableTarget.new()
	target.position = Vector2(player.position.x + 48.0, player.position.y - 44.0)
	target.collision_layer = 2
	target.collision_mask = 0
	target.monitoring = false
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36.0, 56.0)
	col.shape = rect
	target.add_child(col)
	add_child(target)
	await _wait_physics(4)

	await _tap_action(&"player_hook")
	await _wait_physics(30)
	_assert_true(target.hits == 1 and target.hp == 2, "Test 1: Player attack struck target and dealt damage (hits=%d, hp=%d)" % [target.hits, target.hp])
	target.queue_free()

	# 2. Player takes damage, emits signals, enters hurt & i-frames
	var dmg_events: Array[int] = []
	player.damaged.connect(func(_amt: int, cur: int): dmg_events.append(cur))
	player.defeated.connect(func(): _defeated_emitted = true)
	player.hurt_invulnerability_time = 0.25

	var took1: bool = player.take_damage(1, player.global_position + Vector2(40.0, 0.0))
	_assert_true(took1 and player.health == 2 and dmg_events == [2], "Test 2a: take_damage(1) reduced health 3 -> 2 and emitted damaged")
	_assert_true(player.is_invulnerable(), "Test 2b: Player is invulnerable immediately after taking damage")

	# 3. Repeat damage during i-frames is rejected
	var took_during_iframes: bool = player.take_damage(1)
	_assert_true(not took_during_iframes and player.health == 2, "Test 3: Repeat damage blocked during invulnerability frames")

	# Wait for i-frames & hurt animation to finish, then test heal()
	await _wait_physics(30)
	player.heal(1)
	_assert_true(player.health == 3, "Test 4: heal(1) restored health 2 -> 3")

	# 4. Set a session flag, then deplete health to 0 -> triggers defeated + Respawn.REASON_DEFEAT
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	_phase = 1
	var lethal: bool = player.take_damage(player.max_health)
	_assert_true(lethal and player.health == 0 and _defeated_emitted, "Test 5a: Lethal damage depleted health to 0 and emitted defeated")


func _run_phase_two() -> void:
	await _wait_physics(6)
	_assert_true(_respawn_reason == Respawn.REASON_DEFEAT, "Test 5b: Respawn completed with REASON_DEFEAT (got '%s')" % _respawn_reason)
	_assert_true(player.health == player.max_health, "Test 5c: Health restored to max_health after respawn (%d/%d)" % [player.health, player.max_health])
	_assert_true(WorldState.has_flag(Ids.R3_LEVER_RELEASED), "Test 5d: Session flags preserved across defeat respawn")

	_phase = 0
	if _failures.is_empty():
		print("=== ALL LT-069 COMBAT, DAMAGE & HEALTH TESTS PASSED ===")
	else:
		print("=== LT-069 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self and DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _failures.is_empty() else 1)
