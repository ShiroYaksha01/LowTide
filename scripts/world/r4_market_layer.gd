@tool
extends "res://scripts/world/castle_depths.gd"
## R4: the smugglers' quay, the drowned market, and the toll hall at its far end. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/market.png")
const BACKDROP_RELIEF := preload("res://sprite/rooms/market_n.png")
const BODY := preload("res://sprite/rooms/market_body.png")
const BODY_RELIEF := preload("res://sprite/rooms/market_body_n.png")
const CAP := preload("res://sprite/rooms/market_cap.png")
const BARREL := preload("res://sprite/props/barrel.png")
const CRATE := preload("res://sprite/props/crate_plain.png")
const SMALL_CRATE := preload("res://sprite/props/crate_small.png")
const NET := preload("res://sprite/props/net_rack.png")
const COIL := preload("res://sprite/props/coil.png")
const BOLLARD := preload("res://sprite/props/bollard.png")
const STAIR := preload("res://sprite/props/stair.png")
const GATE := preload("res://sprite/props/booth_gate.png")
const POST := preload("res://sprite/props/post.png")
const TOWER := preload("res://sprite/props/tower_post.png")
const BEAM_PIECE := preload("res://sprite/props/beam.png")
const PULLEY := preload("res://sprite/props/pulley.png")
## The slip the ferry lies in, cut into the quay under a timber dock.
const SLIP := Rect2(816.0, 405.0, 270.0, 165.0)
## The cargo lift's tower.
const LIFT_POSTS: Array[float] = [2488.0, 2712.0]
const LIFT_TOP := -44.0

## Its platforms carry the collision; this draws the stone and timber over them.
@export var geometry: Node2D


func _ready() -> void:
	super._ready()
	if layer == Layer.ROOM:
		_add_water(Rect2(SLIP.position.x, 440.0, SLIP.size.x, SLIP.end.y - 440.0))
		var dock := Deck.new()
		dock.area = Rect2(SLIP.position, Vector2(SLIP.size.x, 20.0))
		dock.support = Deck.Support.POSTS
		dock.reach = SLIP.end.y
		dock.z_as_relative = false
		dock.z_index = -2
		add_child(dock)


func _wall() -> Array:
	return [BACKDROP, BACKDROP_RELIEF, Rect2(-1080.0, -420.0, 6060.0, 1120.0)]


func _masonry() -> Array[Texture2D]:
	return [BODY, BODY_RELIEF, CAP]


func _ledge_tint() -> Color:
	return Color(1.08, 0.97, 1.08)


## The quay is drawn in _rock, with its slip cut out. What opens or carries people is in _draw_room.
func _platforms() -> Array[Node]:
	return geometry.get_children().filter(func(child: Node) -> bool:
		return child.name not in [&"AuctionStairs", &"CashierGate", &"LowerWalkway", &"LiftWall"])


func _rock() -> Array[Rect2]:
	return [Rect2(16.0, 405.0, SLIP.position.x - 16.0, 235.0), Rect2(SLIP.end.x, 405.0, 4780.0 - SLIP.end.x, 235.0),
			Rect2(SLIP.position.x, SLIP.end.y, SLIP.size.x, 70.0)]


## The legs of the raised tide basin.
func _pillars() -> Array[Rect2]:
	return [Rect2(1146.0, 270.0, 44.0, 135.0), Rect2(1356.0, 270.0, 44.0, 135.0), Rect2(1566.0, 270.0, 44.0, 135.0)]


func _dressing() -> Array[Array]:
	return [[BARREL, Vector2(-640, 405)], [BARREL, Vector2(-600, 405)], [NET, Vector2(270, 405)], [COIL, Vector2(-486, 405)],
			[CRATE, Vector2(430, 405)], [SMALL_CRATE, Vector2(424, 341)], [BOLLARD, Vector2(1112, 405)],
			[BARREL, Vector2(1800, 405)], [CRATE, Vector2(2782, 405)], [CRATE, Vector2(2852, 405)], [SMALL_CRATE, Vector2(2816, 341)],
			[NET, Vector2(2960, 405)],
			[COIL, Vector2(3462, 405)], [BARREL, Vector2(4690, 405)], [CRATE, Vector2(4742, 405)], [SMALL_CRATE, Vector2(4746, 341)]]


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = []
	for lamp: Vector2 in [Vector2(-870, 170), Vector2(-490, 170), Vector2(-60, 170), Vector2(150, 200), Vector2(560, 160),
			Vector2(1090, 300), Vector2(1660, 200), Vector2(1900, 200), Vector2(2380, 0), Vector2(3060, 170),
			Vector2(3370, 310), Vector2(3590, 150), Vector2(3930, 150), Vector2(4270, 150), Vector2(4610, 150)]:
		spots.append([lamp, 2.8, 2.3, WARM])
	return spots


