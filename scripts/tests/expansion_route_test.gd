extends Node
## Run this test scene with --fixed-fps 60.
const Session = preload("res://scripts/tests/expansion_session.gd")
const Room = preload("res://scripts/tests/expansion_room.gd")
const USE := &"player_interact"
const JUMP := &"player_jump"
const LEFT := &"player_left"
const RIGHT := &"player_right"
var run: Session
var checks: int = 0
var failures: int = 0
var room: Room:
	get:
		return run.room as Room


func _ready() -> void:
	# Keep the runner alive while the transition service replaces the source.
	if get_tree().current_scene == self:
		get_tree().root.add_child.call_deferred(get_script().new())
	else:
		_test.call_deferred()


func _test() -> void:
	run = Session.new()
	get_tree().root.add_child(run)
	await _ticks(3)
	_check(run.menu.visible, "start menu")
	await _capture("menu")
	run.first.pressed.emit()
	await _ticks(65)
	_check(_at(3,16), "Strand start")
	await _capture("strand")
	await _go(4.5)
	await _go(10, true)
	await _go(12)
	await _go(15, true)
	await _go(18, true)
	_check(_at(18,12), "Strand climb")
	await _go(20)
	await _go(25, true)
	_check(_at(25,11), "first raised pier")
	await _capture("pier")
	await _go(27)
	await _go(32, true)
	_check(_at(32,10), "second raised pier")
	await _go(34)
	await _go(39, true)
	_check(_at(39,10), "upper landing")
	await _go(42)
	await _go(46, true)
	await _go(48)
	_check(_at(48,8), "Lamp Walk")
	await _capture("rope")
	await _tap(&"player_hook")
	_check(WorldState.has_flag(Session.CUT), "real mooring slash")
	await _go(55)
	await _go(72)
	_check(_at(72,12), "gangway")
	await _go(75, true)
	await _go(79, true)
	await _go(83)
	await _tap(USE)
	_check(room.name == &"R1" and room.message.text.contains("latch"), "closed latch blocks exit")
	await _go(79)
	await _tap(USE)
	_check(WorldState.has_flag(Session.OPEN), "latch")
	await _go(83)
	await _door()
	if room.name != &"R2":
		_check(false,"R2 arrival")
		_finish()
		return
	_check(_at(20,20), "Lower Hall")
	_check(WorldState.checkpoint_room == Session.R1, "CP1 initially unlit")
	await _capture("hall")
	await _go(36)
	_check(WorldState.checkpoint_room == Session.R2, "CP1")
	await _tap(USE)
	_check(WorldState.has_flag(Ids.R2_HOIST_SOLVED), "hoist")
	await _go(38)
	await _go(41,true)
	await _go(42)
	await _go(46,true)
	await _go(47)
	await _go(51,true)
	await _go(52)
	await _go(56,true)
	_check(_at(56,12), "Upper Gallery")
	await _capture("gallery")
	await _go(58)
	await _go(64,true)
	await _go(67)
	await _go(73,true)
	await _go(74)
	await _go(79,true)
	await _go(80)
	await _go(85,true)
	_check(_at(85,12), "Broken Bridge")
	await _go(86)
	await _tap(USE)
	await _go(91)
	await _tap(USE)
	_check(room.message.text.contains("R3 boundary") and WorldState.has_flag(Session.LADDER), "R3 and ladder")
	await _tap(&"player_reset")
	await _ticks(110)
	_check(_at(26,20) and WorldState.has_flag(Ids.R2_HOIST_SOLVED) and WorldState.has_flag(Session.LADDER), "CP1 reset")
	await _go(79)
	await _go(81,true)
	await _go(84,true)
	await _go(82,true)
	await _go(85,true)
	_check(_at(85,12), "released ladder climb")
	await _go(82)
	await _go(79)
	await _go(76)
	_check(_at(76,20), "ladder descent")
	_check(Respawn.respawn(Respawn.REASON_DEFEAT), "death accepted")
	await _ticks(600)
	_check(_at(26,20) and WorldState.has_flag(Ids.R2_HOIST_SOLVED) and WorldState.has_flag(Session.LADDER), "death keeps hoist and ladder")
	await _go(19)
	await _door()
	_check(room.name == &"R1" and _at(79,8), "Gatehouse return")
	await _go(39)
	_check(_at(39,12), "reverse gangway")
	await _go(38.5)
	await _go(34,true)
	await _go(32)
	await _go(27,true)
	await _go(25)
	await _go(20,true)
	_check(_at(20,12), "reverse pier")
	await _go(7)
	_press(&"player_up", true)
	await _go(3)
	_press(&"player_up", false)
	_check(_at(3,16), "back to Strand")
	await _presets()
	_finish()


