extends "res://scripts/enemies/enemy.gd"
## What the lantern leaves behind where you fell.
##
## Death used to cost nothing: you woke at the lamp with five flames and the room reset.
## Now it takes a flame and every drop of oil, and the only way to get them back is to
## walk to the place you died and break this. The walk is the point -- the room you just
## failed has to be crossed again while you are weaker than when it beat you.

const DRIFT := 46.0
const RISE := 14.0
const BOB := 1.6
const STUN_TIME := 0.4
const KNOCKBACK := 30.0
const BODY := Color("#1b2a3a")
const EDGE := Color("#5f8fa8")
const EYE := Color("#cfe6ef")

var _stun_left := 0.0
var _facing := 1.0


func _init() -> void:
	super._init()
	add_to_group(&"shade")


func _ready() -> void:
	super._ready()
	health = 3
	_add_box(Vector2(34.0, 52.0), Vector2(0.0, -30.0))
	defeated.connect(Health.reclaim)


func _on_wounded(attacker: Node2D) -> void:
	_stun_left = STUN_TIME
	position.x += signf(position.x - attacker.position.x) * KNOCKBACK


## It follows, slowly, and it does not fall: a shade has no feet and no floor to stand on.
func _behave(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left -= delta
		return
	var player := _target()
	if player == null:
		return
	_facing = signf(player.global_position.x - global_position.x)
	position.x += _facing * DRIFT * delta
	position.y += signf(player.global_position.y - RISE - global_position.y) * RISE * delta


func _draw() -> void:
	var lift := sin(_clock * 2.4) * BOB
	var at := Vector2(0.0, -30.0 + lift)
	_draw_glow(at, 30.0, 0.05)
	# A hood with nothing in it: the same shape the player casts, drained of its colour.
	var hood := PackedVector2Array([
		at + Vector2(0, -22), at + Vector2(13, -8), at + Vector2(15, 6),
		at + Vector2(9, 20), at + Vector2(-9, 20), at + Vector2(-15, 6),
		at + Vector2(-13, -8)])
	draw_colored_polygon(hood, Color(BODY, 0.88))
	var rim := hood.duplicate()
	rim.append(hood[0])
	draw_polyline(rim, Color(EDGE, 0.55), 1.0)
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(at + Vector2(side * 5.0 - 1.0, -6.0), Vector2(2.0, 7.0)), EYE)