func _moonbeams() -> Array[Array]:
	return [[Vector2(-690.0, -150.0), 130.0, 405.0], [Vector2(-275.0, -240.0), 150.0, 435.0], [Vector2(350.0, -170.0), 140.0, 405.0],
			[Vector2(1330.0, -300.0), 170.0, 30.0], [Vector2(2120.0, -260.0), 168.0, 405.0], [Vector2(2820.0, -240.0), 180.0, 405.0],
			[Vector2(3760.0, -300.0), 110.0, 405.0], [Vector2(4100.0, -300.0), 110.0, 405.0], [Vector2(4440.0, -300.0), 110.0, 405.0]]


func _mists() -> Array[Rect2]:
	return [Rect2(-1060.0, 330.0, 6020.0, 110.0)]


func _draw_room() -> void:
	_draw_lift_tower()
	_draw_stairs(geometry.get_node(^"AuctionStairs"))
	var gate := geometry.get_node(^"CashierGate") as Node2D
	# The room script hides the gate when it opens.
	if gate.visible:
		draw_texture_rect(GATE, Rect2(gate.position - Vector2(4.0, 0.0), GATE.get_size() * PIXEL), false)


## Treads laid along the walkable slope, one art tile each.
func _draw_stairs(ramp: Node2D) -> void:
	var edge: PackedVector2Array = (ramp.get_node(^"Slope") as CollisionPolygon2D).polygon
	var from: Vector2 = ramp.position + edge[0]
	var to: Vector2 = ramp.position + edge[1]
	var tread := STAIR.get_size() * PIXEL
	var count := int((to.x - from.x) / tread.x)
	# A trestle carries it: posts to the floor under every other tread.
	for step in range(1, count, 2):
		var x := snappedf(lerpf(from.x, to.x, (step + 0.5) / count), PIXEL)
		var y := lerpf(from.y, to.y, (step + 0.5) / count) + 10.0
		while y < ramp.position.y:
			var tall := minf(POST.get_height() * PIXEL, ramp.position.y - y)
			draw_texture_rect_region(POST, Rect2(x - POST.get_width(), y, POST.get_width() * PIXEL, tall),
					Rect2(0.0, 0.0, POST.get_width(), tall / PIXEL), DRESSING)
			y += tall
	for step in count:
		var at := from.lerp(to, (step + 0.5) / count)
		var corner := Vector2(at.x - tread.x * 0.5, at.y - 6.0).snappedf(PIXEL)
		var shown := minf(tread.y, ramp.position.y - corner.y)
		draw_texture_rect_region(STAIR, Rect2(corner, Vector2(tread.x, shown)), Rect2(0.0, 0.0, STAIR.get_width(), shown / PIXEL))


func _draw_lift_tower() -> void:
	var post := TOWER.get_size() * PIXEL
	for x in LIFT_POSTS:
		var y := LIFT_TOP
		while y < 405.0:
			var tall := minf(post.y, 405.0 - y)
			draw_texture_rect_region(TOWER, Rect2(x - 4.0, y, post.x, tall), Rect2(0.0, 0.0, TOWER.get_width(), tall / PIXEL))
			y += tall
	var x := LIFT_POSTS[0] - 40.0
	var last := LIFT_POSTS[1] + 56.0
	while x < last:
		var width := minf(BEAM_PIECE.get_width() * PIXEL, last - x)
		draw_texture_rect_region(BEAM_PIECE, Rect2(x, LIFT_TOP, width, BEAM_PIECE.get_height() * PIXEL),
				Rect2(0.0, 0.0, width / PIXEL, BEAM_PIECE.get_height()))
		x += width
	for wheel: float in [2520.0, 2680.0]:
		draw_texture_rect(PULLEY, Rect2(Vector2(wheel - PULLEY.get_width(), LIFT_TOP + 20.0), PULLEY.get_size() * PIXEL), false)
