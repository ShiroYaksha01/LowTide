extends Node2D

var from_market := false


func _ready() -> void:
	$MaintenanceChest.activated.connect(_collect_handle)
	if WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		$MaintenanceChest.set_opened()
		$BrassHandle.hide()
	if from_market:
		$Player.position = $MarketDoor.position
		if WorldState.has_flag(Ids.R3_HANDLE_INSTALLED):
			$TideController.request_toggle()


func _collect_handle() -> void:
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	$BrassHandle.hide()
	$TideSocket.refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"practice_reset"):
		if WorldState.checkpoint_room == Ids.R2:
			_enter_hub(Ids.SPAWN_CHECKPOINT)
		else:
			get_tree().reload_current_scene()
	elif event.is_action_pressed(&"player_interact") and $Player.is_on_floor():
		if $Player.position.distance_to($HubDoor.position) < 55:
			_enter_hub(Ids.SPAWN_FROM_R3)
		elif $Player.position.distance_to($MarketDoor.position) < 55:
			get_tree().change_scene_to_file("res://scenes/rooms/r4_market_entrance.tscn")


func _enter_hub(arrival: StringName) -> void:
	var hub = load("res://scenes/rooms/r2_shallows_hub.tscn").instantiate()
	hub.arrival = arrival
	get_tree().change_scene_to_node(hub)
