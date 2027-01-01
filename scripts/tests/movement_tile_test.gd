extends Node2D

const TILE_SIZE := 32
const FLOOR_ROW := 12 # y = 384 px top surface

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


func _create_tile_map() -> TileMapLayer:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_physics_layer(0)
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)

	var img := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.22, 0.34, 0.38, 1.0))
	var tex := ImageTexture.create_from_image(img)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	var tile_data := source.get_tile_data(Vector2i(0, 0), 0)
	var half := TILE_SIZE * 0.5
	tile_data.add_collision_polygon(0)
	tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	]))

	var layer := TileMapLayer.new()
	layer.tile_set = tile_set
	return layer


func _set_tile(layer: TileMapLayer, x: int, y: int) -> void:
	layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))


func _spawn_player(parent: Node2D, pos: Vector2) -> CharacterBody2D:
	var scene := load("res://scenes/player/player.tscn") as PackedScene
	var player := scene.instantiate() as CharacterBody2D
	player.position = pos
	parent.add_child(player)
	return player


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


## Holds jump long enough for a full-height rise without blocking the caller's own frame loop.
func _hold_jump() -> void:
	_set_action(&"player_jump", true)
	get_tree().create_timer(0.45, true, true).timeout.connect(_set_action.bind(&"player_jump", false))
	await get_tree().physics_frame


## Presses jump for `frames` physics ticks and returns how high the player rose.
func _rise_for(player: CharacterBody2D, frames: int) -> float:
	var base_y := player.position.y
	var top_y := base_y
	_set_action(&"player_jump", true)
	for frame in range(70):
		if frame == frames:
			_set_action(&"player_jump", false)
		await get_tree().physics_frame
		top_y = minf(top_y, player.position.y)
	_set_action(&"player_jump", false)
	await _wait_physics(4)
	return base_y - top_y


