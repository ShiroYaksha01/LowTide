extends "res://scripts/rooms/shallows_room.gd"

var from_market := false


func _ready() -> void:
	super._ready()
	$MaintenanceChest.activated.connect(_collect_handle)
	if WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		$MaintenanceChest.set_opened()
		$BrassHandle.hide()

	$FloatingLog.set_physics_process(WorldState.has_flag(Ids.R3_LEVER_RELEASED))
	$TidePool.tide_started.connect(queue_redraw.unbind(1))
	$TidePool.tide_settled.connect(queue_redraw.unbind(1))
	WorldState.flag_changed.connect(_on_flag_changed)
	$TidePool.tide_started.connect(_refresh_guide.unbind(1))
	$TidePool.tide_settled.connect(_refresh_guide.unbind(1))
	$TideController.change_refused.connect(_on_tide_refused)
	if from_market:
		player.position = $MarketDoor.position
		$Player/Camera.align()
		if WorldState.has_flag(Ids.R3_HANDLE_INSTALLED):
			$TideController.request_toggle()
	_refresh_guide()


func _collect_handle() -> void:
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	$BrassHandle.hide()
	$TideSocket.refresh()
	_refresh_guide()


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if flag == Ids.R3_HANDLE_INSTALLED and value:
		WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	elif flag == Ids.R3_LEVER_RELEASED:
		$FloatingLog.set_physics_process(value)
	_refresh_guide()


func _physics_process(_delta: float) -> void:
	$HUD/SwimHint.visible = $Player/WaterProbe.overlaps_area($TidePool)


func _draw() -> void:
	if $TidePool.is_transitioning or not $TidePool.target_is_high:
		return
	var direction := -1 if from_market else 1
	for start in [Vector2(1048, 358), Vector2(1358, 358)]:
		var ink: Color = Color(0.93, 0.94, 0.83)
		for i in range(0, 12, 2):
			draw_line(_jump_hint(start, i), _jump_hint(start, i + 1), ink, 2.5, true)
		var tip: Vector2 = _jump_hint(start, 12)
		draw_polyline(PackedVector2Array([tip - Vector2(12 * direction, 3), tip, tip - Vector2(2 * direction, 13)]), ink, 2.5, true)


func _jump_hint(start: Vector2, step: int) -> Vector2:
	var t: float = (12 - step if from_market else step) / 12.0
	return start + Vector2(138 * t, -156 * t * (1 - t))


func _refresh_guide() -> void:
	var guide: Label = $HUD/Guide
	if not WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		guide.text = "Push the workshop box to reach the brass handle."
	elif not WorldState.has_flag(Ids.R3_HANDLE_INSTALLED):
		guide.text = "Fit the brass handle into the socket by the water."
	elif $TidePool.is_transitioning:
		guide.text = "Wait for the tide to settle."
	elif WorldState.tide == GameTypes.Tide.LOW:
		guide.text = "Pull the lever to raise the log."
	elif from_market:
		guide.text = "← Jump across the log to R2"
	else:
		guide.text = "Jump across the log to R4 →"


func _on_tide_refused(_target: GameTypes.Tide) -> void:
	$HUD/Guide.text = "Log path blocked · Step clear and try again."


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"player_interact") or not player.is_on_floor():
		return
	if player.position.distance_to($HubDoor.position) < 55:
		RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R3)
	elif player.position.distance_to($MarketDoor.position) < 55:
		if WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.tide == GameTypes.Tide.HIGH and not $TidePool.is_transitioning:
			get_tree().change_scene_to_file("res://scenes/rooms/r4_market_entrance.tscn")
