extends Node
## Input-driven checks for the standalone graybox. Coordinates below are in tiles.
const Scene: PackedScene = preload("res://scenes/tests/r3_expansion_graybox.tscn")
const Street = preload("res://scripts/tests/r3_expansion_graybox.gd")
const RIGHT: StringName = &"player_right"
const LEFT: StringName = &"player_left"
const JUMP: StringName = &"player_jump"
const RUN: StringName = &"player_sprint"
const USE: StringName = &"player_interact"

var street: Street
var player: CharacterBody2D
var failures: int = 0
var checks: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _spawn(false, false)
	await _forward()
	await _high_return()
	await _stair_misses()
	await _misses()
	for opened: bool in [false, true]:
		await _spawn(true, opened)
		await _market_return(opened)
	await _spawn(true, false)
	await _lower_under_log()
	await _spawn(false, false)
	await _basin()
	await _dash_attempts()
	print("R3 graybox: %d checks, %d failed" % [checks, failures])
	get_tree().quit(int(failures > 0))


func _spawn(market: bool, opened: bool) -> void:
	if is_instance_valid(street):
		street.queue_free()
		await _ticks(3)
	WorldState.new_game()
	street = Scene.instantiate() as Street
	street.market_start = market
	street.shortcut_open = opened
	add_child(street)
	player = street.player
	await _ticks(12)


func _forward() -> void:
	_check(_at(20, 22) and WorldState.tide == GameTypes.Tide.LOW, "A from Gallery at Low")
	await _go(17)
	await _tap(USE)
	_check(street.bolt.can_interact() and player.position.x >= 576, "A cannot open F")
	await _go(34)
	await _go(38, true)
	await _go(39.5)
	await _go(43, true)
	_check(_at(43, 28), "B staggered covers")
	await _go(53.5)
	await _go(61)
	await _go(70)
	_check(_at(70, 42), "B lower stair")
	await _go(64)
	await _go(49)
	_check(_at(49, 46), "C dry workshop")
	await _go(46, true)
	for lip: int in [44, 38, 32, 26]:
		await _go(lip + 0.5)
		await _go(lip - 3, true)
		if lip == 38:
			_check(_at(35, 40), "D winch shelf")
	await _go(20.5)
	await _go(16, true)
	await _go(13.5)
	await _go(10, true)
	_check(_at(10, 42), "E low service walk")
	for row: int in range(40, 13, -2):
		var left: bool = row % 4 == 0
		await _go(9.5 if left else 6.5)
		await _go(6 if left else 10, true)
		if row == 22:
			await _go(14)
			await _tap(USE)
			_check(not street.bolt.can_interact(), "F unbolts the shortcut")
			await _go(20)
			_check(_at(20, 22), "F to A")
			await _go(12)
			_check(_at(12, 22), "A to F")
	await _go(12.6)
	await _go(17, true)
	await _go(23)
	_check(_at(23, 12), "F west control")
	await _tap(USE)
	await _ticks(145)
	_check(WorldState.tide == GameTypes.Tide.HIGH and not street.controller.is_changing
			and is_equal_approx(street.get_node("Log").position.y, 512), "F raises log")
	await _go(32.95)
	await _go(38.8, true)
	_check(_at(38.8, 16), "G land on log")
	await _go(44.95)
	await _go(50.1, true)
	_check(_at(50.1, 14), "G east lip")
	for lip: int in [56, 63, 70]:
		await _go(lip - 0.4)
		await _go(lip + 3.8, true)
	_check(_at(73.8, 10), "H loading stages")
	await _go(83)
	await _go(84, true)
	for lip: int in [82, 76, 70]:
		await _go(lip + 0.4)
		await _go(lip - 3.0, true)
	await _go(64.5)
	await _go(63, true)
	_check(_at(63, 0) and not WorldState.has_ability(Ids.DIVING_BELL)
			and not WorldState.has_ability(Ids.LANTERN_DASH), "I Market without unlocks")


func _high_return() -> void:
	await _go(66)
	await _go(69)
	await _go(66.5)
	await _go(62, true)
	await _go(59.5)
	await _go(55, true)
	await _go(50.4)
	await _go(44, true)
	_check(_at(44, 16), "reverse High crossing lands on log")
	await _go(38.4)
	await _go(32.5, true)
	_check(_at(32.5, 16), "reverse High crossing reaches west post")
	await _go(36)
	_check(player.is_underwater(), "High miss reaches surface water")
	await _go(32, true)
	_check(_at(32, 16), "swim out at High without Bell")
	await _go(29, true)
	await _go(26, true)
	await _go(23)
	await _tap(USE)
	await _ticks(145)
	_check(_at(23, 12) and WorldState.tide == GameTypes.Tide.LOW,
		"west anchor lowers the log again")


