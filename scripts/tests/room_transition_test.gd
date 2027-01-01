extends Node

const ROOM_A := "res://scenes/tests/room_transition_a.tscn"
const ROOM_B := "res://scenes/tests/room_transition_b.tscn"

var _checks := 0
var _failures := 0
var _completed: Array = []
var _cancelled: Array = []
var _late_exit: Area2D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	var transitions = tree.root.get_node_or_null("RoomTransitions")
	_check(transitions != null, "RoomTransitions is registered")
	if transitions == null:
		_finish()
		return

	if not _check(transitions.has_signal("transition_completed")
			and transitions.has_signal("transition_cancelled"), "transition outcome signals exist"):
		_finish()
		return
	transitions.connect("transition_completed", _on_completed)
	transitions.connect("transition_cancelled", _on_cancelled)
	reparent(tree.root)
	transitions.register_room(Ids.R3, ROOM_A)
	transitions.register_room(Ids.R4, ROOM_B)
	_check(transitions.register_room(Ids.R3, ROOM_A), "identical registration is accepted")
	_check(not transitions.register_room(Ids.R3, ROOM_B), "conflicting registration is rejected")
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.gain_ability(Ids.DIVING_BELL)
	WorldState.set_checkpoint(Ids.R5, Ids.SPAWN_CHECKPOINT)
	_check(transitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2), "initial room request")
	_check(not transitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3), "duplicate request is rejected")
	await _physics_ticks(8)
	if not _check(tree.current_scene.scene_file_path == ROOM_A, "fixture A loads once"):
		_finish()
		return

	_check(_completed == [[Ids.R3, Ids.SPAWN_FROM_R2, tree.current_scene, true]],
			"completion observes active room, arrival tide, and player placement")
	var source := tree.current_scene
	source.set_meta("temporary_room_state", true)
	var player := source.get_node("Player") as CharacterBody2D
	var exit := source.get_node("Exit") as Area2D
	_check(not transitions.go_to(&"", Ids.SPAWN_FROM_R2), "unknown room rejected")
	_check(not transitions.go_to(Ids.R4, Ids.SPAWN_CHECKPOINT), "missing spawn rejected")
	transitions.register_room(Ids.R7, "res://scenes/tests/missing.tscn")  # lint:ignore res_path
	_check(not transitions.go_to(Ids.R7, Ids.SPAWN_FROM_R6), "missing resource rejected")
	transitions.register_room(Ids.R1, "res://scenes/player/player.tscn")
	_check(not transitions.go_to(Ids.R1, Ids.SPAWN_CHECKPOINT), "wrong scene type rejected")
	_check(_completed.size() == 1 and _cancelled.is_empty(),
			"rejected requests emit no asynchronous outcome")
	_check(transitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3), "request accepted before source changes")
	tree.current_scene = self
	await _physics_ticks(3)
	tree.current_scene = source
	_check(_cancelled.size() == 1 and _cancelled[0].slice(0, 2) == [Ids.R4, Ids.SPAWN_FROM_R3]
			and _completed.size() == 1, "superseded handoff reports cancellation only")
	_check(tree.current_scene == source and WorldState.tide == GameTypes.Tide.LOW,
			"rejections preserve current room and tide")

	var initial_x := player.position.x
	Input.action_press(&"player_right")
	await _physics_ticks(8)
	Input.action_release(&"player_right")
	_check(player.position.x > initial_x + 10.0, "rejections leave player control active")

	var decoy := CharacterBody2D.new()
	decoy.collision_layer = player.collision_layer
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	decoy.add_child(shape)
	decoy.position = exit.position
	source.add_child(decoy)
	await _physics_ticks(4)
	_check(exit.overlaps_body(decoy), "non-player body reached exit")
	_check(tree.current_scene == source, "non-player body cannot trigger transition")
	decoy.queue_free()

	tree.node_added.connect(_remove_destination_player)
	_check(transitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3), "request accepted before destination player is removed")
	await _physics_ticks(4)
	tree.node_added.disconnect(_remove_destination_player)
	_check(tree.current_scene == source and WorldState.tide == GameTypes.Tide.LOW
			and _cancelled.size() == 2 and _completed.size() == 1,
			"destination invalidation restores source and tide and reports cancellation")
	var restored_x := player.position.x
	Input.action_press(&"player_right")
	await _physics_ticks(8)
	Input.action_release(&"player_right")
	_check(player.position.x > restored_x + 10.0, "destination cancellation restores source control")

	tree.node_added.connect(_rename_spawn_when_ready)
	_check(transitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3), "request accepted before destination renames its spawn")
	await _physics_ticks(4)
	tree.node_added.disconnect(_rename_spawn_when_ready)
	_check(tree.current_scene == source and WorldState.tide == GameTypes.Tide.LOW
			and _cancelled.size() == 3 and _completed.size() == 1,
			"spawn renamed during destination ready restores source and tide and reports cancellation")
	var renamed_x := player.position.x
	Input.action_press(&"player_right")
	await _physics_ticks(8)
	Input.action_release(&"player_right")
	_check(player.position.x > renamed_x + 10.0, "renamed-spawn cancellation restores source control")

	tree.node_added.connect(_override_entry_tide)
	_check(transitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3), "request accepted before tide override")
	await _physics_ticks(4)
	tree.node_added.disconnect(_override_entry_tide)
	_check(tree.current_scene == source and WorldState.tide == GameTypes.Tide.LOW
			and _cancelled.size() == 4 and _completed.size() == 1,
			"destination tide override cancels and restores source")
	var rollback_x: float = player.position.x
	Input.action_press(&"player_right")
	await _physics_ticks(8)
	Input.action_release(&"player_right")
	_check(player.position.x > rollback_x + 10.0, "tide rollback restores control")

	exit.set("departure_enabled", false)
	var before_exit := player.global_position
	player.global_position = exit.global_position
	await _physics_ticks(4)
	_check(exit.overlaps_body(player) and tree.current_scene == source,
			"disabled departure ignores active player")
	player.global_position = before_exit
	await _physics_ticks(4)
	exit.set("departure_enabled", true)

	tree.node_added.connect(_delay_return_exit)
	WorldState.tide = GameTypes.Tide.HIGH
	player.global_position = exit.global_position
	await _physics_ticks(8)
	_check(tree.current_scene == source and ScreenFade.visible and RoomTransitions.is_travelling(),
			"the screen darkens before the room changes")
	_check(not Health.damage(player, 0.0) and not Respawn.respawn(Respawn.REASON_HAZARD),
			"nothing can hurt the player on the way out")
	while tree.current_scene == source and ScreenFade._cover.modulate.a < 1.0:
		await tree.process_frame
	await _physics_ticks(3)
	_check(ScreenFade.visible and ScreenFade._cover.modulate.a > 0.95, "the room changes in the dark")
	if not _check(tree.current_scene.scene_file_path == ROOM_B, "forward exit loads fixture B"):
		_finish()
		return

	tree.node_added.disconnect(_delay_return_exit)
	var destination := tree.current_scene
	player = destination.get_node("Player") as CharacterBody2D
	exit = destination.get_node("Exit") as Area2D
	_check(destination.get_meta("ready_tide") == GameTypes.Tide.LOW,
			"forward tide applied before room initialization")
	_check(destination.get_meta("arrival_position") == destination.get_node("Spawns/from_r3").global_position,
			"forward named marker placement")
	_check(destination.get_meta("arrival_velocity") == Vector2.ZERO, "arrival velocity is zero")
	if not _check(_late_exit == exit and not exit.monitoring, "return exit monitoring starts late"):
		_finish()
		return
	exit.monitoring = true
	await _physics_ticks(4)
	_check(exit.overlaps_body(player), "arrival deliberately overlaps return exit")
	await _physics_ticks(8)
	_check(tree.current_scene == destination, "arrival overlap cannot bounce back")

	var arrival_x := player.position.x
	Input.action_press(&"player_left")
	await _physics_ticks(20)
	Input.action_release(&"player_left")
	_check(player.position.x < arrival_x - 35.0, "movement works after arrival")
	_check(not exit.overlaps_body(player), "player can leave return exit")
	Input.action_press(&"player_jump")
	await _physics_ticks(2)
	Input.action_release(&"player_jump")
	_check(player.velocity.y < 0.0, "jump works after arrival")
	await _physics_ticks(65)
	_check(not ScreenFade.visible, "the dark has opened again")
	player.global_position = exit.global_position
	await _physics_ticks(45)

	if _check(tree.current_scene.scene_file_path == ROOM_A, "return exit loads fixture A"):
		var returned := tree.current_scene
		_check(not returned.has_meta("temporary_room_state"), "return reloads temporary room state")
		_check(returned.get_meta("ready_tide") == GameTypes.Tide.HIGH, "return tide initialized High")
		_check(returned.get_meta("arrival_position") == returned.get_node("Spawns/from_r4").global_position,
				"return arrives at its own named marker")
		_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED)
				and WorldState.has_ability(Ids.DIVING_BELL)
				and WorldState.checkpoint_room == Ids.R5
				and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT, "persistent state survives the round trip")
		var old_scene_id := returned.get_instance_id()
		_check(transitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2), "same-room reload is accepted")
		await _physics_ticks(6)
		_check(tree.current_scene.get_instance_id() != old_scene_id
				and _completed.size() == 4
				and _completed[-1] == [Ids.R3, Ids.SPAWN_FROM_R2, tree.current_scene, true],
				"same-room reload completes at requested marker")
	_finish()


