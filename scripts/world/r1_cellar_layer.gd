@tool
extends "res://scripts/world/castle_depths.gd"
## R1: the cells, the flooded undercroft and the water gate. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/cellar.png")
const BACKDROP_RELIEF := preload("res://sprite/rooms/cellar_n.png")
const BODY := preload("res://sprite/rooms/cellar_body.png")
const BODY_RELIEF := preload("res://sprite/rooms/cellar_body_n.png")
const CAP := preload("res://sprite/rooms/cellar_cap.png")
const BARREL := preload("res://sprite/props/barrel.png")
const CRATE := preload("res://sprite/props/crate_small.png")
const GRATE := preload("res://sprite/props/grate.png")
const SHAFT := Rect2(880.0, 460.0, 200.0, 240.0)

## The room's collision body. The stone is drawn exactly over its rectangles.
@export var terrain: StaticBody2D


func _ready() -> void:
	super._ready()
	if layer == Layer.ROOM:
		_add_shaft()


func _wall() -> Array:
	return [BACKDROP, BACKDROP_RELIEF, Rect2(-1840.0, -600.0, 4440.0, 1540.0)]


func _masonry() -> Array[Texture2D]:
	return [BODY, BODY_RELIEF, CAP]


func _ledge_tint() -> Color:
	return Color(0.94, 1.02, 1.0)


func _platforms() -> Array[Node]:
	return terrain.get_children()


## The drowned columns that the low steps are the tops of.
func _pillars() -> Array[Rect2]:
	var columns: Array[Rect2] = []
	for step: String in ["StepWestLow", "StepEastLow"]:
		var top := footprint(terrain.get_node(step))
		columns.append(Rect2(top.position.x + 24.0, top.end.y, top.size.x - 48.0, 790.0 - top.end.y))
	return columns


func _dressing() -> Array[Array]:
	return [[BARREL, Vector2(-238, 460)], [BARREL, Vector2(-198, 460)], [CRATE, Vector2(-60, 460)],
			[BARREL, Vector2(1934, 460)], [CRATE, Vector2(1982, 460)], [BARREL, Vector2(2330, 460)]]


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(980.0, 620.0), 1.7, 1.1, Color("#58e0d0")],
			[Vector2(-740.0, 640.0), 3.0, 0.8, Color("#4fc0b8")]]
	for lamp: Vector2 in [Vector2(-1540, 300), Vector2(-1100, 260), Vector2(-390, 300), Vector2(540, 300),
			Vector2(1180, 300), Vector2(1620, 300), Vector2(2040, -250), Vector2(2260, -250)]:
		spots.append([lamp, 2.8, 2.3, WARM])
	return spots


func _moonbeams() -> Array[Array]:
	return [[Vector2(-900.0, -330.0), 136.0, 640.0], [Vector2(-560.0, -330.0), 136.0, 640.0], [Vector2(300.0, -60.0), 190.0, 460.0],
			[Vector2(520.0, -330.0), 84.0, -30.0], [Vector2(1560.0, -420.0), 104.0, -55.0], [Vector2(1790.0, -20.0), 110.0, 460.0]]


func _mists() -> Array[Rect2]:
	return [Rect2(-1120.0, 560.0, 700.0, 90.0), Rect2(-60.0, 350.0, 1100.0, 120.0), Rect2(1100.0, 370.0, 1300.0, 100.0)]


func _draw_room() -> void:
	_draw_spout(Vector2(-770.0, 560.0), 20.0, 640.0)
	_draw_drips(-300.0, [Vector2(-1360, 460), Vector2(-1000, 640), Vector2(-500, 640), Vector2(150, 460),
			Vector2(600, 460), Vector2(1610, 460)])
	for index in 9:
		var rise := fposmod(_time * 18.0 + index * 47.0, 180.0)
		_box(SHAFT.position.x + 20.0 + index * 20.0, snappedf(690.0 - rise, PIXEL), 4.0, 4.0, Color(0.55, 0.85, 0.85, 0.45))


## The flooded shaft under the grate: somewhere to come back to with the Diving Bell.
func _add_shaft() -> void:
	var well := Polygon2D.new()
	well.polygon = PackedVector2Array([SHAFT.position, Vector2(SHAFT.end.x, SHAFT.position.y), SHAFT.end, Vector2(SHAFT.position.x, SHAFT.end.y)])
	well.color = Color("#0b2230")
	_behind(well)
	_add_water(Rect2(SHAFT.position.x, 500.0, SHAFT.size.x, 200.0), 0)
	var grate := _add_sprite(GRATE, Vector2(SHAFT.get_center().x, SHAFT.position.y + GRATE.get_height() * PIXEL))
	grate.show_behind_parent = false
