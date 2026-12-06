extends TransitionRoom


func _ready() -> void:
	set_meta("ready_tide", WorldState.tide)
	var tide_name := "High" if WorldState.tide == GameTypes.Tide.HIGH else "Low"
	$Tide.text = "Arrival tide: " + tide_name
	RoomTransitions.transition_completed.connect(_record_arrival)


func _record_arrival(_room_id: StringName, _spawn_id: StringName, room: TransitionRoom) -> void:
	if room != self:
		return
	set_meta("arrival_position", player.global_position)
	set_meta("arrival_velocity", player.velocity)
