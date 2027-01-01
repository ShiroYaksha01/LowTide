extends Camera2D
## The close camera of the playable rooms. It shows only the stretch of castle around the player,
## leads the way they face, ignores small hops, and lets them peek up or down by holding still.
## Where a puzzle or a fight needs more room, a CameraFrame widens the shot (camera_frame.gd).
## The scene's limits still decide where a room ends.

const CameraFrame = preload("res://scripts/world/camera_frame.gd")

## How far ahead of the player the view leads, and how quickly it swings round on a turn.
@export var lead := 80.0
@export var lead_speed := 170.0
## The player's feet sit this far below the middle of the view.
@export var headroom := 70.0
## A jump moves the view only once it climbs past this, so a plain hop leaves it still.
@export var hop_slack := 115.0
@export var follow_rate := 6.0
@export var fall_rate := 12.0
@export var frame_rate := 3.0
## Holding up or down while standing still looks that way after a pause.
@export var peek_distance := 150.0
@export var peek_delay := 0.45

@onready var _player: CharacterBody2D = get_parent()
@onready var _sprite: AnimatedSprite2D = _player.get_node(^"AnimatedSprite2D")
@onready var close_zoom: float = zoom.x

var _lead := 0.0
var _ground_y := 0.0
var _peek_time := 0.0
var _frame: CameraFrame


func _ready() -> void:
	top_level = true
	process_callback = CAMERA2D_PROCESS_PHYSICS
	# After the player has moved, so the view never trails by a tick.
	process_physics_priority = 10
	snap()


## Cuts straight to the player, for arrivals.
func snap() -> void:
	_lead = _facing() * lead
	_ground_y = _player.global_position.y
	_peek_time = 0.0
	_frame = _find_frame()
	zoom = Vector2.ONE * _target_zoom()
	global_position = _target()
	reset_smoothing()
	force_update_scroll()


func _physics_process(delta: float) -> void:
	_frame = _find_frame()
	_lead = move_toward(_lead, _facing() * lead, lead_speed * delta)
	var feet := _player.global_position.y
	if _player.is_on_floor() or _player.call(&"is_underwater"):
		_ground_y = feet
	else:
		_ground_y = clampf(_ground_y, feet, feet + hop_slack)
	_update_peek(delta)

	zoom = Vector2.ONE * lerpf(zoom.x, _target_zoom(), _ease(frame_rate, delta))
	var target := _target()
	var falling := _frame == null and target.y > global_position.y and _player.velocity.y > 0.0
	var rate := frame_rate if _frame != null else follow_rate
	global_position = Vector2(
			lerpf(global_position.x, target.x, _ease(rate, delta)),
			lerpf(global_position.y, target.y, _ease(fall_rate if falling else rate, delta)))


func _ease(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


func _facing() -> float:
	return -1.0 if _sprite.flip_h else 1.0


func _update_peek(delta: float) -> void:
	var aim := Input.get_axis(&"player_up", &"player_down")
	var still := _player.is_on_floor() and _player.velocity.is_zero_approx()
	_peek_time = _peek_time + delta if still and not is_zero_approx(aim) else 0.0


func _find_frame() -> CameraFrame:
	for node: Node in get_tree().get_nodes_in_group(CameraFrame.GROUP):
		var candidate := node as CameraFrame
		if candidate.holds(_player.global_position, candidate == _frame):
			return candidate
	return null


func _target_zoom() -> float:
	return _frame.shot_zoom if _frame != null else close_zoom


## Kept inside the limits here as well, so easing never winds up against a wall of the room.
func _target() -> Vector2:
	var at := Vector2(_player.global_position.x + _lead, _ground_y - headroom)
	if _frame != null:
		at = _frame.to_global(_frame.focus)
	elif _peek_time >= peek_delay:
		at.y += peek_distance * signf(Input.get_axis(&"player_up", &"player_down"))
	var half := get_viewport_rect().size * 0.5 / zoom
	return Vector2(_inside(at.x, limit_left + half.x, limit_right - half.x),
			_inside(at.y, limit_top + half.y, limit_bottom - half.y))


func _inside(value: float, low: float, high: float) -> float:
	return clampf(value, low, high) if low <= high else (low + high) * 0.5
