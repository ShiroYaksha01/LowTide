extends "res://scripts/enemies/enemy.gd"
## A soot mite: walks a short beat. Two slashes defeat it.

const SPEED := 60.0
const STUN_TIME := 0.35
## Its legs are a small sound, for when it is close.
const HEARD_FROM := 420.0
const KNOCKBACK := 24.0
const SHEET := preload("res://sprite/enemies/soot_mite.png")

## How far it walks either side of where it is placed.
@export var patrol := 120.0

var _home_x := 0.0
var _direction := 1.0
var _stun_left := 0.0
var _scuttle_wait := randf()


func _ready() -> void:
	super._ready()
	health = 2
	_home_x = position.x
	_add_box(Vector2(42.0, 30.0), Vector2(0.0, -15.0))


func _on_wounded(attacker: Node2D) -> void:
	_stun_left = STUN_TIME
	var away := signf(position.x - attacker.position.x)
	position.x = clampf(position.x + away * KNOCKBACK, _home_x - patrol, _home_x + patrol)


func _behave(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left -= delta
		return
	position.x += _direction * SPEED * delta
	_scuttle_wait -= delta
	if _scuttle_wait <= 0.0:
		_scuttle_wait = randf_range(0.5, 1.1)
		var player := _target()
		if player != null and global_position.distance_to(player.global_position) < HEARD_FROM:
			Sound.play(&"skitter", global_position)
	if absf(position.x - _home_x) >= patrol:
		_direction = signf(_home_x - position.x)


func _draw() -> void:
	_draw_glow(Vector2(0.0, -16.0), 24.0, 0.07)
	_draw_sheet(SHEET, int(_clock * 8.0) % 4, 4, Vector2(16.0, 23.0), 1.5, _direction)
