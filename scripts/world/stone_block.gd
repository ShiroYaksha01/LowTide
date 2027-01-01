@tool
extends Node2D
## A length of castle rock, drawn over a collision box. Every length is its own node: Godot
## lights at most sixteen lamps per drawn item, so a room cannot be drawn as one.

const PIXEL := 2.0

var area: Rect2
var body: Texture2D


func _draw() -> void:
	_tile(body, area)


## Repeats a tile across an area at pixel scale, cut to fit. Courses are laid from the room's
## own origin, so neighbouring blocks join without a seam.
func _tile(tile: Texture2D, within: Rect2) -> void:
	var step := tile.get_size() * PIXEL
	var y := floorf(within.position.y / step.y) * step.y
	while y < within.end.y:
		var x := floorf(within.position.x / step.x) * step.x
		while x < within.end.x:
			var piece := Rect2(x, y, step.x, step.y).intersection(within)
			draw_texture_rect_region(tile, piece, Rect2((piece.position - Vector2(x, y)) / PIXEL, piece.size / PIXEL))
			x += step.x
		y += step.y
