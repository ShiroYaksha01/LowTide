extends Node
## Register room resources at game startup, then request an arrival by its LT-018 IDs.

signal transition_completed(room_id: StringName, spawn_id: StringName, room: TransitionRoom)
signal transition_cancelled(room_id: StringName, spawn_id: StringName, reason: String)

const CANCEL_SOURCE_CHANGED := "source scene changed before handoff"
const CANCEL_DESTINATION_INVALID := "destination lost its room, player, spawn, or entry tide during initialization"
const PlayerController = preload("res://scripts/player/player.gd")

var _rooms: Dictionary[StringName, String] = {}
var _in_progress := false
var _travelling := false


func register_room(room_id: StringName, scene_path: String) -> bool:
	if _rooms.has(room_id) and _rooms[room_id] != scene_path:
		push_warning("RoomTransitions: conflicting registration for %s" % room_id)
		return false
	_rooms[room_id] = scene_path
	return true


## The way through a door: the player walks on into the dark, and the room changes behind it.
func travel_to(room_id: StringName, spawn_id: StringName) -> void:
	if _in_progress or _travelling or Respawn.is_respawning():
		return
	_travelling = true
	var source := get_tree().current_scene as TransitionRoom
	source.player.walk_out()
	await ScreenFade.close()
	_travelling = false
	if get_tree().current_scene != source:
		ScreenFade.open()
	elif not go_to(room_id, spawn_id):
		source.player.set_transition_locked(false)
		ScreenFade.open()


## Nothing may hurt or stop a player who is already on the way out.
func is_travelling() -> bool:
	return _travelling


## False means synchronous rejection. True means one deferred outcome signal will follow.
func go_to(room_id: StringName, spawn_id: StringName) -> bool:
	if _in_progress:
		return false
	_in_progress = true
	var scene_path := _rooms.get(room_id, "") as String
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path, "PackedScene"):
		return _reject(room_id, spawn_id, "room scene is unavailable")
	var packed := load(scene_path) as PackedScene
	if packed == null or not packed.can_instantiate():
		return _reject(room_id, spawn_id, "room scene cannot be instantiated")

	var instance: Node = packed.instantiate()
	if instance == null:
		return _reject(room_id, spawn_id, "room scene failed to instantiate")
	var room := instance as TransitionRoom
	if room == null or not _has_room_player(room):
		instance.free()
		return _reject(room_id, spawn_id, "scene must declare a room player")
	var spawn := room.find_spawn(spawn_id)
	if spawn == null or spawn.entry_tide not in [GameTypes.Tide.LOW, GameTypes.Tide.HIGH]:
		room.free()
		return _reject(room_id, spawn_id, "named spawn or entry tide is invalid")

	var source := get_tree().current_scene
	if source == null or source.is_queued_for_deletion():
		room.free()
		return _reject(room_id, spawn_id, "no active scene for handoff")

	var source_player_id := 0
	if source is TransitionRoom and _has_room_player(source):
		source_player_id = source.player.get_instance_id()
		source.player.set_transition_locked(true)
	_commit.call_deferred(room_id, spawn_id, source.get_instance_id(), source_player_id, room, spawn)
	return true


func is_active_player(body: Node2D) -> bool:
	var room := get_tree().current_scene as TransitionRoom
	return room != null and body == room.player


func _has_room_player(room: TransitionRoom) -> bool:
	return (is_instance_valid(room.player) and not room.player.is_queued_for_deletion()
			and room.is_ancestor_of(room.player))


func _reject(room_id: StringName, spawn_id: StringName, reason: String) -> bool:
	_in_progress = false
	push_warning("RoomTransitions %s/%s: %s" % [room_id, spawn_id, reason])
	return false


func _commit(room_id: StringName, spawn_id: StringName, source_id: int, source_player_id: int,
		room: TransitionRoom, spawn: RoomSpawn) -> void:
	var tree := get_tree()
	var source := instance_from_id(source_id) as Node if is_instance_id_valid(source_id) else null
	if not is_instance_valid(source) or tree.current_scene != source or source.is_queued_for_deletion():
		room.free()
		_cancel(room_id, spawn_id, source_player_id, CANCEL_SOURCE_CHANGED)
		return

	var arrival_player_id := room.player.get_instance_id()
	room.player.set_transition_locked(true)
	room.arrival_spawn_id = spawn_id
	var entry_tide: GameTypes.Tide = spawn.entry_tide
	var source_tide := WorldState.tide
	tree.current_scene = null
	tree.root.remove_child(source)
	WorldState.tide = entry_tide
	tree.root.add_child(room)

	if (room.is_queued_for_deletion() or not _has_room_player(room)
			or room.player.get_instance_id() != arrival_player_id or not is_instance_valid(spawn)
			or spawn.is_queued_for_deletion() or not room.is_ancestor_of(spawn)
			or room.find_spawn(spawn_id) != spawn or spawn.entry_tide != entry_tide
			or WorldState.tide != entry_tide):
		tree.root.remove_child(room)
		room.queue_free()
		WorldState.tide = source_tide
		if not is_instance_valid(source) or source.is_queued_for_deletion():
			_cancel(room_id, spawn_id, source_player_id, CANCEL_SOURCE_CHANGED)
			return
		tree.root.add_child(source)
		tree.current_scene = source
		if source is TransitionRoom and _has_room_player(source):
			_protect_occupied_exits(source)
		_cancel(room_id, spawn_id, source_player_id, CANCEL_DESTINATION_INVALID)
		return

	tree.current_scene = room
	room.player.global_position = spawn.global_position
	room.player.velocity = Vector2.ZERO
	_protect_occupied_exits(room)
	if is_instance_valid(source):
		source.queue_free()
	room.player.set_transition_locked(false)
	_in_progress = false
	transition_completed.emit(room_id, spawn_id, room)


func _protect_occupied_exits(room: TransitionRoom) -> void:
	for area in room.find_children("*", "Area2D", true, false):
		if area is RoomExit:
			area.protect_arrival(room.player)


func _cancel(room_id: StringName, spawn_id: StringName, source_player_id: int, reason: String) -> void:
	if is_instance_id_valid(source_player_id):
		var source_player := instance_from_id(source_player_id) as PlayerController
		source_player.set_transition_locked(false)
	_in_progress = false
	transition_cancelled.emit(room_id, spawn_id, reason)
