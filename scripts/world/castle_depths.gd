@tool
extends Node2D
## The shared look of Tidewatch castle's rooms: deep layers, stone ledges and lantern light.
## Each room extends this and draws its own ROOM layer. Decoration only.

## FAR, MID and FRONT draw nothing: each room's pixel backdrop replaces them.
enum Layer { FAR, MID, ROOM, FRONT, DUMMY }

## One art pixel of sprite/rooms/ in world units (tools/make_room_art.py).
const PIXEL := 2.0

const WARM := Color("#ffc46b")
const SHADOW := Color("#0c0d18")
const IRON := Color("#3c4d58")

@export var layer: Layer = Layer.ROOM:
	set(value):
		layer = value
		queue_redraw()
## Set on the ROOM layer only: it darkens the room and lights it, starting with the lantern.
@export var player: Node2D
## Where the FRONT layer's black shapes hang from and rise from.
@export var front_top := -700.0
@export var front_bottom := 760.0

var _time := 0.0
var _frame := -1


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint() and player != null:
		_light_room()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	var frame := int(_time * 12.0)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	match layer:
		Layer.ROOM:
			# Shadow beyond the backdrop, for windows wider or taller than the room.
			_box(-2000.0, -2000.0, 6000.0, 4500.0, SHADOW)
			_draw_room()
		Layer.DUMMY:
			_draw_dummy()


## Each room draws its own stonework and props.
func _draw_room() -> void:
	push_error("%s must override _draw_room()" % name)


## [position, size, energy, color] for every light besides the player's lantern.
func _light_spots() -> Array[Array]:
	return []


func _draw_dummy() -> void:
	pass


func _light_room() -> void:
	var dark := CanvasModulate.new()
	dark.color = Color(0.62, 0.66, 0.8)
	add_child(dark)
	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = falloff
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 256
	glow.height = 256
	player.add_child(_light(glow, Vector2(14.0, -34.0), 3.0, 0.9, WARM))
	for spot in _light_spots():
		add_child(_light(glow, spot[0], spot[1], spot[2], spot[3]))


func _light(glow: Texture2D, at: Vector2, size: float, energy: float, color: Color) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = glow
	light.position = at
	light.texture_scale = size
	light.energy = energy
	light.color = color
	return light


func _box(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


## Repeats a tile across an area at pixel scale, cutting the last row and column to fit.
func _tile(tile: Texture2D, area: Rect2) -> void:
	var step := tile.get_size() * PIXEL
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			var size := Vector2(minf(step.x, area.end.x - x), minf(step.y, area.end.y - y))
			draw_texture_rect_region(tile, Rect2(Vector2(x, y), size), Rect2(Vector2.ZERO, size / PIXEL))
			x += step.x
		y += step.y


## Below this a block is a ledge you stand on; above it, a wall or a floor mass.
const LEDGE_MAX := 48.0
## How far a ledge's masonry hangs below its collision. Collision does not move:
## 43 of the game's 56 blocks are under 40 units tall, and a 9-unit box drawn at
## 9 units is a painted line, not a shelf. The apron is what makes it built.
const LEDGE_APRON := 18.0
## The corbel brackets at a ledge's ends, so it finishes instead of being cut off.
const CORBEL_WIDTH := 10.0
const CORBEL_DROP := 8.0
const UNDERSIDE := Color("#090a12")
const LIT_EDGE := Color(1.0, 1.0, 1.0, 0.16)


## A block of castle stone. Its lit top edge marks where feet can go; walls get none.
func _draw_stone(area: Rect2, body: Texture2D, cap: Texture2D) -> void:
	if area.size.y > LEDGE_MAX:
		_draw_mass(area, body, cap)
	else:
		_draw_ledge(area, body, cap)


## A wall or a floor: tiled stone, a lit cap only where it can be walked on, and a
## dark line under its bottom edge so it parts from whatever is behind it.
func _draw_mass(area: Rect2, body: Texture2D, cap: Texture2D) -> void:
	_tile(body, area)
	if area.size.y < 700.0:
		_tile(cap, Rect2(area.position, Vector2(area.size.x, minf(cap.get_height() * PIXEL, area.size.y))))
	_box(area.position.x, area.end.y - 3.0, area.size.x, 3.0, UNDERSIDE)


## A shelf of masonry. The collision box is only its top; the stone carries on below
## it as an apron with a bracket at each end, which is what a thin ledge needs to
## read as something built into the wall rather than a bar floating in the air.
func _draw_ledge(area: Rect2, body: Texture2D, cap: Texture2D) -> void:
	var apron := Rect2(area.position, Vector2(area.size.x, area.size.y + LEDGE_APRON))
	# Brick courses start from the block's own left edge, so neighbouring ledges
	# do not line up their seams and read as one long bar.
	_tile(body, apron)
	_tile(cap, Rect2(area.position, Vector2(area.size.x, minf(cap.get_height() * PIXEL, area.size.y))))
	_box(area.position.x, area.position.y, area.size.x, 2.0, LIT_EDGE)
	for side in 2:
		var x: float = area.position.x if side == 0 else area.end.x - CORBEL_WIDTH
		var corbel := Rect2(Vector2(x, apron.end.y - 2.0), Vector2(CORBEL_WIDTH, CORBEL_DROP))
		_tile(body, corbel)
		_box(corbel.position.x, corbel.end.y - 2.0, corbel.size.x, 2.0, UNDERSIDE)
	_box(apron.position.x, apron.end.y - 3.0, apron.size.x, 3.0, UNDERSIDE)


func _draw_motes() -> void:
	for index in 60:
		var x := fposmod(index * 331.0, 2400.0) + sin(_time * 0.5 + index) * 22.0
		var y := -450.0 + fposmod(index * 97.0 - _time * 10.0, 900.0)
		var glow := 0.15 + 0.35 * absf(sin(_time * 1.4 + index * 1.7))
		draw_circle(Vector2(x, y), 2.0, Color(0.75, 0.92, 0.9, glow))
