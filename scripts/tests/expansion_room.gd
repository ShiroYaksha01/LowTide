extends TransitionRoom

const Run = preload("res://scripts/tests/expansion_session.gd")
const Station = preload("res://scripts/tests/expansion_station.gd")
const Pool = preload("res://scenes/world/tide_pool.tscn")
const Lamp = preload("res://scenes/props/checkpoint_lamp.tscn")
const Anchor = preload("res://scripts/interactables/tide_anchor.gd")
const Controller = preload("res://scripts/tests/tide_test_controller.gd")
const GOLD := Color("#ffcd79")
const SEA := Color("#87e3cd")
const SLATE := Color("#26445a")
const TILE := 32

@onready var terrain: TileMapLayer = $Terrain
var controller: Controller
var message: Label
var remaining: float
var rope_label: Label
var gangway: Label
var latch: Label
var hoist: Label
var ladder: Label


func _ready() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	message = Label.new()
	ui.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	message.offset_top = -68
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 20)
	message.add_theme_constant_override("outline_size", 7)
	message.modulate = GOLD
	if name == &"R1":
		_shallows()
	else:
		_hall()


func _block(left: int, top: int, right: int, bottom: int) -> void:
	for x: int in range(left, right):
		for y: int in range(top, bottom):
			terrain.set_cell(Vector2i(x, y), 0, Vector2i(0 if y == top else 1, 0))


func _deck(left: int, y: int, right: int, active: bool = true) -> void:
	for x: int in range(left, right):
		if active:
			terrain.set_cell(Vector2i(x, y), 0, Vector2i(2, 0))
		else:
			terrain.erase_cell(Vector2i(x, y))


func _pool(x: int, bottom: int, width: int, low: int, high: int) -> void:
	var pool: Area2D = Pool.instantiate()
	pool.position = Vector2(x, bottom) * TILE
	pool.set("pool_width", width * TILE)
	pool.set("low_depth", low * TILE)
	pool.set("high_depth", high * TILE)
	add_child(pool)
	if high != low:
		controller = Controller.new()
		controller.tide_pool = pool
		add_child(controller)


func _label(x: int, y: int, title: String, tint: Color = SEA) -> Label:
	var caption := Label.new()
	caption.position = Vector2(x, y) * TILE - Vector2(145, 114)
	caption.size = Vector2(290, 28)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text = title
	caption.modulate = tint
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_constant_override("outline_size", 4)
	add_child(caption)
	return caption


func _mount(area: Interactable, x: int, y: int, title: String, slash: bool = false) -> Label:
	area.position = Vector2(x, y) * TILE - Vector2(0, 32)
	area.collision_layer = 2 if slash else 4
	area.collision_mask = 0
	area.prompt = title
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 60)
	shape.shape = rect
	area.add_child(shape)
	var post := Polygon2D.new()
	post.z_index = -1
	post.color = GOLD
	post.polygon = PackedVector2Array([Vector2(-10,32), Vector2(-10,-22), Vector2(0,-36), Vector2(10,-22), Vector2(10,32)])
	area.add_child(post)
	add_child(area)
	return _label(x, y, title, GOLD)


func _station(x: int, y: int, title: String, action: Callable, slash: bool = false) -> Label:
	var area := Station.new()
	area.rope = slash
	area.activate = action
	return _mount(area, x, y, title, slash)


func _say(title: String) -> void:
	message.text = title
	remaining = 3.0


