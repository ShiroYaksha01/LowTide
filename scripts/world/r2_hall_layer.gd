@tool
extends "res://scripts/world/castle_depths.gd"
## R2: the Ferry Hall, the castle's indoor boat dock. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/ferry.png")
const BACKDROP_RELIEF := preload("res://sprite/rooms/ferry_n.png")
const BODY := preload("res://sprite/rooms/ferry_body.png")
const BODY_RELIEF := preload("res://sprite/rooms/ferry_body_n.png")
const CAP := preload("res://sprite/rooms/ferry_cap.png")
const LANTERN := preload("res://sprite/rooms/lantern_lit.png")
const BARREL := preload("res://sprite/props/barrel.png")
const CRATE := preload("res://sprite/props/crate_plain.png")
const SMALL_CRATE := preload("res://sprite/props/crate_small.png")
const NET := preload("res://sprite/props/net_rack.png")
const COIL := preload("res://sprite/props/coil.png")
const BOLLARD := preload("res://sprite/props/bollard.png")
const RAIL := preload("res://sprite/props/rail.png")
const BOOTH := preload("res://sprite/props/booth.png")
const AWNING := preload("res://sprite/props/awning.png")
const BEAM_PIECE := preload("res://sprite/props/beam.png")
const SHINGLES := preload("res://sprite/props/shingles.png")
## The slip under the ferry dock.
const SLIP := Rect2(958.0, 700.0, 496.0, 150.0)

## Its platforms carry the collision; this draws the stone over them.
@export var geometry: Node2D
## The moored ferry, which rides the swell.
@export var boat: Node2D

## The last bob applied to the boat. Kept so the swell can be added to whatever height the
## room's own tide code last gave the boat, instead of to a rest position cached at startup
## which went stale the moment the tide moved.
var _boat_bob := 0.0
var _slip: Polygon2D


func _ready() -> void:
	super._ready()
	if layer == Layer.ROOM:
		_slip = _add_water(Rect2(SLIP.position.x, 735.0, SLIP.size.x, 115.0))
		_dress_dock()


func _process(delta: float) -> void:
	super._process(delta)
	if boat and not Engine.is_editor_hint():
		var base := boat.position.y - _boat_bob
		_boat_bob = snappedf(sin(_time * 1.6) * 3.0, 1.0)
		boat.position.y = base + _boat_bob
	if _slip and not Engine.is_editor_hint():
		_slip.position.y = _surface_y()


func _wall() -> Array:
	return [BACKDROP, BACKDROP_RELIEF, Rect2(-1680.0, -520.0, 3340.0, 1460.0)]


func _masonry() -> Array[Texture2D]:
	return [BODY, BODY_RELIEF, CAP]


func _ledge_tint() -> Color:
	return Color(0.94, 0.98, 1.1)


## The booth's awning and roof are part of its own sprite set.
func _platforms() -> Array[Node]:
	return geometry.get_children().filter(func(child: Node) -> bool: return not (child.is_in_group(&"booth") or child.is_in_group(&"gantry")) and child.name != &"DockFloor")


func _rock() -> Array[Rect2]:
	return [Rect2(SLIP.position.x, SLIP.end.y, SLIP.size.x, 90.0)]


func _dressing() -> Array[Array]:
	return [[BARREL, Vector2(-1296, 700)], [NET, Vector2(-1186, 700)], [BARREL, Vector2(-40, 700)],
			[CRATE, Vector2(20, 700)], [CRATE, Vector2(786, 700)], [SMALL_CRATE, Vector2(780, 636)], [BARREL, Vector2(842, 700)]]


func _light_spots() -> Array[Array]:
	var spots: Array[Array] = [[Vector2(1300.0, 600.0), 2.0, 0.8, Color("#58e0d0")]]
	for lamp: Vector2 in [Vector2(-1390, 540), Vector2(-1010, 540), Vector2(-590, 500), Vector2(-10, 560),
			Vector2(480, 560), Vector2(940, 400), Vector2(1200, 400), Vector2(1262, -140), Vector2(720, 400),
			Vector2(720, 60), Vector2(1160, 60)]:
		spots.append([lamp, 2.8, 2.3, WARM])
	return spots