func _presets() -> void:
	for index: int in range(1,6):
		run.start(index)
		await _ticks(12)
		_check(room.arrival_spawn_id == Session.SPAWNS[index] and WorldState.tide == (1 if index == 5 else 0), "preset %d" % index)
		match index:
			1:
				await _go(16)
				await _go(13,true)
				await _go(9,true)
				await _go(4)
				await _tap(USE)
				_check(room.message.text.contains("locked"), "uncleared ferry blocked")
				WorldState.set_flag(Ids.R4_SWITCH_HIGH)
				WorldState.set_flag(Ids.R4_SWITCH_LOW)
				await _tap(USE)
				_check(room.message.text.contains("locked"), "switches alone cannot open draft ferry")
				WorldState.set_flag(Session.AUCTION)
				await _tap(USE)
				_check(room.message.text.contains("locked"), "Tollkeeper also required")
				await _tap(&"player_reset")
				await _ticks(100)
				_check(room.name == &"R1" and WorldState.has_flag(Session.CUT), "missed CP1")
			2:
				WorldState.set_flag(Session.LADDER,false)
				RoomTransitions.go_to(Session.R2,Ids.SPAWN_FROM_R3)
				await _ticks(10)
				await _go(82)
				_check(_at(82,20), "bridge drop without ladder")
				await _go(36)
				_check(_at(36,20), "bridge catch to hoist")
			3, 4:
				await _go(4)
				await _tap(USE)
				_check(room.message.text.contains("ferry open"), "Market clear")
				await _go(76)
				await _go(87)
				_check(not Rules.can_depart_r2_to_r6() and room.message.text.contains("locked"), "Low blocked")
				_press(&"player_up",true)
				await _go(82)
				_press(&"player_up",false)
				await _go(76)
				_check(_at(76,20), "Low basin to anchor")
				await _capture("anchor")
				await _tap(USE)
				await _ticks(150)
				_check(WorldState.tide == 1 and Rules.can_depart_r2_to_r6() == (index == 4), "High gate")
				if index == 3:
					await _go(89)
					_check(room.message.text.contains("Diving Bell"), "High without Bell gives denial")
					_press(&"player_up",true)
					await _go(82)
					_press(&"player_up",false)
					_check(_at(82,20), "High basin to hall")
				else:
					await _go(89)
					_press(&"player_down",true)
					await _ticks(55)
					_press(&"player_down",false)
					await _go(100)
					_check(room.message.text.contains("R6 boundary"), "swim under lintel")
			5:
				await _go(76)
				await _tap(USE)
				await _ticks(150)
				_check(WorldState.tide == 0, "R6 to anchor")
	var elapsed: float = run.elapsed
	await _tap(&"pause")
	await _ticks(12)
	_check(run.elapsed == elapsed and run.summary.text.contains("R2"), "paused summary")
	await _tap(&"pause")
	_check(not run.menu.visible and run.elapsed > elapsed, "resume timer")
	await _misses()


func _misses() -> void:
	run.start(0)
	await _ticks(10)
	for gap: int in [23, 29, 36]:
		for bank: float in [21.5, 37.5]:
			room.player.position = Vector2(gap,14)*32
			room.player.velocity = Vector2.ZERO
			await _ticks(40)
			await _go(22.6 if bank < 22 else 36.4)
			_press(&"player_up",true)
			await _go(bank)
			_press(&"player_up",false)
			_check(_at(bank,13), "pier gap %d to bank %.1f without Bell" % [gap, bank])
	WorldState.gain_ability(Ids.LANTERN_DASH)
	room.player.position = Vector2(54,12)*32
	await _ticks(8)
	await _burst()
	_check(room.player.position.x < 56*32 and not WorldState.has_flag(Session.CUT), "Dash blocked by raised gangway")
	run.start(1)
	await _ticks(10)
	WorldState.gain_ability(Ids.LANTERN_DASH)
	room.player.position = Vector2(45,19)*32
	await _ticks(8)
	await _burst()
	_check(room.player.position.y > 14*32 and not WorldState.has_flag(Ids.R2_HOIST_SOLVED), "Dash cannot raise hoist")
	room.player.position = Vector2(60,12)*32
	await _ticks(50)
	_check(_at(60,20), "gallery catch")
	await _go(36)
	_check(_at(36,20), "gallery catch to hoist")


func _burst() -> void:
	_press(RIGHT,true)
	_press(JUMP,true)
	await _ticks(12)
	_press(&"player_sprint",true)
	await _ticks(3)
	_press(&"player_sprint",false)
	await _ticks(3)
	_check(room.player.is_dash_safe(), "air Dash active")
	await _ticks(15)
	_press(RIGHT,false)
	_press(JUMP,false)
	await _ticks(50)


func _capture(tag: String) -> void:
	if OS.get_cmdline_user_args().has("--inspect"):
		await RenderingServer.frame_post_draw
		var pic: Image = get_viewport().get_texture().get_image()
		pic.resize(576,324)
		print("FRAME",tag," ",Marshalls.raw_to_base64(pic.save_jpg_to_buffer()))


func _door() -> void:
	await _tap(USE)
	await _ticks(95)


func _at(x: float, y: float) -> bool:
	return room.player.position.distance_to(Vector2(x,y)*32) < 7


func _go(x: float, jump: bool = false) -> void:
	var side: float = signf(x * 32 - room.player.position.x)
	var action: StringName = RIGHT if side > 0 else LEFT
	_press(action,true)
	if jump:
		_press(JUMP,true)
	for tick: int in 650:
		if side * (x * 32 - room.player.position.x) <= 1:
			break
		await _ticks(1)
	_press(action,false)
	await _ticks(48)
	_press(JUMP,false)
	await _ticks(2)


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(action: StringName) -> void:
	_press(action,true)
	await _ticks(2)
	_press(action,false)
	await _ticks(40)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", title, " ", room.player.position / 32)
	else:
		print("PASS ", title)


func _finish() -> void:
	print("Expansion: %d checks, %d failed" % [checks, failures])
	get_tree().quit(int(failures > 0))
