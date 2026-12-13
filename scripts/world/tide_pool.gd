@tool
extends Area2D

signal tide_started(high: bool)
signal tide_settled(high: bool)

## The scene origin is the bottom-left corner of the basin.
@export_range(1.0, 4096.0, 1.0, "or_greater") var pool_width := 416.0:
	set(value):
		pool_width = value
		if Engine.is_editor_hint() and is_node_ready():
			_fit_water(low_depth)

@export_range(1.0, 4096.0, 1.0, "or_greater") var low_depth := 50.0:
	set(value):
		low_depth = value
		if Engine.is_editor_hint() and is_node_ready():
			_fit_water(low_depth)

@export_range(1.0, 4096.0, 1.0, "or_greater") var high_depth := 194.0
@export_range(0.1, 30.0, 0.1, "or_greater") var transition_seconds := 2.2

var target_is_high: bool:
	get:
		return _high_tide

var is_transitioning: bool:
	get:
		return is_physics_processing()

@onready var _water_shape: CollisionShape2D = $WaterShape
@onready var _foreground: Node2D = $Foreground

var _depth := 0.0
var _high_tide := false


func _ready() -> void:
	_foreground.draw.connect(_draw_foreground)
	_fit_water(low_depth)
	set_physics_process(false)


## Apply the arrival state without starting a gameplay tide change.
func initialize_tide(tide: GameTypes.Tide) -> void:
	_high_tide = tide == GameTypes.Tide.HIGH
	set_physics_process(false)
	_fit_water(high_depth if _high_tide else low_depth)


func get_surface_y() -> float:
	return to_global(Vector2(0.0, -_depth)).y


## Connect a lever's toggled signal here. Switching mid-travel reverses from the current level.
func set_high_tide(high: bool) -> void:
	if Engine.is_editor_hint() or high == _high_tide:
		return
	_high_tide = high
	set_physics_process(true)
	tide_started.emit(high)


func _physics_process(delta: float) -> void:
	var depth_range := maxf(high_depth - low_depth, 0.0)
	var target_depth := low_depth + depth_range if _high_tide else low_depth
	var travel_per_frame := depth_range * delta / transition_seconds
	_fit_water(move_toward(_depth, target_depth, travel_per_frame))
	if _depth == target_depth:
		set_physics_process(false)
		tide_settled.emit(_high_tide)


func _fit_water(depth: float) -> void:
	_depth = depth
	var shape := _water_shape.shape as RectangleShape2D
	shape.size = Vector2(pool_width, depth)
	_water_shape.position = Vector2(pool_width * 0.5, -depth * 0.5)
	queue_redraw()
	_foreground.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0.0, -_depth, pool_width, _depth), Color("#19404b"))


func _draw_foreground() -> void:
	var surface := -_depth
	_foreground.draw_rect(Rect2(0.0, surface, pool_width, _depth), Color("#19404bbd"))
	_foreground.draw_rect(Rect2(0.0, surface, pool_width, minf(12.0, _depth)), Color("#24596bbf"))
	_foreground.draw_line(Vector2(0.0, surface), Vector2(pool_width, surface), Color("#70c5bf"), 2.0)
	for x in range(18, int(pool_width) - 20, 43):
		_foreground.draw_line(Vector2(x, surface + 6.0), Vector2(x + 20.0, surface + 6.0), Color("#377481"), 1.0)