func _moonbeams() -> Array[Array]:
	return [[Vector2(-1190.0, 40.0), 150.0, 700.0], [Vector2(-800.0, -120.0), 190.0, 730.0], [Vector2(-380.0, 40.0), 150.0, 700.0],
			[Vector2(184.0, 40.0), 130.0, 304.0], [Vector2(610.0, -190.0), 84.0, 262.0], [Vector2(830.0, -190.0), 84.0, 262.0],
			[Vector2(1050.0, -190.0), 84.0, 262.0], [Vector2(1070.0, 340.0), 92.0, 700.0]]


func _mists() -> Array[Rect2]:
	return [Rect2(-1660.0, 610.0, 3300.0, 130.0)]


func _draw_room() -> void:
	_draw_drips(-300.0, [Vector2(-1260, 700), Vector2(-640, 735), Vector2(600, 700), Vector2(900, 700)])
	_draw_lantern(Vector2(1280.0, 278.0))
	_draw_gantry_chains()


## Where the channel's surface is right now, in room coordinates. The room's own Water node
## carries it, and its tide code moves that.
func _surface_y() -> float:
	var water := get_parent().get_node(^"Water") as Node2D
	return water.position.y


## The dock stands in front of the ferry moored behind it, so it is drawn nearer than the boat.
func _dress_dock() -> void:
	var dock := Deck.new()
	dock.area = footprint(geometry.get_node(^"DockFloor"))
	dock.support = Deck.Support.POSTS
	dock.reach = SLIP.end.y
	dock.z_as_relative = false
	dock.z_index = -2
	add_child(dock)
	for x: float in [1010.0, 1330.0]:
		_front(RAIL, Vector2(x, 700.0))
	_front(BOLLARD, Vector2(1080.0, 700.0))
	_front(COIL, Vector2(930.0, 700.0))
	# The booth, with the ledges you climb it by.
	_front(BOOTH, Vector2(306.0, 700.0)).modulate = Color(0.66, 0.66, 0.74)
	# The crane gantry carries the hoists, and is a way across for whoever looks up.
	for part: Array in [[^"Awning", AWNING], [^"BoothRoof", SHINGLES], [^"GantryWest", BEAM_PIECE], [^"GantryEast", BEAM_PIECE]]:
		var ledge := footprint(geometry.get_node(part[0]))
		var strip := Sprite2D.new()
		strip.texture = part[1]
		strip.centered = false
		strip.region_enabled = true
		strip.region_rect = Rect2(Vector2.ZERO, Vector2(ledge.size.x / PIXEL, part[1].get_height()))
		strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		strip.scale = Vector2.ONE * PIXEL
		strip.position = ledge.position
		strip.z_as_relative = false
		strip.z_index = -2
		add_child(strip)


func _front(art: Texture2D, foot: Vector2) -> Sprite2D:
	var sprite := _add_sprite(art, foot, Color(0.86, 0.86, 0.92))
	sprite.show_behind_parent = false
	sprite.z_as_relative = false
	sprite.z_index = -3
	return sprite


func _draw_gantry_chains() -> void:
	for name_: NodePath in [^"GantryWest", ^"GantryEast"]:
		var beam := footprint(geometry.get_node(name_))
		for x: float in [beam.position.x + 22.0, beam.end.x - 22.0]:
			Deck.hang(self, x, -440.0, beam.position.y + 2.0)


func _draw_lantern(at: Vector2) -> void:
	var swing := snappedf(sin(_time * 1.3 + at.x) * 4.0, PIXEL)
	Deck.hang(self, at.x, at.y, at.y + 34.0)
	draw_texture_rect(LANTERN, Rect2(at + Vector2(swing - 9.0, 30.0), LANTERN.get_size() * PIXEL), false)
