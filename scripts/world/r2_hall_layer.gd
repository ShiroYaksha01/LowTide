@tool
extends "res://scripts/world/castle_depths.gd"
## R2: the Ferry Hall, the castle's indoor boat dock. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/ferry.png")
const BODY := preload("res://sprite/rooms/ferry_body.png")
const CAP := preload("res://sprite/rooms/ferry_cap.png")
const PLANKS := preload("res://sprite/rooms/plank.png")
const WATER := preload("res://sprite/rooms/water.png")
const LANTERN := preload("res://sprite/rooms/lantern_lit.png")

## Its platforms carry the collision; this draws the stone over them.
@export var geometry: Node2D
## Optional moored boat that rides the swell.
@export var boat: Node2D

## The last bob applied to the boat. Kept so the swell can be added to whatever height the
## room's own tide code last gave the boat, instead of to a rest position cached at startup
## which went stale the moment the tide moved.
var _boat_bob := 0.0


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint() and layer == Layer.ROOM:
		# The backdrop's own window shows the lighthouse.
		(get_parent().get_node(^"ViewpointOpening") as CanvasItem).hide()


func _process(delta: float) -> void:
	super._process(delta)
	if boat and not Engine.is_editor_hint():
		var base := boat.position.y - _boat_bob
		_boat_bob = snappedf(sin(_time * 1.6) * 3.0, 1.0)
		boat.position.y = base + _boat_bob


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(184.0, 190.0), 2.6, 0.6, Color("#9fd4dc")],
			[Vector2(830.0, 120.0), 3.0, 0.7, Color("#9fd4dc")], [Vector2(1360.0, 640.0), 1.5, 0.8, Color("#58e0d0")]]
	for lamp: Vector2 in [Vector2(460, 560), Vector2(940, 330), Vector2(1180, 330),
			Vector2(1470, -120), Vector2(720, 560)]:
		spots.append([lamp, 1.5, 0.7, WARM])
	return spots


func _draw_room() -> void:
	draw_texture_rect(BACKDROP, Rect2(-200.0, -480.0, 1860.0, 1310.0), false)
	_draw_water()
	for child in geometry.get_children():
		if child is StaticBody2D:
			var area := Rect2(child.position, child.block_size)
			if child.name == &"DockFloor":
				_draw_dock(area)
			else:
				_draw_stone(area, BODY, CAP)
	_draw_lantern(Vector2(1280.0, 278.0))
	_draw_motes()


## The flooded channel the ferry crosses.
func _draw_water() -> void:
	var drift := floorf(fposmod(_time * 8.0, 64.0)) * PIXEL
	# The surface is read from the room's own Water node, which its tide code moves between
	# 750 at Low and 720 at High. Drawing at a fixed 750 left the painted surface behind the
	# real one for the whole of High Tide. The bed stays put, so the channel just gets deeper.
	var surface := _surface_y()
	_tile(WATER, Rect2(-328.0 - drift, surface, 2176.0, 850.0 - surface))


## Where the channel's surface is right now, in room coordinates.
func _surface_y() -> float:
	var water := get_parent().get_node(^"Water") as Node2D
	return water.position.y


## A timber jetty on posts, with a broken rail.
func _draw_dock(area: Rect2) -> void:
	_tile(PLANKS, area)
	for x: float in [976.0, 1090.0, 1202.0, 1314.0, 1417.0]:
		_box(x, area.end.y, 14.0, 60.0, Color("#2a1e1a"))
	for post in 8:
		var x := 990.0 + post * 48.0
		if post != 3:
			_box(x, area.position.y - 46.0, 4.0, 46.0, IRON)


func _draw_lantern(at: Vector2) -> void:
	var tip := at + Vector2(snappedf(sin(_time * 1.3 + at.x) * 5.0, PIXEL), 34.0)
	draw_line(at, tip, IRON, 2.0)
	draw_texture_rect(LANTERN, Rect2(tip - Vector2(9.0, 4.0), LANTERN.get_size() * PIXEL), false)