func _shallows() -> void:
	_block(0, -6, 1, 20)
	_block(1, 16, 5, 20)
	_block(5, 18, 9, 20)
	_pool(5, 18, 4, 2, 2)
	_block(9, 15, 13, 20)
	_block(13, 13, 17, 20)
	_block(17, 12, 21, 20)
	_label(5, 16, "A / D   ·   Hold Right Shift")
	_label(7, 21, "Hold W to surface")
	_label(15, 13, "Hold jump   >")
	# The stone lips are swim exits. The timber route rises toward Lamp Walk.
	_block(21, 13, 22, 20)
	_block(22, 17, 37, 20)
	_pool(22, 17, 15, 3, 3)
	_deck(24, 11, 28)
	_deck(31, 10, 35)
	_block(37, 13, 38, 20)
	_block(38, 12, 56, 20)
	_deck(38, 10, 43)
	_deck(44, 8, 52)
	_deck(52, 10, 55)
	_label(40, 10, "Lamp Walk  >")
	if not WorldState.has_flag(Run.CUT):
		rope_label = _station(50, 8, "/   Slash mooring", _cut, true)
	gangway = _label(59, 12, "")
	_span()
	_block(56, 18, 68, 20)
	_block(68, 12, 73, 20)
	_block(73, 10, 77, 20)
	_block(77, 8, 84, 20)
	_block(84, -6, 85, 20)
	latch = _station(79, 8, "E   Open latch", _unlock)
	_station(83, 8, "E   Ferry Hall", _to_hall)
	if WorldState.has_flag(Run.OPEN):
		latch.text = "Latch open"


func _span() -> void:
	var cut: bool = WorldState.has_flag(Run.CUT)
	gangway.text = "Gangway   <  >" if cut else "Raised   ·   cut rope above"
	if cut:
		for y: int in range(-6, 12):
			terrain.erase_cell(Vector2i(56, y))
		_block(56, 12, 68, 13)
	else:
		_block(56, -6, 57, 12)


func _cut() -> void:
	if WorldState.has_flag(Run.CUT):
		return
	WorldState.set_flag(Run.CUT)
	rope_label.text = "Mooring cut"
	_span()
	_say("Gangway lowered   ·   descend to Broken Pier")


func _unlock() -> void:
	if WorldState.has_flag(Run.CUT):
		WorldState.set_flag(Run.OPEN)
		latch.text = "Latch open"


func _to_hall() -> void:
	if WorldState.has_flag(Run.OPEN) and WorldState.has_flag(Run.CUT):
		RoomTransitions.travel_to(Run.R2, Ids.SPAWN_FROM_R1)
	else:
		_say("Open the Gatehouse latch first")


func _hall() -> void:
	_block(0, -5, 1, 31)
	_block(1, 18, 10, 31)
	_block(10, 19, 15, 31)
	_block(15, 20, 84, 31)
	_station(4, 18, "E   Ferry to R4", _ferry)
	_station(19, 20, "E   Shallows", _return_home)
	var cp: Area2D = Lamp.instantiate()
	cp.set("room_id", Run.R2)
	cp.position = Vector2(26, 20) * TILE
	add_child(cp)
	hoist = _station(36, 20, "E   Raise hoist", _raise)
	_hoist_geometry()
	_deck(49, 14, 53)
	_deck(54, 12, 59)
	_deck(62, 12, 68)
	_label(61, 11, "Lighthouse   /   east")
	_deck(71, 11, 75)
	_deck(78, 12, 81)
	_deck(84, 12, 93)
	ladder = _station(86, 12, "E   Release ladder", _release)
	_station(91, 12, "E   Flooded Street", _street)
	_ladder_geometry()
	_label(64, 20, "<   Hoist      /      Tide Anchor   >")
	_label(31, 16, "Ferry <    /    Dive + Anchor >")
	_block(84, 30, 104, 31)
	_block(104, -5, 105, 31)
	_block(93, 15, 96, 25)
	_pool(84, 30, 20, 8, 10)
	_deck(84, 21, 86)
	var anchor := Anchor.new()
	anchor.tide_controller = controller
	_mount(anchor, 76, 20, "E   Tide Anchor")
	_label(88, 21, "R6   /   Bell + High")
	_label(100, 30, "R6   >")


func _return_home() -> void:
	RoomTransitions.travel_to(Run.R1, Ids.SPAWN_FROM_R2)


func _raise() -> void:
	WorldState.set_flag(Ids.R2_HOIST_SOLVED)
	_hoist_geometry()


func _hoist_geometry() -> void:
	var raised: bool = WorldState.has_flag(Ids.R2_HOIST_SOLVED)
	_deck(39, 18, 43, raised)
	_deck(39, 10, 43, not raised)
	_deck(44, 16, 48, raised)
	_deck(44, 19, 48, not raised)
	if raised:
		hoist.text = "Hoist raised   >"
	queue_redraw()


