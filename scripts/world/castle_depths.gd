@tool
extends Node2D
## The shared look of Tidewatch's rooms: a dungeon wall opened onto the harbour behind it, with
## lamps, moonlight and mist. Each room extends this with its own stone, lights and moving parts.
## Decoration only. The art comes from tools/make_room_art.py.

## FAR is the harbour, MID the undercroft in front of it.
enum Layer { FAR, MID, ROOM }

const RoomCamera := preload("res://scripts/world/room_camera.gd")
const StoneBlock := preload("res://scripts/world/stone_block.gd")
const HARBOUR := preload("res://sprite/rooms/harbour.png")
const UNDERCROFT := preload("res://sprite/rooms/undercroft.png")
const Deck := preload("res://scripts/world/deck.gd")
const Shade := preload("res://scripts/world/shade.gd")
const STONE_SHADER := preload("res://resources/shaders/dungeon_stone.gdshader")
const BEAM := preload("res://sprite/rooms/beam.png")
const SOFT := preload("res://sprite/rooms/soft.png")
const UNSHADED := preload("res://resources/fx_unshaded.tres")
const WATER_SHADER := preload("res://resources/shaders/dungeon_water.gdshader")
const MIST_SHADER := preload("res://resources/shaders/dungeon_mist.gdshader")
const RAYS_SHADER := preload("res://resources/shaders/god_rays.gdshader")
const VIGNETTE_SHADER := preload("res://resources/shaders/vignette.gdshader")

## One art pixel of sprite/rooms/ in world units.
const PIXEL := 2.0
const WARM := Color("#ffb45e")
const MOON := Color("#8fd0e6")
const SHADOW := Color("#04070d")
## What the room is left with where no light reaches: enough to feel the walls, not to read them.
const GLOOM := Color(0.05, 0.064, 0.105)
## The harbour by night. It is the moon's side of the room, so it stays the paler one.
const NIGHT := {Layer.FAR: Color(0.36, 0.4, 0.49), Layer.MID: Color(0.25, 0.285, 0.36)}
## How far a shaft of moonlight leans for its height.
const BEAM_LEAN := 0.42
## How bright the shafts get.
const RAY_STRENGTH := 0.5
## How dark the corners of the view get, and on which layer: over the room, under every display.
const VIGNETTE_STRENGTH := 0.5
const VIGNETTE_LAYER := 3
## The wall behind is held back in tone, and so is everything on it that cannot be touched.
const WALL_TONE := Color(0.5, 0.53, 0.64)
const DRESSING := Color(0.46, 0.48, 0.58)
## Below this height a stone platform is a shelf on corbels; above it, solid rock.
const SHELF_MAX := 26.0
## How far into the rock a face still matters. See dungeon_stone.gdshader.
const FACE_REACH := 140.0
const MOST_FACES := 40
## Backdrop and floors are cut to this width, so that no piece meets more lamps than Godot allows.
const PIECE := 512.0
## How much of the camera's movement each depth layer keeps up with.
const DEPTH: Dictionary[Layer, float] = {Layer.FAR: 0.24, Layer.MID: 0.52}
## The row of the harbour painting where the sea meets the sky.
const HORIZON := 470.0

@export var layer: Layer = Layer.ROOM:
	set(value):
		layer = value
		queue_redraw()
## Set on the ROOM layer only: it darkens the room and lights it, starting with the lantern.
@export var player: Node2D
## Where the sea's horizon stands in the room, seen from the height of its main floor.
@export var horizon := 300.0
## Colours the harbour for this room's hour.
@export var sky := Color.WHITE

