@tool
extends Node2D
## The shadow that solid things throw on the wall behind them. It is what sets the ground you
## can touch apart from the masonry you cannot.

const DARK := Color(0.01, 0.015, 0.035)
## How far the shadow spreads and how deep it is: beside a wall, under a ceiling, over a floor.
const SIDE := Vector2(72.0, 0.8)
const UNDER := Vector2(84.0, 0.8)
const OVER := Vector2(22.0, 0.5)

## Exposed faces of the rock as [from, to, outward].
var faces: Array[Array] = []
## Thin platforms.
var decks: Array[Rect2] = []


func _draw() -> void:
	for face: Array in faces:
		var out: Vector2 = face[2]
		var spread := SIDE if out.y == 0.0 else UNDER if out.y > 0.0 else OVER
		_fade(face[0], face[1], out * spread.x, spread.y)
	for deck in decks:
		var foot := Vector2(0.0, deck.size.y)
		_fade(deck.position + foot + Vector2(4.0, 0.0), deck.end - Vector2(4.0, 0.0), Vector2(12.0, 52.0), 0.6)


func _fade(from: Vector2, to: Vector2, out: Vector2, depth: float) -> void:
	var near := Color(DARK, depth)
	var middle := Color(DARK, depth * 0.38)
	var far := Color(DARK, 0.0)
	draw_polygon(PackedVector2Array([from, to, to + out * 0.45, from + out * 0.45]), PackedColorArray([near, near, middle, middle]))
	draw_polygon(PackedVector2Array([from + out * 0.45, to + out * 0.45, to + out, from + out]), PackedColorArray([middle, middle, far, far]))