func _market_return(opened: bool) -> void:
	var state: String = "open" if opened else "closed"
	_check(_at(63, 0) and WorldState.tide == GameTypes.Tide.HIGH
			and is_equal_approx(street.get_node("Log").position.y, 512), "Market High, F-A " + state)
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_T
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await _ticks(2)
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await _ticks(145)
	_check(_at(63, 0) and WorldState.tide == GameTypes.Tide.LOW
			and is_equal_approx(street.get_node("Log").position.y, 704), "drop tide at Market")
	await _go(66)
	await _go(69)
	_check(_at(69, 12), "back to H")
	await _go(64.5)
	_check(_at(64.5, 30), "H miss caught at B")
	await _go(56)
	await _go(51, true)
	await _go(35.6)
	for x: int in [33, 30, 27, 24, 21]:
		await _go(x, true)
	await _go(20)
	_check(_at(20, 22) and street.bolt.can_interact() != opened
			and WorldState.tide == GameTypes.Tide.LOW, "B stair to A with F-A still " + state)


func _drop(x: float, y: float) -> void:
	player.position = Vector2(x, y) * 32
	player.velocity = Vector2.ZERO
	await _ticks(72)


func _stair_misses() -> void:
	# Place only the takeoff. Both the miss and the route out use player input.
	await _drop(20, 22)
	var jumped: bool = await _go(26.5, true)
	_check(jumped and _at(26.5, 26), "A overshoot the first shop step")
	await _go(23.5, true)
	await _go(20, true)
	_check(_at(20, 22), "A climb back to the Gallery")

	await _drop(38, 30)
	jumped = await _go(41, true)
	_check(jumped and _at(41, 32), "B fall between drain covers")
	await _go(38, true)
	await _go(39.5)
	await _go(43, true)
	_check(_at(43, 28), "B regain the first cover and reach the second")

	await _drop(12.6, 14)
	jumped = await _go(14.5, true)
	# The eight-tile fall can outlast the usual settling time.
	for tick: int in 20:
		if player.is_on_floor():
			break
		await _ticks(1)
	_check(jumped and _at(14.5, 22), "F miss the anchor ledge and land by the bolt")
	for row: int in range(20, 13, -2):
		var left: bool = row % 4 == 0
		await _go(9.5 if left else 6.5)
		await _go(6 if left else 10, true)
	await _go(12.6)
	await _go(17, true)
	await _go(23)
	_check(_at(23, 12), "F reclimb the west stair to the anchor")

	await _drop(82.5, 8)
	jumped = await _go(81, true)
	_check(jumped and _at(81, 10), "I fall short of the second switchback plank")
	await _go(83)
	await _go(84, true)
	await _go(82.4)
	await _go(79, true)
	_check(_at(79, 6), "I retry the stair and land on the missed plank")


func _lower_under_log() -> void:
	var log_body: AnimatableBody2D = street.get_node("Log")
	var sweep: Area2D = street.get_node("Sweep")
	await _drop(36, 16)
	await _go(41.5)
	_check(player.is_underwater() and sweep.overlaps_body(player)
			and player.position.y > log_body.position.y and not player.is_on_floor(),
			"swimmer is under the raised log inside its travel path")
	var accepted: bool = street.controller.request_toggle()
	await _ticks(145)
	_check(not accepted and not street.controller.is_changing and WorldState.tide == GameTypes.Tide.HIGH
			and is_equal_approx(log_body.position.y, 512) and player.is_underwater(),
			"occupied log path refuses lowering and stays at High")
	await _go(36)
	await _go(32, true)
	_check(_at(32, 16) and not sweep.overlaps_body(player), "swimmer can exit after refusal")
	accepted = street.controller.request_toggle()
	await _ticks(145)
	_check(accepted and not street.controller.is_changing and WorldState.tide == GameTypes.Tide.LOW
			and is_equal_approx(log_body.position.y, 704) and _at(32, 16),
			"clear log path permits lowering without displacing the player")


func _misses() -> void:
	for gap: int in [57, 64, 71]:
		await _drop(gap, 12)
		_check(_at(gap, 30), "H gap at %d lands on catch" % gap)
		await _go(gap, true)
		_check(_at(gap, 30), "catch cannot be climbed back to H")
	for gap: int in [19, 25, 31, 37, 43]:
		await _drop(gap, 39)
		var exit_x: int = gap - 2 if gap < 34 else gap + 2
		await _go(exit_x, true)
		_check(player.is_on_floor() and absf(player.position.x - exit_x * 32) < 6,
			"D gap at %d has a reachable exit" % gap)
	await _drop(10, 45)
	await _go(6, true)
	await _go(9, true)
	_check(_at(9, 42), "E mill floor rejoins service ledges")
	await _drop(66, 45)
	await _go(66, true)
	for x: int in [70, 66, 62, 58, 54, 51]:
		await _go(x, true)
	_check(_at(51, 32), "C can climb back to B")