func _set_action(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _send_key(code: Key, pressed: bool, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.location = location
	event.pressed = pressed
	Input.parse_input_event(event)


func _test_keyboard(player: CharacterBody2D) -> void:
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	_assert_true(InputPrompts.keyboard_hint(&"jump") == "Right Shift", "Jump prompt identifies Right Shift")
	_send_key(KEY_SHIFT, true, KEY_LOCATION_LEFT)
	await _wait_physics(3)
	_assert_true(player.is_on_floor(), "Left Shift does not jump")
	_send_key(KEY_SHIFT, false, KEY_LOCATION_LEFT)
	for direction: Key in [KEY_W, KEY_S]:
		var clip: StringName = &"slash_up" if direction == KEY_W else &"slash_down"
		_send_key(direction, true)
		await _wait_physics(3)
		_assert_true(player.is_on_floor(), "Aiming keeps the player grounded")
		_send_key(KEY_SLASH, true)
		await _wait_physics(3)
		_assert_true(sprite.animation == clip, "Directional attack plays " + clip)
		_send_key(KEY_SLASH, false)
		_send_key(direction, false)
		await _wait_physics(45)
	_send_key(KEY_SHIFT, true, KEY_LOCATION_RIGHT)
	await _wait_physics(3)
	_assert_true(player.velocity.y < 0.0, "Right Shift jumps")
	_send_key(KEY_SHIFT, false, KEY_LOCATION_RIGHT)


func _run_all_tests() -> void:
	print("=== LT-026 Player Movement & Tile Collision Verification ===")
	var floor_y := float(FLOOR_ROW * TILE_SIZE)

	# 1. Multi-tile flat floor seams (run & sprint)
	var root1 := Node2D.new()
	add_child(root1)
	var tiles1 := _create_tile_map()
	for x in range(0, 24):
		_set_tile(tiles1, x, FLOOR_ROW)
	root1.add_child(tiles1)
	var p1 := _spawn_player(root1, Vector2(64.0, floor_y))
	await _wait_physics(6)
	var start_x := p1.position.x
	var start_y := p1.position.y
	var stayed_grounded := true
	_set_action(&"player_right", true)
	for _i in range(30):
		await get_tree().physics_frame
		if not p1.is_on_floor():
			stayed_grounded = false
	_set_action(&"player_right", false)
	var run_dx := p1.position.x - start_x
	_assert_true(stayed_grounded, "Test 1a: Stayed grounded across adjacent 32px tile seams while running")
	_assert_true(run_dx > 100.0 and absf(p1.position.y - start_y) < 0.5, "Test 1b: Smooth horizontal run across tiles (dx=%.1f, dy=%.3f)" % [run_dx, p1.position.y - start_y])

	var sprint_start_x := p1.position.x
	_set_action(&"player_right", true)
	_set_action(&"player_sprint", true)
	await _wait_physics(30)
	_set_action(&"player_sprint", false)
	_set_action(&"player_right", false)
	var sprint_dx := p1.position.x - sprint_start_x
	_assert_true(sprint_dx > run_dx * 1.4, "Test 1c: Sprint faster than run across tiles (sprint_dx=%.1f vs run_dx=%.1f)" % [sprint_dx, run_dx])
	await _test_keyboard(p1)
	root1.queue_free()
	await _wait_physics(2)

	# 2. Repeatable jump height & landing stability
	var root2 := Node2D.new()
	add_child(root2)
	var tiles2 := _create_tile_map()
	for x in range(0, 12):
		_set_tile(tiles2, x, FLOOR_ROW)
	root2.add_child(tiles2)
	var p2 := _spawn_player(root2, Vector2(160.0, floor_y))
	await _wait_physics(6)
	var base_y := p2.position.y
	var rises: Array[float] = []
	var max_land_err := 0.0
	for _j in range(3):
		var min_y := base_y
		await _hold_jump()
		for _f in range(70):
			await get_tree().physics_frame
			min_y = minf(min_y, p2.position.y)
			if _f > 10 and p2.is_on_floor():
				break
		rises.append(base_y - min_y)
		max_land_err = maxf(max_land_err, absf(p2.position.y - base_y))
		await _wait_physics(4)
	var rise_spread := maxf(rises[0], maxf(rises[1], rises[2])) - minf(rises[0], minf(rises[1], rises[2]))
	_assert_true(rises[0] > 100.0 and rises[0] < 120.0 and rise_spread < 1.5, "Test 2a: Repeatable jump rise on tiles (rises=%.2f, %.2f, %.2f px)" % [rises[0], rises[1], rises[2]])
	_assert_true(max_land_err < 0.5, "Test 2b: Consistent tile landing height (max_err=%.3f px)" % max_land_err)

	# 2c-2e: the longer jump is held, the higher the rise, up to the full jump
	var held: Array[float] = []
	for frames: int in [1, 5, 10, 60]:
		held.append(await _rise_for(p2, frames))
	var climbing := true
	for i in range(1, held.size()):
		climbing = climbing and held[i] > held[i - 1] + 5.0
	_assert_true(climbing, "Test 2c: Longer holds jump higher (1/5/10/60 ticks = %.1f, %.1f, %.1f, %.1f px)" % held)
	_assert_true(held[0] > 15.0 and held[0] < 40.0, "Test 2d: A quick tap is a low hop (rise=%.1f px)" % held[0])
	_assert_true(absf(held[3] - rises[0]) < 1.5, "Test 2e: Holding past the peak adds no extra height (rise=%.1f px)" % held[3])

	# 2f: letting go only trims a jump, never a bounce off an enemy
	p2.velocity.y = -p2.rebound_speed
	var bounce_top := p2.position.y
	for _f in range(40):
		await get_tree().physics_frame
		bounce_top = minf(bounce_top, p2.position.y)
	_assert_true(base_y - bounce_top > 110.0, "Test 2f: A bounce keeps its height without jump held (rise=%.1f px)" % (base_y - bounce_top))
	root2.queue_free()
	await _wait_physics(2)

	# 3. Coyote-time jump after stepping off a tile ledge
	var root3 := Node2D.new()
	add_child(root3)
	var tiles3 := _create_tile_map()
	for x in range(0, 6):
		_set_tile(tiles3, x, FLOOR_ROW)
	root3.add_child(tiles3)
	var p3 := _spawn_player(root3, Vector2(5 * TILE_SIZE + 12.0, floor_y))
	await _wait_physics(6)
	_set_action(&"player_right", true)
	var airborne_frames := 0
	for _f in range(30):
		await get_tree().physics_frame
		if not p3.is_on_floor():
			airborne_frames += 1
			if airborne_frames == 3:
				break
	_set_action(&"player_right", false)
	var coyote_min_y := p3.position.y
	await _hold_jump()
	for _f in range(25):
		await get_tree().physics_frame
		coyote_min_y = minf(coyote_min_y, p3.position.y)
	_assert_true(airborne_frames == 3 and coyote_min_y < floor_y - 60.0, "Test 3: Coyote-time jump succeeded off tile ledge (peak_rise=%.1f px)" % (floor_y - coyote_min_y))
	root3.queue_free()
	await _wait_physics(2)

	# 4. Jump-buffer landing on tiles
	var root4 := Node2D.new()
	add_child(root4)
	var tiles4 := _create_tile_map()
	for x in range(0, 10):
		_set_tile(tiles4, x, FLOOR_ROW)
	root4.add_child(tiles4)
	var p4 := _spawn_player(root4, Vector2(160.0, floor_y - 40.0))
	await _wait_physics(2)
	var buffered_triggered := false
	for _f in range(30):
		await get_tree().physics_frame
		if not buffered_triggered and p4.position.y > floor_y - 24.0 and not p4.is_on_floor():
			buffered_triggered = true
			await _hold_jump()
			break
	var buf_min_y := floor_y
	for _f in range(35):
		await get_tree().physics_frame
		buf_min_y = minf(buf_min_y, p4.position.y)
	_assert_true(buffered_triggered and (floor_y - buf_min_y) > 95.0, "Test 4: Jump buffer fired on tile landing (rise=%.1f px)" % (floor_y - buf_min_y))
	root4.queue_free()
	await _wait_physics(2)

	# 5. Ceiling bump under low tiles
	var root5 := Node2D.new()
	add_child(root5)
	var tiles5 := _create_tile_map()
	for x in range(0, 10):
		_set_tile(tiles5, x, FLOOR_ROW)
		_set_tile(tiles5, x, FLOOR_ROW - 4) # bottom of ceiling at (FLOOR_ROW - 3) * 32 = floor_y - 96
	root5.add_child(tiles5)
	var p5 := _spawn_player(root5, Vector2(160.0, floor_y))
	await _wait_physics(6)
	var hit_ceiling := false
	var min_y5 := floor_y
	await _hold_jump()
	for _f in range(45):
		await get_tree().physics_frame
		min_y5 = minf(min_y5, p5.position.y)
		if p5.is_on_ceiling():
			hit_ceiling = true
	var ceiling_bottom := floor_y - 96.0
	var player_top_min := min_y5 - _body_box(p5).y
	_assert_true(hit_ceiling and player_top_min >= ceiling_bottom - 1.5 and p5.is_on_floor(), "Test 5: Ceiling bump stopped cleanly without clipping (min_top=%.1f, ceiling=%.1f)" % [player_top_min, ceiling_bottom])
	root5.queue_free()
	await _wait_physics(2)

	# 6. Wall collision against stacked vertical tiles
	var root6 := Node2D.new()
	add_child(root6)
	var tiles6 := _create_tile_map()
	for x in range(0, 10):
		_set_tile(tiles6, x, FLOOR_ROW)
	for y in range(FLOOR_ROW - 5, FLOOR_ROW):
		_set_tile(tiles6, 6, y) # wall left face at x = 192
	root6.add_child(tiles6)
	var p6 := _spawn_player(root6, Vector2(140.0, floor_y))
	await _wait_physics(6)
	_set_action(&"player_right", true)
	await _wait_physics(30)
	var hit_wall := p6.is_on_wall()
	_set_action(&"player_right", false)
	var wall_left := float(6 * TILE_SIZE)
	var player_right_edge := p6.position.x + _body_box(p6).x * 0.5
	_assert_true(hit_wall and player_right_edge <= wall_left + 1.5, "Test 6: Wall collision stopped cleanly (right_edge=%.1f, wall=%.1f)" % [player_right_edge, wall_left])
	root6.queue_free()
	await _wait_physics(2)

	# 7. Jump up and land onto raised tile ledge (64 px higher)
	var root7 := Node2D.new()
	add_child(root7)
	var tiles7 := _create_tile_map()
	for x in range(0, 14):
		_set_tile(tiles7, x, FLOOR_ROW)
	for x in range(7, 14):
		_set_tile(tiles7, x, FLOOR_ROW - 1)
		_set_tile(tiles7, x, FLOOR_ROW - 2) # top at floor_y - 64
	root7.add_child(tiles7)
	var p7 := _spawn_player(root7, Vector2(160.0, floor_y))
	await _wait_physics(6)
	_set_action(&"player_right", true)
	await _hold_jump()
	await _wait_physics(45)
	_set_action(&"player_right", false)
	await _wait_physics(10)
	var ledge_y := floor_y - 64.0
	_assert_true(p7.is_on_floor() and absf(p7.position.y - ledge_y) < 1.0, "Test 7: Landed cleanly on raised 64px tile ledge (y=%.1f, expected=%.1f)" % [p7.position.y, ledge_y])
	root7.queue_free()
	await _wait_physics(2)

	# 8. Fall speed cap & no tunneling through single-tile floor
	var root8 := Node2D.new()
	add_child(root8)
	var tiles8 := _create_tile_map()
	for x in range(0, 10):
		_set_tile(tiles8, x, FLOOR_ROW)
	root8.add_child(tiles8)
	var p8 := _spawn_player(root8, Vector2(160.0, floor_y - 900.0))
	var max_vy := 0.0
	for _f in range(120):
		await get_tree().physics_frame
		max_vy = maxf(max_vy, p8.velocity.y)
		if p8.is_on_floor():
			break
	_assert_true(max_vy <= p8.max_fall_speed + 0.1, "Test 8a: Fall speed capped (max_vy=%.1f <= %.1f)" % [max_vy, p8.max_fall_speed])
	_assert_true(p8.is_on_floor() and absf(p8.position.y - floor_y) < 1.0, "Test 8b: No tunneling on single-tile floor (y=%.1f, expected=%.1f)" % [p8.position.y, floor_y])
	root8.queue_free()
	await _wait_physics(2)

	# 9. Zeroed assist timers still allow standard grounded jumps and disable only their own assist
	var root9 := Node2D.new()
	add_child(root9)
	var tiles9 := _create_tile_map()
	for x in range(0, 6):
		_set_tile(tiles9, x, FLOOR_ROW)
	root9.add_child(tiles9)

	# 9a: coyote_time = 0.0 -> grounded jump works, coyote jump off ledge does not
	var p9a := _spawn_player(root9, Vector2(96.0, floor_y))
	p9a.coyote_time = 0.0
	await _wait_physics(6)
	var min_y9a := floor_y
	await _hold_jump()
	for _f in range(35):
		await get_tree().physics_frame
		min_y9a = minf(min_y9a, p9a.position.y)
	_assert_true((floor_y - min_y9a) > 95.0, "Test 9a: Grounded jump works with coyote_time=0.0 (rise=%.1f px)" % (floor_y - min_y9a))

	p9a.velocity = Vector2.ZERO
	p9a.position = Vector2(5 * TILE_SIZE + 12.0, floor_y)
	await _wait_physics(6)
	_set_action(&"player_right", true)
	var airborne9a := 0
	for _f in range(30):
		await get_tree().physics_frame
		if not p9a.is_on_floor():
			airborne9a += 1
			if airborne9a == 2:
				break
	_set_action(&"player_right", false)
	var y_before_coyote := p9a.position.y
	await _tap_action(&"player_jump")
	await _wait_physics(4)
	_assert_true(airborne9a == 2 and p9a.position.y > y_before_coyote and p9a.velocity.y > 0.0, "Test 9b: Coyote jump disabled when coyote_time=0.0 (vy=%.1f)" % p9a.velocity.y)
	p9a.queue_free()
	await _wait_physics(2)

	# 9c-9d: jump_buffer_time = 0.0 -> grounded jump works, early jump buffer does not fire on landing
	var p9b := _spawn_player(root9, Vector2(96.0, floor_y))
	p9b.jump_buffer_time = 0.0
	await _wait_physics(6)
	var min_y9b := floor_y
	await _hold_jump()
	for _f in range(35):
		await get_tree().physics_frame
		min_y9b = minf(min_y9b, p9b.position.y)
	_assert_true((floor_y - min_y9b) > 95.0, "Test 9c: Grounded jump works with jump_buffer_time=0.0 (rise=%.1f px)" % (floor_y - min_y9b))

	p9b.velocity = Vector2.ZERO
	p9b.position = Vector2(96.0, floor_y - 40.0)
	await _wait_physics(2)
	for _f in range(30):
		await get_tree().physics_frame
		if p9b.position.y > floor_y - 24.0 and not p9b.is_on_floor():
			await _tap_action(&"player_jump")
			break
	await _wait_physics(15)
	_assert_true(p9b.is_on_floor() and absf(p9b.position.y - floor_y) < 1.0, "Test 9d: Jump buffer disabled when jump_buffer_time=0.0 (y=%.1f)" % p9b.position.y)
	p9b.queue_free()
	await _wait_physics(2)

	# 9e: Both coyote_time = 0.0 and jump_buffer_time = 0.0 -> grounded jump still works
	var p9d := _spawn_player(root9, Vector2(96.0, floor_y))
	p9d.coyote_time = 0.0
	p9d.jump_buffer_time = 0.0
	await _wait_physics(6)
	var min_y9d := floor_y
	await _hold_jump()
	for _f in range(35):
		await get_tree().physics_frame
		min_y9d = minf(min_y9d, p9d.position.y)
	_assert_true((floor_y - min_y9d) > 95.0, "Test 9e: Grounded jump works with both assists at 0.0 (rise=%.1f px)" % (floor_y - min_y9d))
	root9.queue_free()

	if _failures.is_empty():
		print("=== ALL LT-026 MOVEMENT & TILE COLLISION TESTS PASSED ===")
	else:
		print("=== LT-026 TESTS FAILED: %d ===" % _failures.size())

	if get_tree().current_scene == self:
		get_tree().quit(0 if _failures.is_empty() else 1)


## The body box is read from the player scene instead of hard-coded, so a collider
## resize cannot silently invalidate these edge assertions. It did once: the box
## went 34x76 -> 28x66 and these two tests failed on stale numbers.
func _body_box(node: Node) -> Vector2:
	var shape := node.get_node(^"BodyShape") as CollisionShape2D
	return (shape.shape as RectangleShape2D).size