var _time := 0.0
var _frame := -1
var _flames: Array[Node2D] = []
var _bright: Array[float] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if layer == Layer.ROOM:
		_build_room()
		if not Engine.is_editor_hint() and player != null:
			_light_room()
	elif DEPTH.has(layer):
		material = UNSHADED
		modulate = sky * NIGHT[layer]
		# The camera moves in physics, after the player.
		process_priority = 10


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if DEPTH.has(layer):
		_follow_camera()
		return
	for index in _flames.size():
		var beat := _time * 7.0 + index * 2.1
		var flicker := 0.93 + 0.07 * sin(beat) * sin(beat * 0.37) + 0.03 * sin(beat * 2.7)
		_flames[index].set(&"energy", _bright[index] * flicker)
	var frame := int(_time * 12.0)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	match layer:
		Layer.ROOM:
			_draw_room()
			_draw_motes()
		Layer.FAR:
			# The sky above the painting and the sea below it carry on in its own edge colours.
			_box(-6000.0, -3000.0, 14000.0, 3000.0 + 2.0, Color("#0a1322"))
			_box(-6000.0, HARBOUR.get_height() * PIXEL - 2.0, 14000.0, 3000.0, Color("#091a24"))
			_repeat(HARBOUR)
		Layer.MID:
			_box(-6000.0, -3000.0, 14000.0, 3000.0 + 2.0, Color("#080f1a"))
			_repeat(UNDERCROFT)


## Each room's moving parts, drawn over its stone.
func _draw_room() -> void:
	pass


## The backdrop, its normal map and where it hangs.
func _wall() -> Array:
	push_error("%s must override _wall()" % name)
	return []


## The room's stone: [body, its normal map, cap].
func _masonry() -> Array[Texture2D]:
	push_error("%s must override _masonry()" % name)
	return []


## Everything the room stands on: the children of its geometry, unless a room says otherwise.
## A child says how it is held up with its metadata: `hang` is the height of the eye its chains
## go to, `posts` the floor its piles stand on, `bracket` puts brass under it. Timber is in the
## group `timber`, a crate that brings its own sprite in `crate`.
func _platforms() -> Array[Node]:
	return []


## Rock with no collision of its own, such as the bed under a floor.
func _rock() -> Array[Rect2]:
	return []


## Stone that only holds something up.
func _pillars() -> Array[Rect2]:
	return []


## [sprite, where its foot stands] of the clutter along the walls. It is dimmed, and never
## placed where it could be taken for a step.
func _dressing() -> Array[Array]:
	return []


## [position, size, energy, color] for every light besides the player's lantern.
func _light_spots() -> Array[Array]:
	return []


## [apex, half width, floor] of every arch the moon shines through: its own numbers from
## tools/make_room_art.py, and the height of the floor its light lands on.
func _moonbeams() -> Array[Array]:
	return []


## Where mist lies.
func _mists() -> Array[Rect2]:
	return []


## Keeps a depth layer behind the camera. At the horizon's own height it is unmoved.
func _follow_camera() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var eye := camera.get_screen_center_position()
	var depth: float = DEPTH[layer]
	position = eye * (1.0 - depth)
	# Height gives less parallax than width, or tall rooms would run out of harbour.
	position.y = horizon - HORIZON * PIXEL + (eye.y - horizon) * (1.0 - depth) * 0.75


func _repeat(art: Texture2D) -> void:
	var size := art.get_size() * PIXEL
	for index in range(-2, 4):
		draw_texture_rect(art, Rect2(Vector2(index * size.x, 0.0), size), false)


