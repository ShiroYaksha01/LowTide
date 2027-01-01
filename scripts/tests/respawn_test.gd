extends Node
## LT-039: checkpoint storage and respawn to the active lamp. Run headless:
## godot --headless --path . res://scenes/tests/respawn_test.tscn  (exit code 0 = pass)

const ROOM_A := "res://scenes/tests/respawn_room_a.tscn"
const ROOM_B := "res://scenes/tests/respawn_room_b.tscn"

var _checks := 0
var _failures := 0
var _respawns: Array = []
var _checkpoint_signals := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	Respawn.respawned.connect(func(reason, room_id, spawn_id): _respawns.append([reason, room_id, spawn_id]))
	WorldState.checkpoint_changed.connect(func(_r, _s): _checkpoint_signals += 1)
	# Fixture A stands in for R1 (start) and R2 (CP1 lamp); fixture B stands in for R3.
	RoomTransitions.register_room(Ids.R1, ROOM_A)
	RoomTransitions.register_room(Ids.R2, ROOM_A)
	RoomTransitions.register_room(Ids.R3, ROOM_B)
	WorldState.new_game()

	_check(RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R3), "enter fixture A at from_r3")
	await _ticks(6)

	# 1. Before any lamp: respawn uses the R1 start.
	_check(Respawn.respawn(Respawn.REASON_RESET), "reset accepted before any lamp")
	await _ticks(6)
	_check(_respawns == [[Respawn.REASON_RESET, Ids.R1, Ids.SPAWN_CHECKPOINT]], "no lamp yet: respawn goes to R1 start")
	_check(_at_spawn(Ids.SPAWN_CHECKPOINT), "player stands on the R1 start marker")

	# 2. Touching the lamp stores it as the active checkpoint, once.
	var lamp := tree.current_scene.get_node("CheckpointLamp") as Area2D
	_check(not lamp.call(&"is_active_checkpoint"), "lamp starts unlit")
	_player().global_position = lamp.global_position + Vector2(0, -2)
	await _ticks(4)
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT
			and _checkpoint_signals == 1, "touching the lamp stores R2/checkpoint")
	_player().global_position = lamp.global_position + Vector2(120, -2)
	await _ticks(4)
	_player().global_position = lamp.global_position + Vector2(0, -2)
	await _ticks(4)
	_check(_checkpoint_signals == 1, "touching the active lamp again changes nothing")

	# Progress that every respawn must keep.
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.gain_ability(Ids.DIVING_BELL)

	# 3. Hazard in another room returns to the lamp at its Low entry tide.
	await _enter_b()
	_check(WorldState.tide == GameTypes.Tide.HIGH, "fixture B arrival is High Tide")
	_player().global_position = tree.current_scene.get_node("Spikes").global_position + Vector2(0, 8)
	await _ticks(4)
	await _recover()
	_check_recovered(Respawn.REASON_HAZARD, "spike hazard")

	# 4. Falling off the open edge into the out-of-bounds strip.
	await _enter_b()
	_player().global_position = Vector2(930, 418)
	Input.action_press(&"player_right")
	var fell := await _wait_for_respawn(700)
	Input.action_release(&"player_right")
	_check(fell, "walking off the edge reaches the out-of-bounds strip")
	_check_recovered(Respawn.REASON_OUT_OF_BOUNDS, "out-of-bounds fall")

	# 5. Player reset action (R) through the input system, no debug call.
	await _enter_b()
	var press := InputEventAction.new()
	press.action = &"player_reset"
	press.pressed = true
	Input.parse_input_event(press)
	# The screen closes before the room changes.
	_check(await _wait_for_respawn(60), "the reset key is answered within a second")
	_check_recovered(Respawn.REASON_RESET, "player reset action")

	# 6. Test defeat trigger; LT-069 will call the same entry point when health runs out.
	await _enter_b()
	_check(Respawn.respawn(Respawn.REASON_DEFEAT), "test defeat trigger accepted")
	await _recover()
	_check_recovered(Respawn.REASON_DEFEAT, "test defeat trigger")

	# 7. Repeatable: three back-to-back recoveries, duplicates ignored while one runs.
	for attempt in 3:
		var before := tree.current_scene
		before.set_meta("temporary_room_state", true)
		_check(Respawn.respawn(Respawn.REASON_HAZARD), "repeat %d accepted" % (attempt + 1))
		_check(not Respawn.respawn(Respawn.REASON_HAZARD), "repeat %d duplicate ignored" % (attempt + 1))
		await _recover()
		_check(tree.current_scene != before and not tree.current_scene.has_meta("temporary_room_state"),
				"repeat %d rebuilt the room" % (attempt + 1))
	_check(_respawns.size() == 8, "exactly one respawned signal per accepted request (%d)" % _respawns.size())
	_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.has_ability(Ids.DIVING_BELL),
			"flags and abilities survive repeated recovery")
	var lit_lamp: Area2D = tree.current_scene.get_node("CheckpointLamp")
	_check(lit_lamp.call(&"is_active_checkpoint")
			and lit_lamp.get_node("Status").text == "Checkpoint Active", "reloaded lamp shows as active")

	# 8. Control returns after the respawn animation.
	await _ticks(200)
	var x := _player().global_position.x
	Input.action_press(&"player_right")
	await _ticks(12)
	Input.action_release(&"player_right")
	_check(_player().global_position.x > x + 10.0, "player can move after respawn")

	# 9. Rejections.
	_check(not Respawn.respawn(&"teleport"), "unknown reason rejected")
	var decoy := CharacterBody2D.new()
	decoy.collision_layer = 32
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	decoy.add_child(shape)
	await _enter_b()
	tree.current_scene.add_child(decoy)
	var count := _respawns.size()
	decoy.global_position = tree.current_scene.get_node("Spikes").global_position
	await _ticks(6)
	_check(_respawns.size() == count and tree.current_scene.scene_file_path == ROOM_B,
			"a non-player body in the spikes does not respawn")

	# 10. Missing checkpoint room falls back to the R1 start without erasing the checkpoint.
	WorldState.set_checkpoint(Ids.R7, Ids.SPAWN_CHECKPOINT)
	_check(Respawn.respawn(Respawn.REASON_RESET), "respawn with unregistered checkpoint accepted")
	await _ticks(8)
	_check(_respawns[-1] == [Respawn.REASON_RESET, Ids.R1, Ids.SPAWN_CHECKPOINT]
			and WorldState.checkpoint_room == Ids.R7, "invalid checkpoint falls back to R1 start")
	await _check_cancelled_recovery()
	_finish()


