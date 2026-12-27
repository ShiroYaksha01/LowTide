@tool
extends "res://scripts/world/castle_depths.gd"
## R3: the workshop passage. Nothing here looks like a water surface, so the tide
## pool stays the only thing that reads as water. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/workshop.png")
const BODY := preload("res://sprite/rooms/workshop_body.png")
const CAP := preload("res://sprite/rooms/workshop_cap.png")

## Its platforms carry the collision; this draws the stone over them.
@export var geometry: Node2D


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(690.0, 160.0), 2.4, 0.6, Color("#9fd4dc")],
			[Vector2(1270.0, 470.0), 2.4, 0.5, Color("#58e0d0")], [Vector2(780.0, 480.0), 2.0, 0.9, WARM],
			[Vector2(230.0, 560.0), 1.8, 0.7, WARM]]
	for lamp: Vector2 in [Vector2(500, 250), Vector2(940, 250), Vector2(1450, 250)]:
		spots.append([lamp, 1.5, 0.75, WARM])
	return spots


func _draw_room() -> void:
	draw_texture_rect(BACKDROP, Rect2(0.0, -170.0, 1800.0, 1000.0), false)
	_draw_drips()
	# Solid rock under the floor.
	_tile(BODY, Rect2(0.0, 700.0, 1800.0, 130.0))
	for child in geometry.get_children():
		# The moving box lives outside this node, so every child here is fixed stone.
		if child is StaticBody2D:
			_draw_stone(Rect2(child.position, child.block_size), BODY, CAP)
	_draw_box_cues()
	_draw_motes()


## Slow drips from the workshop's pipe.
func _draw_drips() -> void:
	for drip: Vector2 in [Vector2(470.0, 418.0), Vector2(736.0, 418.0)]:
		var fall := fposmod(_time * 0.7 + drip.x * 0.01, 1.0)
		_box(drip.x, snappedf(drip.y + fall * fall * 250.0, PIXEL), 2.0, 8.0, Color(0.55, 0.8, 0.85, 0.55))


## The box puzzle's target and push arrow. Their shapes live on the hidden floor node.
func _draw_box_cues() -> void:
	var floor_node: Node2D = geometry.get_node("WorkshopFloor")
	for cue in ["BoxTarget", "PushDirection"]:
		var line: Line2D = floor_node.get_node(cue)
		var offset := Transform2D(0.0, floor_node.position)
		draw_polyline(offset * line.points, line.default_color, line.width)
