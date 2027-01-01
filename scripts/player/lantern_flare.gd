class_name LanternFlare
extends Area2D
## The lamplighter's special: a ball of lantern fire that flies level, burns through every
## creature in its way once, and bursts on the first wall or at the end of its reach.

const SPEED := 640.0
const REACH := 560.0
const WALLS := 1 | 8
## The tail streams out over this long, so it never covers the hero at launch.
const KINDLE_TIME := 0.14

var _caster: CharacterBody2D
var _facing := 1.0
var _left := REACH
var _burnt: Array[Area2D] = []

@onready var _flame: AnimatedSprite2D = $Flame


func launch(caster: CharacterBody2D, facing: float, at: Vector2) -> void:
	_caster = caster
	_facing = facing
	position = at


func _ready() -> void:
	var full := _flame.scale
	full.x *= _facing
	_flame.scale = Vector2(full.x * 0.3, full.y * 0.7)
	_flame.create_tween().tween_property(_flame, ^"scale", full, KINDLE_TIME)
	# Cast with the lantern already against a wall: it goes no further than the wall.
	var chest := Vector2(_caster.global_position.x, global_position.y)
	var wall := _wall_between(chest, global_position)
	if wall != Vector2.INF:
		global_position = wall
		_burst.call_deferred()


func _physics_process(delta: float) -> void:
	for area in get_overlapping_areas():
		if area in _burnt:
			continue
		_burnt.append(area)
		if area.has_method(&"take_flare"):
			area.call(&"take_flare", self)
			Juice.play(Juice.FLARE_BURST, area.global_position + Vector2(0.0, -20.0))
		_caster.emit_signal(&"target_hit", area, false)
	var step := minf(SPEED * delta, _left)
	var ahead := global_position + Vector2(step * _facing, 0.0)
	var wall := _wall_between(global_position, ahead)
	if wall != Vector2.INF:
		global_position = wall
		_burst()
		return
	global_position = ahead
	_left -= step
	if _left <= 0.0:
		_burst()


func _wall_between(from: Vector2, to: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(from, to, WALLS, [_caster.get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return hit["position"] if hit else Vector2.INF


func _burst() -> void:
	Sound.play(&"flare_burst", global_position)
	Juice.play(Juice.FLARE_BURST, global_position)
	Juice.shake(4.0)
	queue_free()
