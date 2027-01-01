class_name PlayerEyes
extends Sprite2D
## The lamplighter's eyes, apart from the body so they can blink on their own time.
## tools/make_player_art.py draws them and stores, per clip and frame, where they sit in the hood
## and which mood they are in (metadata "eyes" on the SpriteFrames; mood -1 means no face yet).

enum Mood { OPEN, HALF, SHUT, WIDE, FIERCE, HURT }

const CELL := Vector2(64.0, 64.0)
const BLINK: Array[Mood] = [Mood.HALF, Mood.SHUT, Mood.SHUT, Mood.HALF]
const BLINK_STEP := 0.045

@export var min_wait := 1.8
@export var max_wait := 5.0
@export_range(0.0, 1.0) var double_blink_chance := 0.18

var _wait := 0.0
var _blink_time := -1.0

@onready var _body: AnimatedSprite2D = get_parent()
@onready var _marks: Dictionary = _body.sprite_frames.get_meta(&"eyes")


func _ready() -> void:
	_wait = randf_range(min_wait, max_wait)


func _process(delta: float) -> void:
	_tick_blink(delta)
	var mark: Vector3i = _marks[_body.animation][_body.frame]
	visible = mark.z >= 0
	if not visible:
		return
	var width := get_rect().size.x
	flip_h = _body.flip_h
	position = Vector2(mark.x, mark.y) - CELL * 0.5
	if flip_h:
		position.x = -position.x - width
	position += _body.offset
	# Only calm eyes blink. A scowl or a wince holds.
	var calm := mark.z == Mood.OPEN or mark.z == Mood.WIDE
	frame = BLINK[int(_blink_time / BLINK_STEP)] if calm and is_blinking() else mark.z


func is_blinking() -> bool:
	return _blink_time >= 0.0


func _tick_blink(delta: float) -> void:
	if is_blinking():
		_blink_time += delta
		if _blink_time >= BLINK_STEP * BLINK.size():
			_blink_time = -1.0
			_wait = 0.12 if randf() < double_blink_chance else randf_range(min_wait, max_wait)
		return
	_wait -= delta
	if _wait <= 0.0:
		_blink_time = 0.0
