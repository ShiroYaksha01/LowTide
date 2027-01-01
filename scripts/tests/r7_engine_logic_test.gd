extends Node
## LT-072. Run at --fixed-fps 60. The driver survives room swaps like checkpoint_route_test.

const Graybox = preload("res://scripts/tests/r7_engine_graybox.gd")
const ROOM: String = "res://scenes/tests/r7_engine_graybox.tscn"
const CONDUIT: String = "res://scenes/tests/cp3_conduit_fixture.tscn"
const FLAGS: Array[StringName] = [Ids.R7_SWITCH_A, Ids.R7_SWITCH_B, Ids.R7_SWITCH_C]
const MASKS: Array[String] = ["none", "A", "B", "AB", "C", "AC", "BC", "ABC"]

var _checks: int = 0
var _failures: int = 0
var _endings: int = 0
var _respawns: int = 0
var _room: Graybox


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	WorldState.flag_changed.connect(_count_ending)
	Respawn.respawned.connect(_on_respawned)
	RoomTransitions.register_room(Ids.R6, CONDUIT)
	RoomTransitions.register_room(Ids.R7, ROOM)
	WorldState.new_game()
	await _enter()
	await _player_route()
	await _matrix()
	await _orders()
	await _fixture_controls()
	print("LT-072 R7 Engine: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


func _enter() -> void:
	if not RoomTransitions.go_to(Ids.R7, Ids.SPAWN_FROM_R6):
		printerr("FAIL R7 entry rejected")
		get_tree().quit(1)
		return
	await _ticks(6)
	_room = get_tree().current_scene as Graybox
	_check(_room != null and WorldState.tide == GameTypes.Tide.LOW, "R7 Low arrival")


func _count_ending(flag: StringName, value: bool) -> void:
	if flag == Ids.ENDING_TRIGGERED and value:
		_endings += 1


func _on_respawned(reason: StringName, room_id: StringName, spawn_id: StringName) -> void:
	_check(reason == Respawn.REASON_RESET and room_id == Ids.R6 and spawn_id == Ids.SPAWN_CHECKPOINT,
			"reset lands at the CP3 fixture")
	_respawns += 1


func _reset_and_return() -> void:
	var before: int = _respawns
	await _press(&"player_reset")
	for tick: int in 120:
		if _respawns > before:
			break
		await get_tree().physics_frame
	_check(_respawns == before + 1 and WorldState.tide == GameTypes.Tide.HIGH, "one High CP3 recovery")
	await _enter()


func _player_route() -> void:
	# Simulate an active CP3. The test driver returns from its fixture without a production R6 door.
	WorldState.set_checkpoint(Ids.R6, Ids.SPAWN_CHECKPOINT)
	await _capture("locked")
	await _use(_room.engine)
	await _use(_room.switches[1])
	await _use(_room.switches[2])
	_expect(0, false, "Low rejects Engine, B and C without Bell")
	await _use(_room.switches[0])
	await _use(_room.switches[0])
	_expect(1, false, "repeated A")
	await _reset_and_return()
	_expect(1, false, "partial reset")
	await _use(_room.anchor)
	await _settle()
	_check(WorldState.tide == GameTypes.Tide.HIGH, "player raises tide")
	await _use(_room.switches[2])
	_expect(1, false, "High rejects C without Bell")
	await _use(_room.bell)
	_check(_room.player.can_deep_dive() and _room.switches[2].can_interact(), "live Bell unlock")
	await _use(_room.switches[2])
	_expect(5, false, "C at High")
	await _use(_room.switches[1])
	_expect(7, false, "third switch unlocks without firing")
	await _reset_and_return()
	_expect(7, false, "ready reset")
	_check(_room.player.can_deep_dive(), "reset preserves Bell")
	await _stand_by(_room.engine)
	await _capture("ready")
	_check(_endings == 0, "approach does not fire")
	await _use(_room.engine)
	_expect(7, true, "deliberate completion")
	await _capture("completed")
	await _use(_room.engine)
	await _reset_and_return()
	await _use(_room.engine)
	_expect(7, true, "completed reset and repeated interaction")
	_check(_endings == 1, "one event across re-entry")
	await _toggle()
	WorldState.new_game()
	await _settle()
	_expect(0, false, "New Game on loaded room")
	_check(WorldState.tide == GameTypes.Tide.LOW and WorldState.checkpoint_room == Ids.R1
			and _room.bell.can_interact() and not _room.player.can_deep_dive()
			and not _room.switches[2].can_interact(), "New Game clears tide, checkpoint and Bell")


func _matrix() -> void:
	var before: int = _endings
	for mask: int in MASKS.size():
		WorldState.new_game()
		await _settle()
		# Earn each subset at the appropriate tide, without seeding flags.
		_room.switches[1].interact()
		if mask & 4:
			_room.bell.interact()
			_room.switches[2].interact()
		await _toggle()
		_room.switches[0].interact()
		if mask & 2:
			_room.switches[1].interact()
		await _toggle()
		if mask & 1:
			_room.switches[0].interact()
		for tide: String in ["Low", "High"]:
			var context: String = "%s at %s" % [MASKS[mask], tide]
			if tide == "High":
				await _toggle()
			if mask != 7:
				_room.engine.interact()
			_expect(mask, false, context)
			_check(_endings == before, context + " no additional ending")


func _orders() -> void:
	for order: String in ["ABC", "ACB", "BAC", "BCA", "CAB", "CBA"]:
		WorldState.new_game()
		await _settle()
		_room.bell.interact()
		var mask: int = 0
		for letter: String in order:
			var index: int = "ABC".find(letter)
			if index < 2 and not _room.switches[index].can_interact():
				await _toggle()
			_room.switches[index].interact()
			mask |= 1 << index
			_expect(mask, false, order + " after " + letter)
		var before: int = _endings
		_room.engine.interact()
		_room.engine.interact()
		_check(_endings == before + 1, order + " fresh session fires once")


func _fixture_controls() -> void:
	Respawn.respawned.disconnect(_on_respawned)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_N
	key.pressed = true
	Input.parse_input_event(key)
	await _ticks(6)
	key.pressed = false
	Input.parse_input_event(key)
	_room = get_tree().current_scene as Graybox
	_expect(0, false, "N restarts fixture")
	_check(_room.bell.can_interact() and WorldState.tide == GameTypes.Tide.LOW, "N clears Bell and tide")
	_room.switches[0].interact()
	await _toggle()
	var previous: int = _room.get_instance_id()
	await _press(&"player_reset")
	await _ticks(60)
	_room = get_tree().current_scene as Graybox
	_check(_room.get_instance_id() != previous and WorldState.tide == GameTypes.Tide.LOW,
			"R rebuilds fixture at Low")
	_expect(1, false, "R keeps progress")


func _expect(mask: int, completed: bool, context: String) -> void:
	var actual: int = 0
	var restored: bool = true
	for index: int in FLAGS.size():
		if WorldState.has_flag(FLAGS[index]):
			actual |= 1 << index
		var caption: Label = _room.switches[index].get_node("Status")
		if (caption.text == "Activated") != bool(mask & (1 << index)):
			restored = false
	var status: String = "Completed" if completed else ("Ready" if mask == 7 else "Locked")
	_check(actual == mask and restored, context + " flags and indicators " + MASKS[mask])
	_check(_room.engine.status.text == status and _room.engine.can_interact() == (status == "Ready")
			and WorldState.has_flag(Ids.ENDING_TRIGGERED) == completed, context + " Engine " + status)


func _toggle() -> void:
	var before: GameTypes.Tide = WorldState.tide
	_room.anchor.interact()
	_check(_room.controller.is_changing and WorldState.tide != before, "anchor changes tide")
	_check(not _room.switches[0].can_interact() and not _room.switches[1].can_interact(),
			"tide switches wait for settled water")
	await _settle()


func _settle() -> void:
	for tick: int in 120:
		if not _room.controller.is_changing:
			return
		await get_tree().physics_frame
	_check(false, "water did not settle")


func _stand_by(target: Interactable) -> void:
	_room.player.position = target.position - Vector2(42, 0)
	_room.player.velocity = Vector2.ZERO
	await _ticks(4)


func _use(target: Interactable) -> void:
	await _stand_by(target)
	await _press(&"player_interact")
	await _ticks(48)


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _ticks(2)
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for tick: int in count:
		await get_tree().physics_frame


func _capture(stage: String) -> void:
	if not OS.get_cmdline_user_args().has("--capture-r7"):
		return
	for tick: int in 150:
		if not ScreenFade.visible:
			break
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame: Image = get_viewport().get_texture().get_image()
	_check(frame.save_png("res://.agent/lt072-" + stage + ".png") == OK, "capture " + stage)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)
