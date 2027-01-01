extends Node2D
## A held, wider shot: while the player stands inside `area`, the room camera rests on `focus`
## at `shot_zoom`. For places where the player must see a machine answer, or a whole arena.

const GROUP := &"camera_frames"
## The player must step this far out before the shot lets go, so its edge cannot flicker.
const EXIT_MARGIN := 40.0

@export var area := Rect2(-100.0, -200.0, 200.0, 220.0)
@export var focus := Vector2.ZERO
@export var shot_zoom := 1.0
@export var active := true


func _enter_tree() -> void:
	add_to_group(GROUP)


func holds(at: Vector2, already_held: bool) -> bool:
	return active and area.grow(EXIT_MARGIN if already_held else 0.0).has_point(to_local(at))