func _build_room() -> void:
	var wall := _wall()
	var painted: Texture2D = wall[0]
	var hung: Rect2 = wall[2]
	var relief := _relief(painted, wall[1])
	var left := 0.0
	while left < hung.size.x:
		var top := 0.0
		while top < hung.size.y:
			var size := Vector2(minf(PIECE, hung.size.x - left), minf(PIECE, hung.size.y - top))
			var piece := Sprite2D.new()
			piece.texture = relief
			piece.centered = false
			piece.region_enabled = true
			piece.region_rect = Rect2(Vector2(left, top) / PIXEL, size / PIXEL)
			piece.scale = Vector2.ONE * PIXEL
			piece.position = hung.position + Vector2(left, top)
			piece.modulate = WALL_TONE
			_behind(piece)
			top += PIECE
		left += PIECE
	# Rock beyond the backdrop, so the harbour shows only through the arches.
	for rock: Rect2 in [Rect2(hung.position.x - 3000.0, hung.position.y - 3000.0, 3000.0, 7000.0),
			Rect2(hung.end.x, hung.position.y - 3000.0, 3000.0, 7000.0),
			Rect2(hung.position.x, hung.position.y - 3000.0, hung.size.x, 3000.0),
			Rect2(hung.position.x, hung.end.y, hung.size.x, 3000.0)]:
		var dark := Polygon2D.new()
		dark.polygon = PackedVector2Array([rock.position, Vector2(rock.end.x, rock.position.y),
				rock.end, Vector2(rock.position.x, rock.end.y)])
		dark.color = SHADOW
		_behind(dark)
	for beam in _moonbeams():
		_add_beam(_shaft(beam[0], beam[1], beam[2]))
	var stone := _masonry()
	var body := _relief(stone[0], stone[1])
	var rock := _rock()
	var decks: Array[Deck] = []
	for platform in _platforms():
		var area := footprint(platform)
		if platform.is_in_group(&"crate"):
			continue
		if platform.is_in_group(&"timber") or area.size.y <= SHELF_MAX and _is_one_way(platform):
			decks.append(_make_deck(platform, area))
		else:
			rock.append(area)
	var faces := _faces(rock)
	var shade := Shade.new()
	shade.faces = faces
	for deck in decks:
		shade.decks.append(deck.area)
	_behind(shade)
	for item in _dressing():
		_add_sprite(item[0], item[1], DRESSING)
	for pillar in _pillars():
		var column := StoneBlock.new()
		column.area = pillar
		column.body = body
		column.modulate = Color(0.55, 0.57, 0.66)
		_behind(column)
	for area in rock:
		_add_rock(area, body, faces)
	for face in faces:
		if face[2] == Vector2.UP:
			_add_cap(face[0], face[1], stone[2])
	for deck in decks:
		_behind(deck)
	for mist in _mists():
		_add_mist(mist)


## Where a platform is, in the room. R1's are shapes of one body; elsewhere each is its own.
static func footprint(platform: Node) -> Rect2:
	var shape := platform as CollisionShape2D
	if shape:
		var size := (shape.shape as RectangleShape2D).size
		return Rect2(shape.position - size * 0.5, size)
	return Rect2(platform.get(&"position"), platform.get(&"block_size"))


static func _is_one_way(platform: Node) -> bool:
	return platform.get(&"one_way_collision" if platform is CollisionShape2D else &"one_way")


func _make_deck(platform: Node, area: Rect2) -> Deck:
	var deck := Deck.new()
	deck.area = area
	deck.stone = not platform.is_in_group(&"timber")
	deck.tint = _ledge_tint()
	if platform.has_meta(&"hang"):
		deck.support = Deck.Support.CHAINS
		deck.reach = platform.get_meta(&"hang")
	elif platform.has_meta(&"posts"):
		deck.support = Deck.Support.POSTS
		deck.reach = platform.get_meta(&"posts")
	elif platform.has_meta(&"bracket"):
		deck.support = Deck.Support.BRACKET
	return deck


## The room's own stone, for shelves cut from it.
func _ledge_tint() -> Color:
	return Color.WHITE


## Every side of the rock that is open to the room, as [from, to, outward].
func _faces(rock: Array[Rect2]) -> Array[Array]:
	var faces: Array[Array] = []
	for area in rock:
		for out: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			var level := out.x == 0.0
			var at := area.position.y if out.y < 0.0 else area.end.y if out.y > 0.0 else area.position.x if out.x < 0.0 else area.end.x
			var beyond := at + (out.x + out.y) * 0.5
			var spans: Array[Vector2] = [Vector2(area.position.x, area.end.x) if level else Vector2(area.position.y, area.end.y)]
			for other in rock:
				var across := Vector2(other.position.y, other.end.y) if level else Vector2(other.position.x, other.end.x)
				if beyond <= across.x or beyond >= across.y:
					continue
				var hidden := Vector2(other.position.x, other.end.x) if level else Vector2(other.position.y, other.end.y)
				var left: Array[Vector2] = []
				for span in spans:
					if span.x < hidden.x:
						left.append(Vector2(span.x, minf(span.y, hidden.x)))
					if span.y > hidden.y:
						left.append(Vector2(maxf(span.x, hidden.y), span.y))
				spans = left
			for span in spans:
				if span.y - span.x < 1.0:
					continue
				var from := Vector2(span.x, at) if level else Vector2(at, span.x)
				var to := Vector2(span.y, at) if level else Vector2(at, span.y)
				# The order tells the shader which way the face looks.
				if out in [Vector2.UP, Vector2.RIGHT]:
					faces.append([from, to, out])
				else:
					faces.append([to, from, out])
	return faces


