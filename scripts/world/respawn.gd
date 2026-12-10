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
const REASONS: Array[StringName] = [REASON_HAZARD, REASON_OUT_OF_BOUNDS, REASON_RESET, REASON_DEFEAT]

var _pending_reason: StringName = &""


func _ready() -> void:
	RoomTransitions.transition_completed.connect(_on_transition_completed)
	RoomTransitions.transition_cancelled.connect(_on_transition_cancelled)


## True when the respawn was accepted; one respawned signal follows. False means the request
## was ignored: unknown reason, a transition or respawn already running, or no room to load.
func respawn(reason: StringName) -> bool:
	if reason not in REASONS:
		push_warning("Respawn: unknown reason %s" % reason)
		return false
	if not _pending_reason.is_empty():
		return false
	_pending_reason = reason
	if RoomTransitions.go_to(WorldState.checkpoint_room, WorldState.checkpoint_spawn):
		return true
	# LT-018 section 5: the R1 start is the fallback for missing or invalid checkpoint data.
	# A busy transition rejects this second request too, so nothing extra happens then.
	var is_default := WorldState.checkpoint_room == Ids.R1 \
			and WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT
	if not is_default and RoomTransitions.go_to(Ids.R1, Ids.SPAWN_CHECKPOINT):
		return true
	_pending_reason = &""
	return false


func is_respawning() -> bool:
	return not _pending_reason.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	# Only inside real rooms; practice scenes keep their own R reload.
	if event.is_action_pressed(&"player_reset") and get_tree().current_scene is TransitionRoom:
		respawn(REASON_RESET)
		get_viewport().set_input_as_handled()


func _on_transition_completed(room_id: StringName, spawn_id: StringName, room: TransitionRoom) -> void:
	if _pending_reason.is_empty():
		return
	var reason := _pending_reason
	_pending_reason = &""
	room.player.play_respawn()
	respawned.emit(reason, room_id, spawn_id)


func _on_transition_cancelled(_room_id: StringName, _spawn_id: StringName, _reason: String) -> void:
	_pending_reason = &""
