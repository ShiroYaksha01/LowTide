extends AnimatableBody2D

const TidePool = preload("res://scripts/world/tide_pool.gd")
const PLAYER_MASK := 32
const TERRAIN_MASK := 1

@export var tide_pool: TidePool
## The deck's height above the water surface.
@export_range(0.0, 64.0, 1.0) var freeboard := 18.0


func _ready() -> void:
	add_to_group(&"tide_blockers")
	if tide_pool != null:
		# Place the deck immediately before physics starts carrying riders.
		var sync_enabled: bool = sync_to_physics
		sync_to_physics = false
		_follow_waterline()
		sync_to_physics = sync_enabled
	else:
		set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(tide_pool):
		_follow_waterline()


func _follow_waterline() -> void:
	global_position.y = tide_pool.get_surface_y() - freeboard


func can_change_tide(target: GameTypes.Tide) -> bool:
	if not is_instance_valid(tide_pool):
		return true
	var deck_col := _find_collision_shape()
	if deck_col == null or deck_col.shape == null:
		return true

	var target_depth := tide_pool.high_depth if target == GameTypes.Tide.HIGH else tide_pool.low_depth
	var target_surface_y := tide_pool.to_global(Vector2(0.0, -target_depth)).y
	var target_y := target_surface_y - freeboard
	var delta_y := target_y - global_position.y
	if is_zero_approx(delta_y):
		return true

	var space := get_world_2d().direct_space_state
	var deck_global := deck_col.global_transform
	var dest_query := PhysicsShapeQueryParameters2D.new()
	dest_query.shape = deck_col.shape
	dest_query.transform = deck_global.translated(Vector2(0.0, delta_y))
	dest_query.collision_mask = PLAYER_MASK
	dest_query.exclude = [get_rid()]
	if not space.intersect_shape(dest_query, 1).is_empty():
		return false

	# If rising, check whether a player riding on top of the deck would be crushed into terrain.
	if delta_y < 0.0:
		var rider_query := PhysicsShapeQueryParameters2D.new()
		rider_query.shape = deck_col.shape
		rider_query.transform = deck_global.translated(Vector2(0.0, -8.0))
		rider_query.collision_mask = PLAYER_MASK
		rider_query.exclude = [get_rid()]
		for hit in space.intersect_shape(rider_query, 4):
			var rider := hit.get("collider") as Node2D
			if rider == null:
				continue
			var body_shape := rider.get_node_or_null("BodyShape") as CollisionShape2D
			if body_shape == null or body_shape.shape == null:
				continue
			var crush_query := PhysicsShapeQueryParameters2D.new()
			crush_query.shape = body_shape.shape
			crush_query.transform = body_shape.global_transform.translated(Vector2(0.0, delta_y))
			crush_query.collision_mask = TERRAIN_MASK
			crush_query.exclude = [get_rid(), rider.get_rid()]
			if not space.intersect_shape(crush_query, 1).is_empty():
				return false

	return true


func _find_collision_shape() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null