func _check_cancelled_recovery() -> void:
	var tree := get_tree()
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	await _enter_b()
	var completed := _respawns.size()
	tree.node_added.connect(_rename_checkpoint_when_ready)
	_check(Respawn.respawn(Respawn.REASON_HAZARD), "checkpoint request accepted before initialization")
	await _recover()
	_check(_respawns.size() == completed + 1 and _respawns[-1] == [Respawn.REASON_HAZARD, Ids.R1, Ids.SPAWN_CHECKPOINT]
			and _at_spawn(Ids.SPAWN_CHECKPOINT), "checkpoint invalidated at ready falls back to R1 exactly once")
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.has_flag(Ids.R3_LEVER_RELEASED)
			and WorldState.has_ability(Ids.DIVING_BELL), "deferred fallback retains checkpoint and progress")

	await _enter_b()
	var source := tree.current_scene
	completed = _respawns.size()
	_check(Respawn.respawn(Respawn.REASON_RESET), "recovery accepted before switching away from its source")
	tree.current_scene = self
	await _ticks(6)
	_check(tree.current_scene == self and _respawns.size() == completed and not Respawn.is_respawning(),
			"a superseded source ends recovery without replacing the new scene")
	tree.current_scene = source

	WorldState.set_checkpoint(Ids.R1, Ids.SPAWN_CHECKPOINT)
	tree.node_added.connect(_rename_checkpoint_when_ready)
	_check(Respawn.respawn(Respawn.REASON_RESET), "R1 recovery accepted before initialization")
	await _ticks(8)
	_check(tree.current_scene == source and _respawns.size() == completed and not Respawn.is_respawning(),
			"invalidated R1 start ends recovery without retrying itself")


func _rename_checkpoint_when_ready(node: Node) -> void:
	if node.scene_file_path != ROOM_A:
		return
	get_tree().node_added.disconnect(_rename_checkpoint_when_ready)
	node.ready.connect(func():
		(node as TransitionRoom).find_spawn(Ids.SPAWN_CHECKPOINT).name = &"renamed_during_ready"
	, CONNECT_ONE_SHOT)


func _enter_b() -> void:
	RoomTransitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2)
	await _ticks(6)


func _check_recovered(reason: StringName, label: String) -> void:
	var room := get_tree().current_scene
	_check(_respawns.size() > 0 and _respawns[-1] == [reason, Ids.R2, Ids.SPAWN_CHECKPOINT],
			"%s: respawned at R2 lamp" % label)
	_check(room.scene_file_path == ROOM_A and _at_spawn(Ids.SPAWN_CHECKPOINT), "%s: player on the lamp marker" % label)
	_check(WorldState.tide == GameTypes.Tide.LOW and room.get_meta("ready_tide") == GameTypes.Tide.LOW,
			"%s: checkpoint tide applied before the room loaded" % label)
	_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.has_ability(Ids.DIVING_BELL)
			and WorldState.checkpoint_room == Ids.R2, "%s: flags, ability and checkpoint kept" % label)


func _wait_for_respawn(max_ticks: int) -> bool:
	var start := _respawns.size()
	for tick in max_ticks:
		await get_tree().physics_frame
		if _respawns.size() > start:
			await _ticks(2)
			return true
	return false


func _player() -> CharacterBody2D:
	return (get_tree().current_scene as TransitionRoom).player


func _at_spawn(spawn_id: StringName) -> bool:
	var room := get_tree().current_scene as TransitionRoom
	return room.get_meta("arrival_position") == room.find_spawn(spawn_id).global_position \
			and room.get_meta("arrival_velocity") == Vector2.ZERO


## A death plays out in full before the room changes.
func _recover() -> void:
	for tick in 900:
		if not Respawn.is_respawning():
			break
		await get_tree().physics_frame
	await _ticks(2)


func _ticks(count: int) -> void:
	for index in count:
		await get_tree().physics_frame


func _check(condition: bool, description: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)
	return condition


func _finish() -> void:
	print("LT-039: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))
