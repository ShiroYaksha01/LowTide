@tool
class_name DeepWaterBarrier
extends StaticBody2D
## Blocks entry into deep-water routes until the Diving Bell ability is owned (LT-049).

signal access_changed(allowed: bool)

@export var barrier_size := Vector2(160.0, 24.0):
	set(value):
		barrier_size = Vector2(maxf(value.x, 8.0), maxf(value.y, 8.0))
		if is_node_ready():
			_refresh_geometry()

@export var required_ability: StringName = Ids.DIVING_BELL:
	set(value):
		required_ability = value
		if is_node_ready() and not Engine.is_editor_hint():
			_apply()

@export var require_high_tide := false:
	set(value):
		require_high_tide = value
		if is_node_ready() and not Engine.is_editor_hint():
			_apply()

@onready var _collider: CollisionShape2D = $CollisionShape2D
@onready var _status: Label = $Status

var _last_allowed := false


func _ready() -> void:
	_refresh_geometry()
	if Engine.is_editor_hint():
		_update_visuals(false)
		return
	WorldState.ability_gained.connect(_on_ability_gained)
	WorldState.tide_changed.connect(_on_tide_changed)
	WorldState.state_reset.connect(_apply)
	_last_allowed = can_enter()
	_apply(false)


func can_enter() -> bool:
	if Engine.is_editor_hint():
		return false
	if required_ability != &"" and not WorldState.has_ability(required_ability):
		return false
	if require_high_tide and WorldState.tide != GameTypes.Tide.HIGH:
		return false
	return true


func _on_ability_gained(_ability: StringName) -> void:
	_apply()


func _on_tide_changed(_tide: GameTypes.Tide) -> void:
	if require_high_tide:
		_apply()


func _apply(notify := true) -> void:
	var allowed := can_enter()
	_collider.set_deferred(&"disabled", allowed)
	_update_visuals(allowed)
	if notify and allowed != _last_allowed:
		_last_allowed = allowed
		access_changed.emit(allowed)
	else:
		_last_allowed = allowed


func _refresh_geometry() -> void:
	var rect := RectangleShape2D.new()
	rect.size = barrier_size
	_collider.shape = rect
	_collider.position = barrier_size * 0.5
	_status.offset_left = 0.0
	_status.offset_right = barrier_size.x
	_status.offset_top = -24.0
	queue_redraw()


func _update_visuals(allowed: bool) -> void:
	if allowed:
		_status.text = "Deep Water Open"
		_status.add_theme_color_override(&"font_color", Color("#7fe3c4"))
	else:
		var missing_bell := required_ability != &"" and (Engine.is_editor_hint() or not WorldState.has_ability(required_ability))
		var missing_tide := require_high_tide and (Engine.is_editor_hint() or WorldState.tide != GameTypes.Tide.HIGH)
		if missing_bell and missing_tide:
			_status.text = "Need Diving Bell + High Tide"
		elif missing_bell:
			_status.text = "Need Diving Bell"
		else:
			_status.text = "Need High Tide"
		_status.add_theme_color_override(&"font_color", Color("#f29b82"))
	queue_redraw()


func _draw() -> void:
	var allowed := false if Engine.is_editor_hint() else can_enter()
	if allowed:
		draw_rect(Rect2(Vector2.ZERO, barrier_size), Color(0.24, 0.62, 0.56, 0.14))
		draw_rect(Rect2(Vector2.ZERO, barrier_size), Color(0.48, 0.88, 0.78, 0.45), false, 1.5)
		return

	draw_rect(Rect2(Vector2.ZERO, barrier_size), Color(0.55, 0.22, 0.18, 0.48))
	var stripe_color := Color(0.95, 0.52, 0.38, 0.75)
	var step := 20.0
	var x := 0.0
	while x < barrier_size.x:
		var x2 := minf(x + 10.0, barrier_size.x)
		draw_line(Vector2(x, barrier_size.y), Vector2(x2, 0.0), stripe_color, 2.0)
		x += step
	draw_rect(Rect2(Vector2.ZERO, barrier_size), Color(0.96, 0.58, 0.42, 0.9), false, 2.0)
