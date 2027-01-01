@tool
extends "res://scripts/world/castle_depths.gd"
## R3: the storm drain and the workshop passage. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/workshop.png")
const BACKDROP_RELIEF := preload("res://sprite/rooms/workshop_n.png")
const BODY := preload("res://sprite/rooms/workshop_body.png")
const BODY_RELIEF := preload("res://sprite/rooms/workshop_body_n.png")
const CAP := preload("res://sprite/rooms/workshop_cap.png")
const BARREL := preload("res://sprite/props/barrel.png")
const CRATE := preload("res://sprite/props/crate_plain.png")

## Its platforms carry the collision; this draws the stone over them.
@export var geometry: Node2D


func _wall() -> Array:
	return [BACKDROP, BACKDROP_RELIEF, Rect2(-1400.0, -400.0, 3380.0, 1280.0)]


func _masonry() -> Array[Texture2D]:
	return [BODY, BODY_RELIEF, CAP]


func _ledge_tint() -> Color:
	return Color(1.12, 1.0, 0.92)


func _platforms() -> Array[Node]:
	return geometry.get_children()


## The ground under the workshop and the basin.
func _rock() -> Array[Rect2]:
	return [Rect2(16.0, 702.0, 1800.0, 178.0)]


## What carries the long walkway over the workshop.
func _pillars() -> Array[Rect2]:
	return [Rect2(536.0, 390.0, 36.0, 290.0), Rect2(770.0, 390.0, 36.0, 290.0)]


func _dressing() -> Array[Array]:
	return [[BARREL, Vector2(-1300, 374)], [CRATE, Vector2(-930, 374)], [BARREL, Vector2(60, 680)], [CRATE, Vector2(112, 680)]]


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(1270.0, 520.0), 2.4, 0.7, Color("#58e0d0")], [Vector2(-470.0, 440.0), 2.6, 0.7, Color("#4fc0b8")]]
	for lamp: Vector2 in [Vector2(-1010, 220), Vector2(-300, 200), Vector2(500, 250), Vector2(940, 250),
			Vector2(1450, 250), Vector2(640, 480), Vector2(160, 520)]:
		spots.append([lamp, 2.8, 2.3, WARM])
	return spots


func _moonbeams() -> Array[Array]:
	return [[Vector2(-830.0, -210.0), 130.0, 374.0], [Vector2(-480.0, -260.0), 150.0, 410.0], [Vector2(320.0, -170.0), 110.0, 374.0],
			[Vector2(720.0, -170.0), 140.0, 374.0], [Vector2(1270.0, -170.0), 130.0, 400.0]]


func _mists() -> Array[Rect2]:
	return [Rect2(-880.0, 330.0, 820.0, 90.0), Rect2(16.0, 580.0, 1000.0, 110.0)]


func _draw_room() -> void:
	_draw_spout(Vector2(-800.0, 344.0), 16.0, 410.0)
	_draw_spout(Vector2(-180.0, 344.0), 16.0, 410.0)
	_draw_drips(-200.0, [Vector2(-1120, 374), Vector2(-560, 410), Vector2(470, 374), Vector2(700, 374)])
