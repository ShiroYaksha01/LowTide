extends Node
## Autoload "Respawn": returns the player to the active checkpoint lamp. Contract: docs/LT-018.md.
## Hazards, out-of-bounds zones, the player reset action and (later, LT-069) health depletion
## all call respawn(). Flags, abilities and the checkpoint are kept; the room and tide are rebuilt.

signal respawned(reason: StringName, room_id: StringName, spawn_id: StringName)

const REASON_HAZARD := &"hazard"
const REASON_OUT_OF_BOUNDS := &"out_of_bounds"
const REASON_RESET := &"reset"
## Used by the LT-039 test trigger now and by LT-069 when health reaches zero.
const REASON_DEFEAT := &"defeat"
## These are deaths, with a body and a death screen. A reset is the player's own choice and stays quick.
const DEATHS: Array[StringName] = [REASON_HAZARD, REASON_OUT_OF_BOUNDS, REASON_DEFEAT]
const REASONS: Array[StringName] = [REASON_HAZARD, REASON_OUT_OF_BOUNDS, REASON_RESET, REASON_DEFEAT]

## How long the fall is watched before the dark starts to close on it.
const DEATH_TIME := 1.25
## A reset wakes the player this much faster than a death does.
const RESET_WAKE_RATE := 2.8
## And the screen shuts this quickly before it.
const RESET_CLOSE_TIME := 0.25

var _pending_reason: StringName = &""
var _resetting := false


func _ready() -> void:
	RoomTransitions.transition_completed.connect(_on_transition_completed)
	RoomTransitions.transition_cancelled.connect(_on_transition_cancelled)


## True when a recovery transition was accepted. A completed recovery emits respawned once.
## False means the request was rejected before a transition could start.
func respawn(reason: StringName) -> bool:
	if reason not in REASONS:
		push_warning("Respawn: unknown reason %s" % reason)
		return false
	if is_respawning() or RoomTransitions.is_travelling():
		return false
	_pending_reason = reason
	var room := get_tree().current_scene as TransitionRoom
	if reason in DEATHS and room != null:
		if reason != REASON_OUT_OF_BOUNDS:
			Juice.impact(room.player.global_position + Vector2(0.0, -30.0), 3.0, Color("#ff7a5c"))
		_die(room)
		return true
	return _return_to_lamp()


## The player's own way back to the lamp: the screen closes first, and the room changes behind it.
func reset() -> void:
	if is_respawning() or RoomTransitions.is_travelling():
		return
	_resetting = true
	var room := get_tree().current_scene as TransitionRoom
	room.player.set_transition_locked(true)
	await ScreenFade.close(RESET_CLOSE_TIME)
	_resetting = false
	if not _is_here(room):
		ScreenFade.open()
	elif not respawn(REASON_RESET):
		room.player.set_transition_locked(false)
		ScreenFade.open()


func is_respawning() -> bool:
	return _resetting or not _pending_reason.is_empty()


## True from the fall until the player is back at the lamp.
func is_dying() -> bool:
	return _pending_reason in DEATHS


## The player falls, the dark closes, and only behind it does the room change.
func _die(room: TransitionRoom) -> void:
	room.player.die()
	await get_tree().create_timer(DEATH_TIME).timeout
	if _is_here(room):
		await DeathScreen.close_on(room.player)
	if not _is_here(room):
		# Something else replaced the room meanwhile, so there is nobody left to bring back.
		_pending_reason = &""
		if DeathScreen.is_closed():
			DeathScreen.open()
	elif not _return_to_lamp():
		_wake_here()


func _is_here(room: Variant) -> bool:
	return is_instance_valid(room) and get_tree().current_scene == room


func _return_to_lamp() -> bool:
	var checkpoint_room := WorldState.checkpoint_room
	var checkpoint_spawn := WorldState.checkpoint_spawn
	if RoomTransitions.go_to(checkpoint_room, checkpoint_spawn) or _try_r1_start(checkpoint_room, checkpoint_spawn):
		return true
	_pending_reason = &""
	return false


## No room would take the player back. They get up where they fell rather than lie in the dark.
func _wake_here() -> void:
	_pending_reason = &""
	if not DeathScreen.is_closed():
		return
	var room := get_tree().current_scene as TransitionRoom
	if room != null:
		room.player.play_respawn(DeathScreen.WAKE_AFTER)
	Health.refill()
	DeathScreen.open()


func _unhandled_input(event: InputEvent) -> void:
	# Only inside real rooms; practice scenes keep their own R reload.
	if event.is_action_pressed(&"player_reset") and get_tree().current_scene is TransitionRoom:
		reset()
		get_viewport().set_input_as_handled()


func _on_transition_completed(room_id: StringName, spawn_id: StringName, room: TransitionRoom) -> void:
	if _pending_reason.is_empty():
		return
	var reason := _pending_reason
	_pending_reason = &""
	if DeathScreen.is_closed():
		room.player.play_respawn(DeathScreen.WAKE_AFTER)
		DeathScreen.open()
	else:
		room.player.play_respawn(0.0, RESET_WAKE_RATE)
	respawned.emit(reason, room_id, spawn_id)


func _on_transition_cancelled(room_id: StringName, spawn_id: StringName, reason: String) -> void:
	if _pending_reason.is_empty():
		return
	if reason == RoomTransitions.CANCEL_DESTINATION_INVALID and _try_r1_start(room_id, spawn_id):
		return
	_wake_here()


func _try_r1_start(failed_room: StringName, failed_spawn: StringName) -> bool:
	# An invalid checkpoint can fall back once to the R1 start (LT-018 section 5).
	return (failed_room != Ids.R1 or failed_spawn != Ids.SPAWN_CHECKPOINT) \
			and RoomTransitions.go_to(Ids.R1, Ids.SPAWN_CHECKPOINT)
