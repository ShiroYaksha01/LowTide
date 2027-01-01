extends "res://scripts/rooms/shallows_room.gd"

const CHAIN := preload("res://sprite/props/chain.png")
const TidePool = preload("res://scripts/world/tide_pool.gd")
const OakDoor = preload("res://scripts/world/oak_door.gd")

@onready var _pool: TidePool = $TidePool
@onready var _market_door: OakDoor = $MarketDoor/StoneArch


func _ready() -> void:
	super._ready()
	$MaintenanceChest.activated.connect(_collect_handle)
	if WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		$MaintenanceChest.set_opened()
		$BrassHandle.hide()

	_chain_log()
	_free_log(WorldState.has_flag(Ids.R3_LEVER_RELEASED))
	WorldState.flag_changed.connect(_on_flag_changed)
	_pool.tide_started.connect(_refresh_door.unbind(1))
	_pool.tide_settled.connect(_refresh_door.unbind(1))
	_refresh_door()


func _collect_handle() -> void:
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	$BrassHandle.hide()
	$TideSocket.refresh()


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if flag == Ids.R3_HANDLE_INSTALLED and value:
		WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	elif flag == Ids.R3_LEVER_RELEASED:
		_free_log(value)
	if flag in [Ids.R3_HANDLE_COLLECTED, Ids.R3_HANDLE_INSTALLED, Ids.R3_LEVER_RELEASED]:
		_refresh_door()


## Until the lever lets it go, the log is chained to the bed of the shaft.
func _chain_log() -> void:
	for side: float in [-1.0, 1.0]:
		var chain := Sprite2D.new()
		chain.name = "Chain%d" % int(side)
		chain.texture = CHAIN
		chain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chain.region_enabled = true
		chain.region_rect = Rect2(0.0, 0.0, CHAIN.get_width(), 18.0)
		chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		chain.scale = Vector2.ONE * 2.0
		chain.position = Vector2(side * 62.0, 14.0)
		chain.add_to_group(&"log_chains")
		$FloatingLog.add_child(chain)


func _free_log(released: bool) -> void:
	$FloatingLog.set_physics_process(released)
	for chain: Node in $FloatingLog.get_children():
		if chain.is_in_group(&"log_chains"):
			(chain as Sprite2D).visible = not released


## A door's lanterns burn when it will open.
func _refresh_door() -> void:
	_market_door.left_lit = _can_enter_market()
	_market_door.right_lit = _can_enter_market()


func _can_enter_market() -> bool:
	return WorldState.has_flag(Ids.R3_LEVER_RELEASED) and WorldState.tide == GameTypes.Tide.HIGH \
			and not _pool.is_transitioning


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"player_interact") or not player.is_on_floor():
		return
	if player.position.distance_to($HubDoor.position) < 55:
		RoomTransitions.travel_to(Ids.R2, Ids.SPAWN_FROM_R3)
	elif player.position.distance_to($MarketDoor.position) < 55:
		if _can_enter_market():
			RoomTransitions.travel_to(Ids.R4, Ids.SPAWN_FROM_R3)
		else:
			_market_door.rattle()