func _basin() -> void:
	await _drop(32, 16)
	await _go(41, true)
	_check(_at(41, 22), "Low log sits below the crossing")
	await _go(44.5)
	await _go(49, true)
	await _ticks(60)
	_check(player.is_underwater() and player.position.x < 1600, "Low miss reaches water")
	await _go(34.5)
	_press(JUMP, true)
	await _ticks(75)
	_press(JUMP, false)
	await _ticks(20)
	_check(player.is_on_floor() and absf(player.position.y - 672) < 2
			and player.position.x > 1056 and player.position.x < 1152,
			"swim onto west recovery shelf without Bell")
	await _go(33.5, true)
	await _go(32, true)
	_check(_at(32, 16), "exit Low basin on foot")


func _dash_attempts() -> void:
	WorldState.gain_ability(Ids.LANTERN_DASH)
	for release: int in range(6, 45):
		await _dash_from("late west post", Vector2(31, 16), 17, release, true)
	for release: int in [6, 16, 24, 30, 36, 42, 44]:
		await _dash_from("upper step", Vector2(27.5, 14), 13, release)
		await _dash_from("west post", Vector2(30.5, 16), 13, release)
		await _dash_from("lowered log", Vector2(41.5, 22), 15, release)
	player.position = Vector2(1328, 704)
	player.velocity = Vector2.ZERO
	await _ticks(12)
	_check(not street.controller.request_toggle() and WorldState.tide == GameTypes.Tide.LOW,
		"occupied log sweep refuses rise")


func _dash_from(label: String, start: Vector2, run_ticks: int, release: int, late: bool = false) -> void:
	await _drop(start.x, start.y)
	var grounded: bool = _at(start.x, start.y)
	_press(RIGHT, true)
	_press(RUN, true)
	await _ticks(run_ticks)
	var takeoff: Vector2 = player.position / 32
	var valid: bool = player.is_on_floor()
	if late:
		valid = not player.is_on_floor() and takeoff.x > 33 and player.velocity.y > 0
	_press(JUMP, true)
	await _ticks(2)
	var jumped: bool = player.velocity.y < -400
	await _ticks(release - 4)
	_press(RUN, false)
	await _ticks(1)
	_press(RUN, true)
	await _ticks(1)
	# A burst against the east wall can have zero horizontal velocity on its first tick.
	var already_dashing: bool = player.is_dash_safe()
	_press(RUN, false)
	await _ticks(2)
	var dashed: bool = not already_dashing and player.is_dash_safe()
	_press(RUN, true)
	var furthest: float = player.position.x
	for tick: int in 72:
		await _ticks(1)
		furthest = maxf(furthest, player.position.x)
	_press(RUN, false)
	_press(RIGHT, false)
	_press(JUMP, false)
	var attempt: String = "%s at %s, Dash tick %d" % [label, takeoff, release]
	if not (grounded and valid and jumped and dashed):
		_check(false, "invalid attempt %s (start=%s takeoff=%s jump=%s dash=%s)" % [
			attempt, grounded, valid, jumped, dashed])
		return
	_check(WorldState.tide == GameTypes.Tide.LOW and furthest < 1600 and player.position.y > 448,
		"Low gap blocks " + attempt)


func _at(x: float, y: float) -> bool:
	return player.is_on_floor() and absf(player.position.x - x * 32) < 6 \
		and absf(player.position.y - y * 32) < 2


func _go(tile_x: float, jump: bool = false) -> bool:
	var target: float = tile_x * 32
	var jumped: bool = false
	var direction: float = signf(target - player.position.x)
	var action: StringName = RIGHT if direction > 0 else LEFT
	_press(action, true)
	if jump:
		_press(JUMP, true)
	for tick: int in 180:
		if direction * (target - player.position.x) <= 1:
			break
		await _ticks(1)
		if jump and player.velocity.y < -400:
			jumped = true
	_press(action, false)
	await _ticks(54)
	if jump:
		_press(JUMP, false)
		await _ticks(2)
	return jumped


func _press(action: StringName, pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(action: StringName) -> void:
	_press(action, true)
	await _ticks(2)
	_press(action, false)
	await _ticks(40)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("PASS ", what)
	else:
		failures += 1
		printerr("FAIL ", what, " at ", player.position / 32)