func _behind(item: CanvasItem) -> void:
	item.show_behind_parent = true
	add_child(item)


func _relief(painted: Texture2D, normal: Texture2D) -> CanvasTexture:
	var both := CanvasTexture.new()
	both.diffuse_texture = painted
	both.normal_texture = normal
	return both


## Long floors are laid in lengths; see PIECE.
func _add_rock(area: Rect2, body: Texture2D, faces: Array[Array]) -> void:
	var left := area.position.x
	while left < area.end.x:
		var top := area.position.y
		while top < area.end.y:
			var block := StoneBlock.new()
			block.area = Rect2(left, top, minf(PIECE, area.end.x - left), minf(PIECE, area.end.y - top))
			block.body = body
			block.material = _rock_material(block.area, faces)
			_behind(block)
			top += PIECE
		left += PIECE


func _rock_material(area: Rect2, faces: Array[Array]) -> ShaderMaterial:
	var close: PackedVector4Array = []
	var reach := area.grow(FACE_REACH)
	for face in faces:
		var from: Vector2 = face[0]
		var to: Vector2 = face[1]
		if reach.intersects(Rect2(from, Vector2.ZERO).expand(to).grow(0.5)):
			close.append(Vector4(from.x, from.y, to.x, to.y))
	assert(close.size() <= MOST_FACES, "Too many faces for one length of rock")
	var stone := ShaderMaterial.new()
	stone.shader = STONE_SHADER
	stone.set_shader_parameter(&"count", close.size())
	close.resize(MOST_FACES)
	stone.set_shader_parameter(&"faces", close)
	stone.set_shader_parameter(&"rim", _ledge_tint() * Color(0.8, 0.84, 0.84))
	return stone


## The worn, lit lip along the top of rock.
func _add_cap(from: Vector2, to: Vector2, cap: Texture2D) -> void:
	var left := from.x
	while left < to.x:
		var lip := StoneBlock.new()
		var width := minf(PIECE, to.x - left)
		# Moved rather than drawn there, so the cap's own rows start at the face.
		lip.position = Vector2(0.0, from.y)
		lip.area = Rect2(left, 0.0, width, cap.get_height() * PIXEL)
		lip.body = cap
		_behind(lip)
		left += PIECE


