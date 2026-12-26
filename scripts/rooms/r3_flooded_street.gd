extends "res://scripts/rooms/shallows_room.gd"

var from_market: bool:
	get:
		return arrival_spawn_id == Ids.SPAWN_FROM_R4


func _ready() -> void:
	super._ready()
	$MaintenanceChest.activated.connect(_collect_handle)
	if WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		$MaintenanceChest.set_opened()
		$BrassHandle.hide()

	$FloatingLog.set_physics_process(WorldState.has_flag(Ids.R3_LEVER_RELEASED))
	WorldState.flag_changed.connect(_on_flag_changed)


func _collect_handle() -> void:
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	$BrassHandle.hide()
	$TideSocket.refresh()


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if flag == Ids.R3_HANDLE_INSTALLED and value:
		WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	elif flag == Ids.R3_LEVER_RELEASED:
		$FloatingLog.set_physics_process(value)


func _physics_process(_delta: float) -> void:
	$HUD/SwimHint.visible = $Player/WaterProbe.overlaps_area($TidePool)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"player_interact") or not player.is_on_floor():
		return
	if player.position.distance_to($HubDoor.position) < 55:
		RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R3)
	elif player.position.distance_to($MarketDoor.position) < 55:
		if WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.tide == GameTypes.Tide.HIGH and not $TidePool.is_transitioning:
			RoomTransitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3)
