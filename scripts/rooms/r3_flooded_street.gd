extends "res://scripts/rooms/shallows_room.gd"

const TidePool = preload("res://scripts/world/tide_pool.gd")
const DoorHint = preload("res://scripts/ui/input_hint.gd")

@onready var _pool: TidePool = $TidePool
@onready var _guide: Label = $HUD/Guide
@onready var _market_sign: DoorHint = $MarketSign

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
	_pool.tide_started.connect(_refresh_guide.unbind(1))
	_pool.tide_settled.connect(_refresh_guide.unbind(1))
	$TideController.change_refused.connect(_on_tide_refused)
	_refresh_guide()


func _collect_handle() -> void:
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	$BrassHandle.hide()
	$TideSocket.refresh()


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if flag == Ids.R3_HANDLE_INSTALLED and value:
		WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	elif flag == Ids.R3_LEVER_RELEASED:
		$FloatingLog.set_physics_process(value)
	if flag in [Ids.R3_HANDLE_COLLECTED, Ids.R3_HANDLE_INSTALLED, Ids.R3_LEVER_RELEASED]:
		_refresh_guide()


func _physics_process(_delta: float) -> void:
	$HUD/SwimHint.visible = $Player/WaterProbe.overlaps_area(_pool)


func _refresh_guide() -> void:
	if _pool.is_transitioning:
		_guide.text = "The log is rising…" if _pool.target_is_high else "The log is lowering…"
	elif not WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		_guide.text = "Push the workshop box to reach the brass handle."
	elif not WorldState.has_flag(Ids.R3_HANDLE_INSTALLED):
		_guide.text = "Fit the brass handle into the socket by the water."
	elif WorldState.tide == GameTypes.Tide.LOW:
		_guide.text = "Pull the lever to raise the log."
	elif from_market:
		_guide.text = "← Jump across the log to R2"
	else:
		_guide.text = "Jump across the log to R4 →"

	if _can_enter_market():
		_market_sign.prompt_text = "{interact} Market hall"
	elif _pool.is_transitioning:
		_market_sign.prompt_text = "Wait for the tide to settle"
	else:
		_market_sign.prompt_text = "Market hall · Requires High Tide and a working lever"


func _on_tide_refused(_target: GameTypes.Tide) -> void:
	_guide.text = "Log path blocked · Step clear and try again."


func _can_enter_market() -> bool:
	return WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.tide == GameTypes.Tide.HIGH \
			and not _pool.is_transitioning


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"player_interact") or not player.is_on_floor():
		return
	if player.position.distance_to($HubDoor.position) < 55:
		RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R3)
	elif player.position.distance_to($MarketDoor.position) < 55 and _can_enter_market():
		RoomTransitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3)
