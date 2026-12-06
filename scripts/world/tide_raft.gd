extends AnimatableBody2D

const TidePool = preload("res://scripts/world/tide_pool.gd")

@export var tide_pool: TidePool
## The deck's height above the water surface.
@export_range(0.0, 64.0, 1.0) var freeboard := 18.0


func _ready() -> void:
	if tide_pool != null:
		_follow_waterline()
	else:
		set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(tide_pool):
		_follow_waterline()


func _follow_waterline() -> void:
	global_position.y = tide_pool.get_surface_y() - freeboard