func _release() -> void:
	if WorldState.has_flag(Ids.R2_HOIST_SOLVED):
		WorldState.set_flag(Run.LADDER)
		_ladder_geometry()


func _ladder_geometry() -> void:
	if WorldState.has_flag(Run.LADDER):
		ladder.text = "Ladder open"
		_deck(80, 18, 83)
		_deck(83, 16, 86)
		_deck(80, 14, 83)


func _street() -> void:
	_say("R3 boundary   ·   route open" if WorldState.has_flag(Ids.R2_HOIST_SOLVED) else "Raise the hoist")


func _ferry() -> void:
	var clear: bool = Rules.are_r4_locks_open() and WorldState.has_flag(Run.AUCTION) and WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED)
	_say("R4 boundary   ·   ferry open" if clear else "Ferry locked   ·   need auction, both switches and Tollkeeper")


func screen_name() -> String:
	var p: Vector2 = player.position / TILE
	if name == &"R1":
		if p.x < 17:
			return "Strand"
		if p.x >= 56:
			return "Gatehouse"
		if p.x >= 38 and p.y < 11:
			return "Lamp Walk"
		return "Broken Pier"
	if p.x < 15:
		return "Return Quay"
	if p.x >= 84 and p.y > 15:
		return "Dive Lock"
	if p.y < 15 and p.x >= 68:
		return "Broken Bridge"
	if p.y < 15 and p.x >= 54:
		return "Upper Gallery"
	if p.x >= 33 and p.x < 54:
		return "Hoist Well"
	return "Lower Hall"


func _physics_process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0:
		message.text = ""
	if name != &"R2" or player.position.x < 84 * TILE or player.position.y < 16 * TILE:
		return
	if controller.is_changing:
		_say("Wait for the tide to settle")
	elif not Rules.can_depart_r2_to_r6():
		_say("Dive locked   ·   need Diving Bell" if not player.has_diving_bell() else "Dive locked   ·   raise the tide in Lower Hall")
	elif player.position.x > 98 * TILE and player.position.y > 25 * TILE and player.is_underwater():
		_say("R6 boundary   ·   passage open")
	else:
		_say("Swim down under the lintel   ·   S + D")


func _draw() -> void:
	draw_rect(Rect2(-1500, -1200, 7000, 3400), Color("#0d1d2c"))
	for x: int in range(0, 110, 8):
		draw_rect(Rect2(x * TILE, -300, 32, 1500), Color("#142b3a"))
		draw_arc(Vector2((x + 4.5) * TILE, 310), 112, PI, TAU, 32, Color("#142b3a"), 22)
	# Timber piles sit behind the swim lane so a miss can reach either bank.
	for cell: Vector2i in terrain.get_used_cells_by_id(0, Vector2i(2,0)):
		if name == &"R1" and cell.x < 38:
			if cell.x in [24, 27, 31, 34]:
				var cap := Vector2(cell) * TILE + Vector2(16, 6)
				draw_line(cap, Vector2(cap.x, 17 * TILE), Color("#604837"), 12)
				var inward: int = 1 if cell.x in [24, 31] else -1
				draw_line(cap + Vector2(0, 52), cap + Vector2(inward * 44, 0), Color("#886342"), 7)
			continue
		if not (name == &"R2" and cell.x >= 39 and cell.x < 49):
			var foot := Vector2(cell) * TILE + Vector2(16,6)
			draw_line(foot, foot + Vector2(0,40), SLATE, 5)
			draw_line(foot + Vector2(0,40), foot + Vector2(14,0), SLATE, 4)
	if name == &"R1":
		draw_rect(Rect2(71 * TILE, 0, 5, 265), SLATE)
		draw_rect(Rect2(70 * TILE, 260, 68, 75), SLATE)
	else:
		var up: bool = WorldState.has_flag(Ids.R2_HOIST_SOLVED)
		for x: int in [40, 42, 45, 47]:
			var bottom: int = (18 if up else 10) if x < 44 else (16 if up else 19)
			draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, bottom * TILE), GOLD, 3)
		draw_colored_polygon(PackedVector2Array([Vector2(1920,380),Vector2(1950,160),Vector2(1980,160),Vector2(2010,380)]), SLATE)
		draw_rect(Rect2(1946,137,38,22), GOLD)
