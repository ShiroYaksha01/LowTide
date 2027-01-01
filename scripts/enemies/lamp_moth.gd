extends "res://scripts/enemies/enemy.gd"
## A lamp moth: hovers, shivers as a warning, dives at the player, then flies back.
## One slash, or a bounce, defeats it.

const SIGHT := 230.0
const WARNING := 0.5
const REST := 1.6
const DIVE_SPEED := 300.0
const RETURN_SPEED := 130.0
const SHEET := preload("res://sprite/enemies/lamp_moth.png")

enum State { HOVER, WARN, DIVE, RETURN }

var state: State = State.HOVER

var _home := Vector2.ZERO
var _aim := Vector2.ZERO
var _timer := REST


func _ready() -> void:
	super._ready()
	_home = position
	_add_box(Vector2(36.0, 28.0), Vector2.ZERO)


func _behave(delta: float) -> void:
	match state:
		State.HOVER:
			position = _home + Vector2(sin(_clock * 1.7) * 10.0, sin(_clock * 3.1) * 6.0)
			_timer -= delta
			var player := _target()
			if _timer <= 0.0 and player != null and global_position.distance_to(player.global_position) < SIGHT:
				state = State.WARN
				_timer = WARNING
				Sound.play(&"flutter", global_position)
		State.WARN:
			_timer -= delta
			var player := _target()
			if _timer <= 0.0 and player != null:
				# Aim at where the player is now, at chest height, so moving dodges it.
				_aim = player.position + Vector2(0.0, -36.0)
				state = State.DIVE
				Sound.play(&"dive", global_position)
		State.DIVE:
			position = position.move_toward(_aim, DIVE_SPEED * delta)
			if position.is_equal_approx(_aim):
				state = State.RETURN
		State.RETURN:
			position = position.move_toward(_home, RETURN_SPEED * delta)
			if position.is_equal_approx(_home):
				state = State.HOVER
				_timer = REST


func _draw() -> void:
	var shiver := Vector2(sin(_clock * 60.0) * 2.0, 0.0) if state == State.WARN else Vector2.ZERO
	_draw_glow(shiver, 26.0, 0.18 if state == State.WARN else 0.07)
	var rate := 22.0 if state == State.DIVE else 10.0
	_draw_sheet(SHEET, int(_clock * rate) % 4, 4, Vector2(24.0, 21.0), 1.25, 1.0, shiver)