func _add_sprite(art: Texture2D, foot: Vector2, tone := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = art
	sprite.scale = Vector2.ONE * PIXEL
	sprite.centered = false
	sprite.offset = Vector2(-floorf(art.get_width() * 0.5), -art.get_height())
	sprite.position = foot
	sprite.modulate = tone
	_behind(sprite)
	return sprite


## The outline of the moonlight an arch lets in. It starts along the edge of the opening, over the
## top and a little way down the right side, and falls from there to the floor. The moon is far
## off, so its rays run side by side. The last two points are the right and left ends on the floor.
func _shaft(apex: Vector2, half: float, floor_y: float) -> PackedVector2Array:
	# The opening is painted with the wall's thickness inside it (Wall.arch in dungeon_paint.py).
	var depth := maxf(4.0, floorf(half / 14.0)) * PIXEL
	var top := apex.y + depth * 0.5
	var rise := half * 1.25
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for step in 25:
		var t := step / 24.0
		var reach := half * pow(sin(t * PI * 0.5), 0.8)
		if reach * 2.0 < depth * 1.5:
			continue
		left.append(Vector2(apex.x + depth - reach, top + rise * t))
		right.append(Vector2(apex.x - depth * 0.5 + reach, top + rise * t))
	# Below the ray that only just clears the left side, the light is already in the room.
	while _ray(left[-2]) < _ray(left[-1]):
		left.remove_at(left.size() - 1)
	left.reverse()
	var shaft := left + right
	shaft.append(right[-1] + Vector2(0.0, half * 0.5))
	shaft.append(Vector2(_ray(shaft[-1]) - floor_y * BEAM_LEAN, floor_y))
	shaft.append(Vector2(_ray(left[0]) - floor_y * BEAM_LEAN, floor_y))
	return shaft


## Which ray of moonlight a point is on: where that ray crosses height zero.
func _ray(at: Vector2) -> float:
	return at.x + at.y * BEAM_LEAN


## The moonlight itself, hanging in the damp air.
func _add_beam(shaft: PackedVector2Array) -> void:
	var floor_y := shaft[-1].y
	var first := _ray(shaft[-1])
	var width := shaft[-2].x - shaft[-1].x
	var top := floor_y
	for point in shaft:
		top = minf(top, point.y)
	var beam := Polygon2D.new()
	beam.polygon = shaft
	# One white pixel, stretched: a polygon without a texture has no UV for the shader.
	beam.texture = _white()
	# Across the rays, and down them.
	var uv: PackedVector2Array = []
	for point in shaft:
		uv.append(Vector2((_ray(point) - first) / width, (point.y - top) / (floor_y - top)))
	beam.uv = uv
	var rays := ShaderMaterial.new()
	rays.shader = RAYS_SHADER
	# The sheet itself leans, so the shader need not turn, shift or spread anything.
	rays.set_shader_parameter(&"angle", 0.0)
	rays.set_shader_parameter(&"position", 0.0)
	rays.set_shader_parameter(&"spread", 1.0)
	rays.set_shader_parameter(&"cutoff", 0.0)
	rays.set_shader_parameter(&"edge_fade", 0.2)
	rays.set_shader_parameter(&"falloff", 0.6)
	rays.set_shader_parameter(&"ray1_density", width / 57.0)
	rays.set_shader_parameter(&"ray2_density", width / 16.0)
	rays.set_shader_parameter(&"color", Color(MOON * sky, RAY_STRENGTH))
	# No two shafts alike.
	rays.set_shader_parameter(&"seed", fposmod(first * 0.137, 50.0))
	beam.material = rays
	_behind(beam)


func _white() -> ImageTexture:
	var pixel := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	pixel.fill(Color.WHITE)
	return ImageTexture.create_from_image(pixel)


## In front of the player, thin enough to see everything through.
func _add_mist(area: Rect2) -> void:
	var mist := Polygon2D.new()
	mist.polygon = PackedVector2Array([Vector2.ZERO, Vector2(area.size.x, 0.0), area.size, Vector2(0.0, area.size.y)])
	mist.position = area.position
	mist.z_as_relative = false
	mist.z_index = 4
	var haze := ShaderMaterial.new()
	haze.shader = MIST_SHADER
	haze.set_shader_parameter(&"extent", area.size)
	haze.set_shader_parameter(&"tint", Color(0.45, 0.66, 0.74) * sky)
	mist.material = haze
	add_child(mist)


## A sheet of mirroring water; its top edge is the surface. It lies over whatever stands in it.
func _add_water(area: Rect2, order := 2) -> Polygon2D:
	var water := Polygon2D.new()
	water.polygon = PackedVector2Array([Vector2.ZERO, Vector2(area.size.x, 0.0), area.size, Vector2(0.0, area.size.y)])
	water.position = area.position
	water.z_as_relative = false
	water.z_index = order
	var surface := ShaderMaterial.new()
	surface.shader = WATER_SHADER
	water.material = surface
	add_child(water)
	return water


func _additive() -> CanvasItemMaterial:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return glow


func _light_room() -> void:
	var dark := CanvasModulate.new()
	dark.color = GLOOM
	add_child(dark)
	_add_vignette()
	var lantern := _light(Vector2(14.0, -34.0), 3.2, 1.5, WARM)
	# The player puts it out when they die (player.gd).
	lantern.name = &"LanternLight"
	player.add_child(lantern)
	for beam in _moonbeams():
		add_child(_moon_light(_shaft(beam[0], beam[1], beam[2])))
	for spot in _light_spots():
		var lamp := _light(spot[0], spot[1], spot[2], spot[3])
		add_child(lamp)
		if spot[3] == WARM:
			_flames.append(lamp)
			_bright.append(lamp.energy)
			_add_halo(spot[0])


## The view closes in softly at its corners, and the eye stays with the lantern.
func _add_vignette() -> void:
	var over := CanvasLayer.new()
	over.name = &"Vignette"
	over.layer = VIGNETTE_LAYER
	var pane := ColorRect.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := ShaderMaterial.new()
	edge.shader = VIGNETTE_SHADER
	edge.set_shader_parameter(&"tint", SHADOW)
	edge.set_shader_parameter(&"strength", VIGNETTE_STRENGTH)
	pane.material = edge
	over.add_child(pane)
	add_child(over)


## What a shaft of moonlight falls on: the wall it crosses and the floor where it lands.
func _moon_light(shaft: PackedVector2Array) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = BEAM
	var foot := (shaft[-1] + shaft[-2]) * 0.5
	var width := shaft[-2].x - shaft[-1].x
	# Up the middle of the shaft, to where it comes in.
	var height := foot.y - (shaft[0].y + shaft[-3].y) * 0.5
	var lean := Vector2(height * BEAM_LEAN, -height)
	# A little longer than the shaft, so it spills over the floor's edge.
	light.position = foot + lean * 0.42
	light.rotation = Vector2.UP.angle_to(lean)
	light.scale = Vector2(width * 1.3, lean.length() * 1.2) / BEAM.get_size()
	light.color = MOON * sky
	light.energy = 1.5
	light.height = 90.0
	return light


func _light(at: Vector2, size: float, energy: float, color: Color) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _falloff()
	light.position = at
	light.texture_scale = size
	light.energy = energy
	light.color = color
	# Low over the wall, so every course of stone catches an edge.
	light.height = 46.0
	return light


func _falloff() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = fade
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 256
	glow.height = 256
	return glow


## The haze of damp air around a flame.
func _add_halo(at: Vector2) -> void:
	var halo := Sprite2D.new()
	halo.texture = SOFT
	halo.scale = Vector2.ONE * PIXEL
	halo.position = at
	halo.modulate = Color(WARM, 0.5)
	halo.material = _additive()
	_behind(halo)


func _box(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


## Water running from a drain's mouth down to a floor or a pool.
func _draw_spout(at: Vector2, width: float, floor_y: float) -> void:
	for strand in int(width / 4.0):
		var x := at.x - width * 0.5 + strand * 4.0
		for part in range(int(at.y), int(floor_y), 26):
			var slide := fposmod(_time * 150.0 + strand * 37.0, 26.0)
			var y := snappedf(part + slide, PIXEL)
			_box(x, y, 2.0, minf(16.0, floor_y - y), Color(0.62, 0.86, 0.9, 0.5))
	for drop in 5:
		var rise := fposmod(_time * 2.2 + drop * 0.21, 1.0)
		var away := (drop - 2) * 9.0 * rise
		_box(snappedf(at.x + away, PIXEL), snappedf(floor_y - 16.0 * rise * (1.0 - rise) * 4.0, PIXEL), 2.0, 2.0,
				Color(0.75, 0.93, 0.95, 0.7))


## Drops falling from the roof into rings on the floor.
func _draw_drips(from: float, falls: Array[Vector2]) -> void:
	for spot in falls:
		var fall := fposmod(_time * 0.5 + spot.x * 0.013, 1.0)
		if fall < 0.85:
			var t := fall / 0.85
			_box(spot.x, snappedf(lerpf(from, spot.y - 8.0, t * t), PIXEL), 2.0, 8.0, Color(0.6, 0.85, 0.9, 0.6))
		else:
			var spread := snappedf((fall - 0.85) * 90.0, PIXEL)
			for side: float in [-spread, spread]:
				_box(spot.x + side, spot.y - 4.0, 4.0, 2.0, Color(0.6, 0.85, 0.9, 0.6))


## Damp dust, caught by whatever light is near it.
func _draw_motes() -> void:
	var hung: Rect2 = _wall()[2]
	for index in int(hung.size.x / 34.0):
		var x := hung.position.x + fposmod(index * 331.0, hung.size.x) + sin(_time * 0.5 + index) * 22.0
		var y := hung.position.y + fposmod(index * 97.0 - _time * 10.0, hung.size.y)
		var glow := 0.12 + 0.35 * absf(sin(_time * 1.4 + index * 1.7))
		_box(snappedf(x, PIXEL), snappedf(y, PIXEL), 2.0, 2.0, Color(0.75, 0.92, 0.95, glow))
