extends "res://scripts/enemies/enemy.gd"
## A drowned sentry: waits in armour, winds up, charges, then pants with its guard down.
## Only slashes landed while it pants count. Four defeat it.

const SIGHT := 280.0
const WINDUP := 0.55
const RECOVER := 1.4
const CHARGE_SPEED := 330.0
const SHEET := preload("res://sprite/enemies/drowned_sentry.png")

enum State { WAIT, WINDUP, CHARGE, RECOVER }

## How far a charge can carry it either side of where it is placed.
@export var patrol := 140.0

var state: State = State.WAIT

var _home_x := 0.0
var _direction := -1.0
var _timer := 0.0


func _ready() -> void:
	super._ready()
	health = 4
	_home_x = position.x
	_add_box(Vector2(40.0, 62.0), Vector2(0.0, -31.0))


func take_slash(attacker: Node2D) -> void:
	if state != State.RECOVER:
		# The blow rings off its helmet.
		_timer = minf(_timer, WINDUP)
		Sound.play(&"clank", global_position)
		Juice.impact(global_position + Vector2(0.0, -40.0), 0.5, Color("#c8d8e0"))
		return
	super.take_slash(attacker)


func _hurts_on_touch() -> bool:
	return state != State.RECOVER


func _behave(delta: float) -> void:
	_timer = maxf(_timer - delta, 0.0)
	match state:
		State.WAIT:
			var player := _target()
			if player != null and absf(player.position.y - position.y) < 50.0 \
					and absf(player.position.x - position.x) < SIGHT:
				_direction = 1.0 if player.position.x > position.x else -1.0
				state = State.WINDUP
				_timer = WINDUP
				Sound.play(&"sentry", global_position)
		State.WINDUP:
			if _timer == 0.0:
				state = State.CHARGE
				Sound.play(&"sentry_charge", global_position)
		State.CHARGE:
			var end := _home_x + _direction * patrol
			position.x = move_toward(position.x, end, CHARGE_SPEED * delta)
			if is_equal_approx(position.x, end):
				state = State.RECOVER
				_timer = RECOVER
				Sound.play(&"sentry_open", global_position)
		State.RECOVER:
			if _timer == 0.0:
				state = State.WAIT


func _draw() -> void:
	var frame := int(_clock * 2.0) % 2
	var shake := Vector2.ZERO
	if state == State.WINDUP:
		frame = 2
		shake.x = sin(_clock * 50.0) * 1.5
	elif state == State.CHARGE:
		frame = 3 + int(_clock * 12.0) % 2
	elif state == State.RECOVER:
		frame = 5 + int(_clock * 4.0) % 2
		# Guard down: the drowned heart shows.
		_draw_glow(Vector2(_direction * 6.0, -26.0), 22.0, 0.2)
	_draw_sheet(SHEET, frame, 7, Vector2(30.0, 55.0), 1.5, _direction, shake)
