extends Node
## LT-039 recovery in the R1–R3 room scenes. Uses physics and keyboard events.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const R3 := "res://scenes/rooms/r3_flooded_street.tscn"

var _arrivals: Array[Array] = []
var _checks := 0
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	Respawn.respawned.connect(_record_arrival)
	WorldState.new_game()
	tree.change_scene_to_file(R1)
	if not await _require_room(R1):
		return
	await _tap_key(KEY_R)
	await _check_arrival(1, Respawn.REASON_RESET, Ids.R1, R1, "R before CP1 returns to the R1 start")

	# Position at the tutorial switch to exercise the existing door action.
	var tutorial := tree.current_scene as TransitionRoom
	if tutorial.player.sprite.animation == &"respawn" and tutorial.player.sprite.is_playing():
		await tutorial.player.sprite.animation_finished
	_place_player(Vector2(1016, 459))
	await _ticks(6)
	await _tap_key(KEY_E)
	if not await _require_room(R2):
		return

	_check(WorldState.checkpoint_room == Ids.R1, "CP1 starts inactive on R2 entry")
	_send_key(KEY_D, true)
	for tick in 240:
		if WorldState.checkpoint_room == Ids.R2:
			break
		await tree.physics_frame
	_send_key(KEY_D, false)
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT,
			"walking into the real CP1 lamp activates it")
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	WorldState.gain_ability(Ids.DIVING_BELL)

	WorldState.tide = GameTypes.Tide.HIGH
	await _tap_key(KEY_R)
	await _check_arrival(2, Respawn.REASON_RESET, Ids.R2, R2, "R in R2 reloads at CP1")

	# R2 has continuous flooring. Seed a fall past the floor and let physics cross the boundary.
	WorldState.tide = GameTypes.Tide.HIGH
	_place_player(Vector2(800, 805))
	await _check_arrival(3, Respawn.REASON_OUT_OF_BOUNDS, Ids.R2, R2, "R2 boundary recovery reloads at CP1")

	await _enter_r3()
	if not await _require_room(R3):
		return
	await _tap_key(KEY_R)
	await _check_arrival(4, Respawn.REASON_RESET, Ids.R2, R2, "R in R3 returns to CP1")

	await _enter_r3()
	if not await _require_room(R3):
		return
	# Start on the workshop floor and walk into the spikes with the normal movement binding.
	_place_player(Vector2(900, 679))
	await _ticks(6)
	_send_key(KEY_D, true)
	for tick in 90:
		if _arrivals.size() >= 5:
			break
		await tree.physics_frame
	_send_key(KEY_D, false)
	await _check_arrival(5, Respawn.REASON_HAZARD, Ids.R2, R2, "walking into the R3 spikes returns to CP1")
	_check(WorldState.checkpoint_room == Ids.R2 and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT
			and WorldState.has_flag(Ids.R3_HANDLE_COLLECTED) and WorldState.has_ability(Ids.DIVING_BELL),
			"repeated recovery preserves the active lamp, puzzle flag and ability")
	_finish()


func _enter_r3() -> void:
	_place_player(Vector2(1390, 261))
	await _ticks(6)
	await _tap_key(KEY_E)


func _place_player(position: Vector2) -> void:
	var room := get_tree().current_scene as TransitionRoom
	room.player.global_position = position
	room.player.velocity = Vector2.ZERO


func _record_arrival(reason: StringName, room_id: StringName, spawn_id: StringName) -> void:
	var room := get_tree().current_scene as TransitionRoom
	var marker := room.find_spawn(spawn_id)
	_arrivals.append([reason, room_id, spawn_id, room.scene_file_path, WorldState.tide,
			room.player.global_position == marker.global_position and room.player.velocity == Vector2.ZERO])


func _check_arrival(count: int, reason: StringName, room_id: StringName, path: String, description: String) -> void:
	for tick in 120:
		if _arrivals.size() >= count:
			break
		await get_tree().physics_frame
	_check(_arrivals.size() == count and _arrivals[-1] == [
			reason, room_id, Ids.SPAWN_CHECKPOINT, path, GameTypes.Tide.LOW, true], description)


func _tap_key(key: Key) -> void:
	await get_tree().process_frame
	_send_key(key, true)
	await _ticks(2)
	_send_key(key, false)
	await get_tree().process_frame


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame


func _require_room(path: String) -> bool:
	for tick in 120:
		var room := get_tree().current_scene as TransitionRoom
		if room != null and room.scene_file_path == path:
			_check(true, "loaded %s" % path.get_file())
			return true
		await get_tree().physics_frame
	_check(false, "loaded %s" % path.get_file())
	_finish()
	return false


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", description)
	else:
		_failures += 1
		printerr("FAIL ", description)


func _finish() -> void:
	print("LT-039 playable rooms: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))
