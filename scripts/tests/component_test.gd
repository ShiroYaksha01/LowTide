extends "res://scripts/tests/animation_test.gd"

@onready var _camera: Camera2D = $Player/RoomCamera
@onready var _base_zoom: float = _camera.zoom.x
@onready var _room_title: Label = %Title
@onready var _tide_status: Label = %TideStatus
@onready var _pump_room: Node2D = $PumpRoom
@onready var _pump_room_end: Marker2D = $PumpRoom/CameraBottomRight

var _in_pump_room := false


func _ready() -> void:
	super._ready()
	get_viewport().size_changed.connect(_fit_camera_to_room)
	$PumpRoom/Entry.body_entered.connect(_on_pump_room_entered)
	$PumpRoom/Goal.body_entered.connect(_on_pump_room_cleared)
	$PumpRoom/TideLever.toggled.connect(_on_lever_toggled.bind(true))
	$PumpRoom/TidePool.tide_settled.connect(_on_tide_settled.bind(true))
	_fit_camera_to_room()


func _fit_camera_to_room() -> void:
	var viewport_size := get_viewport_rect().size
	var room_width := _camera.limit_right - _camera.limit_left
	var room_height := _camera.limit_bottom - _camera.limit_top
	# For tall or wide panels, zoom in only enough to keep the view inside the walls.
	var fit_zoom := maxf(viewport_size.x / room_width, viewport_size.y / room_height)
	_camera.zoom = Vector2.ONE * maxf(_base_zoom, fit_zoom)
	_camera.reset_smoothing()


func _on_pump_room_entered(body: Node2D) -> void:
	if body != _player or _in_pump_room:
		return
	_in_pump_room = true
	_room_title.text = "Pump room"
	_tide_status.text = "Low tide"
	_camera.limit_left = roundi(_pump_room.global_position.x)
	_camera.limit_top = roundi(_pump_room.global_position.y)
	_camera.limit_right = roundi(_pump_room_end.global_position.x)
	_camera.limit_bottom = roundi(_pump_room_end.global_position.y)
	_fit_camera_to_room()
	_camera.force_update_scroll()


func _on_pump_room_cleared(body: Node2D) -> void:
	if body == _player:
		_room_title.text = "Pump room cleared"


func _on_lever_toggled(high: bool, pump_room := false) -> void:
	if pump_room == _in_pump_room:
		_tide_status.text = "Tide rising" if high else "Tide draining"


func _on_tide_settled(high: bool, pump_room := false) -> void:
	if pump_room == _in_pump_room:
		_tide_status.text = "High tide" if high else "Low tide"
