extends "res://scripts/tests/r3_expansion_graybox.gd"
## All geometry changes belong to this instance of the A–I street.

const Chest = preload("res://scripts/interactables/chest.gd")
const CHEST_SCENE: PackedScene = preload("res://scenes/interactables/chest.tscn")
const Frame = preload("res://scripts/world/camera_frame.gd")
const POINTS: Array[Vector2] = [Vector2(2112, 1472), Vector2(496, 1408), Vector2(1008, 512)]
const NAMES: Array[String] = ["Workshop", "Mill race", "Market approach"]
const CLEARS: Array[StringName] = [&"practice.workshop", &"practice.mill", &"practice.market"]
const HANDLE: StringName = &"practice.handle"
const OPEN: StringName = &"practice.bolt"
const FREE: StringName = &"practice.release"
const DIM: Color = Color("#718b97")
const CORAL: Color = Color("#ff906a")

var gates: TileMapLayer
var chest: Chest
var boundary: String
var fight: int = -1
var shot: Frame
var message: String
var notice_left: float = 0.0


class Station extends Interactable:
	var action: Callable
	var available: Callable

	func can_interact() -> bool:
		return available.call()

	func _on_interact() -> void:
		action.call()


func _enter_tree() -> void:
	# The room sets the arrival position and tide before the original pool initializes.
	market_start = WorldState.tide == GameTypes.Tide.HIGH
	shortcut_open = WorldState.has_flag(OPEN)


func _ready() -> void:
	super()
	bolt.collision_layer = 0
	$Bolt/Prompt.hide()
	$Anchor/Prompt.hide()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = 22
	_hint.offset_right = -22
	_hint.offset_top = -60
	gates = TileMapLayer.new()
	gates.tile_set = terrain.tile_set
	gates.self_modulate = Color.TRANSPARENT
	add_child(gates)
	$Bolt.draw.connect(_draw_socket)
	$Bolt/Mark.hide()
	# Keep the chest and both supports in view from the high shelf.
	var shelves: Frame = Frame.new()
	shelves.area = Rect2(946, 1140, 356, 420)
	shelves.focus = Vector2(1110, 1360)
	shelves.shot_zoom = 1.16
	add_child(shelves)
	shot = Frame.new()
	shot.active = false
	add_child(shot)
	chest = CHEST_SCENE.instantiate() as Chest
	chest.position = Vector2(1078, 1536)
	chest.prompt = "Take brass handle"
	add_child(chest)
	chest.get_node("Hint").hide()
	if WorldState.has_flag(HANDLE):
		chest.set_opened()
	chest.activated.connect(_take_handle)
	station("Fit brass handle", bolt.position, _open_bolt, _socket_ready)
	refresh()


func _workshop() -> void:
	super()
	# Drop on the right of the high shelf, then step down left under its cap.
	for x: int in range(33, 36):
		for y: int in range(41, 48):
			terrain.erase_cell(Vector2i(x, y))
	_plank(35, 46, 36)


func station(title: String, at: Vector2, action: Callable, available: Callable) -> void:
	var point: Station = Station.new()
	point.prompt = title
	point.position = at
	point.action = action
	point.available = available
	point.collision_layer = 4
	point.collision_mask = 0
	point.monitoring = false
	var reach: CollisionShape2D = CollisionShape2D.new()
	reach.position.y = -24
	reach.shape = $Bolt/Reach.shape
	point.add_child(reach)
	add_child(point)


func _take_handle() -> void:
	WorldState.set_flag(HANDLE)
	notice("Brass handle   /   Fit it at the west bolt in F")
	queue_redraw()


func _socket_ready() -> bool:
	return WorldState.has_flag(HANDLE) and not WorldState.has_flag(OPEN)


func _open_bolt() -> void:
	WorldState.set_flag(OPEN)
	bolt.interact()
	while Health.oil < Health.MAX_OIL:
		Health.add_oil()
	Sound.play(&"switch", bolt.position)
	notice("Shortcut between F and A open   /   Oil full")
	queue_redraw()


func raised() -> bool:
	return WorldState.has_flag(FREE) and not controller.is_changing \
		and WorldState.tide == GameTypes.Tide.HIGH and is_equal_approx($Log.position.y, 512.0)


func refresh() -> void:
	gates.clear()
	if not WorldState.has_flag(CLEARS[0]):
		for y: int in range(34, 46):
			gates.set_cell(Vector2i(48, y), 0, WALL)
	if not WorldState.has_flag(FREE):
		for x: int in range(2, 16):
			gates.set_cell(Vector2i(x, 36), 0, WALL)
	$Anchor.collision_layer = 4 if WorldState.has_flag(FREE) and fight < 0 else 0
	# Keep the crossing available in both directions once the Market fight is won.
	if fight != 2 and not WorldState.has_flag(CLEARS[2]):
		for y: int in range(7, 16):
			gates.set_cell(Vector2i(33, y), 0, WALL)
	queue_redraw()


func _draw_socket() -> void:
	bolt.draw_rect(Rect2(-12, -52, 24, 52), GOLD)
	bolt.draw_rect(Rect2(-8, -44, 16, 16), Color("#203342"))


func _draw_gates() -> void:
	for cell: Vector2i in gates.get_used_cells():
		var center: Vector2 = gates.map_to_local(cell)
		draw_rect(Rect2(center - Vector2(16, 16), Vector2(32, 32)), Color("#613f3e"))
		draw_line(center + Vector2(-10, 10), center + Vector2(10, -10), CORAL, 4)


