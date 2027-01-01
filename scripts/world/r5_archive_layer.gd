@tool
extends "res://scripts/world/castle_depths.gd"
## R5: the stair down from the market, and the archive's lower stacks. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/archive.png")
const BACKDROP_RELIEF := preload("res://sprite/rooms/archive_n.png")
const BODY := preload("res://sprite/rooms/archive_body.png")
const BODY_RELIEF := preload("res://sprite/rooms/archive_body_n.png")
const CAP := preload("res://sprite/rooms/archive_cap.png")
const LANTERN := preload("res://sprite/rooms/lantern_lit.png")
const ALCOVE := preload("res://sprite/props/alcove.png")
const VAULT := preload("res://sprite/props/vault.png")
const COUNTERWEIGHT := preload("res://sprite/props/counterweight.png")

## Its platforms carry the collision; this draws the stone and timber over them.
@export var geometry: Node2D


func _wall() -> Array:
	return [BACKDROP, BACKDROP_RELIEF, Rect2(-1120.0, -400.0, 3640.0, 1260.0)]


func _masonry() -> Array[Texture2D]:
	return [BODY, BODY_RELIEF, CAP]


func _ledge_tint() -> Color:
	return Color(0.94, 1.04, 0.98)


func _platforms() -> Array[Node]:
	return geometry.get_children().filter(func(child: Node) -> bool: return child.name not in [&"ArchiveRamp", &"VaultStack"])


## The Bell's niche and the vault's, set back in the wall.
func _dressing() -> Array[Array]:
	return [[ALCOVE, Vector2(832, 462)], [VAULT, Vector2(2116, 398)]]


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(1472.0, 625.0), 3.2, 1.0, Color("#79d4cb")]]
	for lamp: Vector2 in [Vector2(-936, -90), Vector2(-610, -10), Vector2(-250, 130), Vector2(250, 110), Vector2(607, 182),
			Vector2(1060, 182), Vector2(1938, 208), Vector2(2276, 190), Vector2(832, 200), Vector2(2036, 300), Vector2(2196, 300)]:
		spots.append([lamp, 2.8, 2.3, WARM])
	return spots


func _moonbeams() -> Array[Array]:
	return [[Vector2(-790.0, -290.0), 104.0, 66.0], [Vector2(-430.0, -260.0), 130.0, 146.0], [Vector2(-110.0, -160.0), 100.0, 300.0],
			[Vector2(400.0, -200.0), 110.0, 366.0], [Vector2(1190.0, -240.0), 118.0, 462.0], [Vector2(2140.0, -330.0), 150.0, 398.0]]


func _mists() -> Array[Rect2]:
	return [Rect2(-110.0, 276.0, 610.0, 110.0), Rect2(600.0, 370.0, 580.0, 110.0)]


func _draw_room() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var ramp := geometry.get_node(^"ArchiveRamp") as Node2D
	var slope := ramp.get_node(^"Stone") as Polygon2D
	draw_set_transform(ramp.position)
	var courses := PackedVector2Array()
	var from: Vector2 = slope.polygon[0]
	var to: Vector2 = slope.polygon[1]
	# It laps over the edges of the floors it joins, so the three read as one piece of rock.
	var fill := PackedVector2Array([from + Vector2(-8.0, 8.0), from, to, to + Vector2(0.0, 18.0), Vector2(from.x - 8.0, to.y + 18.0)])
	for corner in fill:
		courses.append((corner + ramp.position) / (BODY.get_size() * PIXEL))
	draw_colored_polygon(fill, Color.WHITE, courses, BODY)
	# The lit lip, in whole art pixels like the caps on the level stone.
	for step in int((to.x - from.x) / PIXEL):
		var at := from.lerp(to, step * PIXEL / (to.x - from.x)).snappedf(PIXEL)
		_box(at.x, at.y, 2.0, 4.0, Color("#bedcc8"))
		_box(at.x, at.y + 4.0, 2.0, 4.0, Color("#7d9688"))
	draw_set_transform(Vector2.ZERO)
	# The counterweight hangs from the roof into the pool.
	for x: float in [1408.0, 1536.0]:
		Deck.hang(self, x, -240.0, 236.0)
	draw_texture_rect(COUNTERWEIGHT, Rect2(Vector2(1392.0, 232.0), COUNTERWEIGHT.get_size() * PIXEL), false)
	for lamp: Vector2 in [Vector2(832, 196), Vector2(2036, 296), Vector2(2196, 296)]:
		Deck.hang(self, lamp.x, lamp.y - 62.0, lamp.y - 14.0)
		draw_texture_rect(LANTERN, Rect2(lamp - Vector2(9.0, 18.0), LANTERN.get_size() * PIXEL), false)
	_draw_drips(-250.0, [Vector2(-760, 66), Vector2(-330, 226), Vector2(760, 462), Vector2(1100, 462)])