func _on_completed(room_id: StringName, spawn_id: StringName, room: Node) -> void:
	var spawn = room.find_spawn(spawn_id)
	_completed.append([room_id, spawn_id, room, get_tree().current_scene == room
			and WorldState.tide == spawn.entry_tide
			and room.player.global_position == spawn.global_position
			and room.player.velocity == Vector2.ZERO])


func _on_cancelled(room_id: StringName, spawn_id: StringName, reason: String) -> void:
	_cancelled.append([room_id, spawn_id, reason])


func _remove_destination_player(node: Node) -> void:
	if node.name == &"Player" and node.get_parent().scene_file_path == ROOM_B:
		node.queue_free()


func _override_entry_tide(node: Node) -> void:
	if node.scene_file_path == ROOM_B:
		node.ready.connect(func(): WorldState.tide = GameTypes.Tide.HIGH)


func _rename_spawn_when_ready(node: Node) -> void:
	if node.scene_file_path == ROOM_B:
		node.ready.connect(func(): node.get_node("Spawns/from_r3").name = &"renamed_during_ready")


func _delay_return_exit(node: Node) -> void:
	if node.name == &"Exit" and node.get_parent().scene_file_path == ROOM_B:
		_late_exit = node as Area2D
		_late_exit.monitoring = false


func _physics_ticks(count: int) -> void:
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
	print("LT-029: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))