func frame_wave(wave: int) -> void:
	shot.active = fight >= 0
	$Crossing.active = fight != 2 or wave == 0
	match fight:
		0:
			shot.area = Rect2(1536, 1260, 800, 236)
			shot.focus = Vector2(1936, 1350)
			shot.shot_zoom = 1.25
		1:
			shot.area = Rect2(64, 1152, 560, 420)
			shot.focus = Vector2(352, 1370)
			shot.shot_zoom = 1.16
		2:
			shot.area = Rect2(890, -100, 1900, 700)
			shot.focus = Vector2(1840, 310)
			shot.shot_zoom = 0.59
			if wave == 1:
				shot.area.position.x = 1380
				shot.focus = Vector2(2050, 310)
				shot.shot_zoom = 0.78
			if wave == 2:
				shot.area.position.x = 1870
				shot.focus = Vector2(2340, 188)
				shot.shot_zoom = 1.0


func notice(text: String) -> void:
	message = text
	notice_left = 3.0


func _refused(_target: GameTypes.Tide) -> void:
	notice("Log path blocked")


func _settled(high: bool) -> void:
	$Anchor.prompt = "Lower tide" if high else "Raise tide"
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T \
			and WorldState.has_flag(CLEARS[2]) and WorldState.tide == GameTypes.Tide.HIGH:
		controller.request_toggle()
		get_viewport().set_input_as_handled()


func hint(delta: float, objective: String) -> void:
	notice_left = maxf(0.0, notice_left - delta)
	_hint.prompt_text = message if notice_left > 0.0 else objective
	if not player.is_on_floor() or player.is_down():
		return
	for area: Area2D in $Player/InteractionReach.get_overlapping_areas():
		if area is Interactable and area.can_interact():
			_hint.prompt_text = "{interact} · " + area.prompt
			if area.position == $Gallery.position:
				_hint.prompt_text += "     /     Follow the steps right to the workshop"
			return
	if player.position.distance_to(bolt.position) < 65 and not WorldState.has_flag(HANDLE):
		_hint.prompt_text = "Empty socket   /   Optional handle beneath D"


func _draw() -> void:
	draw_rect(Rect2(-1024, -1024, 6200, 4000), Color("#203342"))
	for x: int in range(-16, 140, 4):
		draw_line(Vector2(x * TILE, -512), Vector2(x * TILE, 1856), Color("#293f4e"))
	for y: int in range(-16, 58, 4):
		draw_line(Vector2(-512, y * TILE), Vector2(4500, y * TILE), Color("#293f4e"))
	if not boundary.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(3740, 572), boundary,
			HORIZONTAL_ALIGNMENT_CENTER, 680, 30, GOLD)
		draw_rect(Rect2(4046, 614, 68, 90), GOLD, false, 4)
		return
	_draw_gates()
	var chain: PackedVector2Array = PackedVector2Array([
		Vector2(1328, 704), Vector2(1328, 636), Vector2(962, 636),
		Vector2(962, 746), Vector2(1010, 746), Vector2(1010, 1190), Vector2(300, 1190)])
	for i: int in range(1, chain.size()):
		draw_dashed_line(chain[i - 1], chain[i], DIM if WorldState.has_flag(FREE) else GOLD, 3, 10)
	if not WorldState.has_flag(FREE):
		draw_arc(Vector2(300, 1190), 12, PI, TAU, 16, GOLD, 5)
		draw_rect(Rect2(284, 1190, 32, 15), GOLD)
	for y: int in [530, 722]:
		draw_dashed_line(Vector2(1056, y), Vector2(1600, y), MINT, 2, 14)
	_sign(22, 17, "A   Street overlook")
	_sign(20, 19, "R2   /   Gallery", GOLD, 19)
	_sign(41, 27, "B   Drain steps")
	_sign(60, 28, "Catch   /   Back to A", MINT, 19)
	_sign(55, 41, "C   Workshop")
	_sign(36, 36, "D   Service shelves")
	if fight != 1:
		_sign(10, 35, "E   Mill race")
	_sign(22, 9, "F   West anchor")
	_sign(41, 11, "G   Log basin")
	_sign(62, 9, "H   East staging")
	_sign(80, 3, "I   Market stair")
	_sign(63, -4, "R4   /   Market", GOLD if raised() and WorldState.has_flag(CLEARS[2]) else DIM)
	if not WorldState.has_flag(OPEN):
		_sign(13, 19, "West bolt", GOLD, 18)
	if fight < 0:
		for i: int in POINTS.size():
			if WorldState.has_flag(CLEARS[i]):
				continue
			var at: Vector2 = POINTS[i]
			var color: Color = GOLD if i != 2 or raised() else DIM
			draw_line(at, at - Vector2(0, 76), color, 4)
			draw_circle(at - Vector2(0, 76), 18, color)
			draw_string(ThemeDB.fallback_font, at - Vector2(18, 69), str(i + 1),
				HORIZONTAL_ALIGNMENT_CENTER, 36, 20, Color("#203342"))
	for door: Marker2D in [$Gallery, $Market]:
		var lit: bool = door == $Gallery or (raised() and WorldState.has_flag(CLEARS[2]))
		draw_rect(Rect2(door.position - Vector2(34, 90), Vector2(68, 90)), GOLD if lit else DIM, false, 4)
