extends Node2D
## Run directly for A at Low, or pass -- --market [--open-shortcut] for the return.
const TILE: int = 32
const TOP: Vector2i = Vector2i(0, 0)
const FILL: Vector2i = Vector2i(1, 0)
const PLANK: Vector2i = Vector2i(2, 0)
const WALL: Vector2i = Vector2i(3, 0)
const GOLD: Color = Color("#ffbd65")
const MINT: Color = Color("#84ded4")
const TideControl = preload("res://scripts/tests/tide_test_controller.gd")
const Hint = preload("res://scripts/ui/input_hint.gd")

@export var market_start: bool = false
@export var shortcut_open: bool = false

@onready var terrain: TileMapLayer = $Terrain
@onready var player: CharacterBody2D = $Player
@onready var bolt: Interactable = $Bolt
@onready var controller: TideControl = $TideController
@onready var _hint: Hint = $UI/Hint


func _enter_tree() -> void:
	# Arrival must precede both pool initialization and the raft's first physics tick.
	market_start = market_start or OS.get_cmdline_user_args().has("--market")
	shortcut_open = shortcut_open or OS.get_cmdline_user_args().has("--open-shortcut")
	WorldState.tide = GameTypes.Tide.HIGH if market_start else GameTypes.Tide.LOW
	$Player.position = $Market.position if market_start else $Gallery.position


func _ready() -> void:
	_street()
	_workshop()
	_west_stair()
	_crossing()
	_market()
	if shortcut_open:
		bolt.interact()
	controller.change_refused.connect(_refused)
	controller.transition_started.connect(_changing)
	controller.tide_pool.tide_settled.connect(_settled)
	_settled(market_start)


# Rectangles use tile coordinates, with the last column and row excluded.
func _block(left: int, top: int, right: int, bottom: int) -> void:
	for x: int in range(left, right):
		for y: int in range(top, bottom):
			terrain.set_cell(Vector2i(x, y), 0, TOP if y == top else FILL)


func _plank(left: int, top: int, right: int) -> void:
	for x: int in range(left, right):
		terrain.set_cell(Vector2i(x, top), 0, PLANK)


func _street() -> void:
	# A. Gallery and descending shopfronts, under the west edge of the basin.
	_block(16, 22, 22, 34)
	_block(22, 24, 25, 34)
	_block(25, 26, 28, 34)
	_block(28, 28, 31, 34)
	_block(31, 30, 35, 34)
	# B. The hanging wall forces the lower route. Leave the stair open both ways.
	_block(35, 32, 52, 34)
	_plank(36, 30, 40)
	_plank(42, 28, 46)
	_block(48, 24, 50, 28)
	_plank(52, 34, 56)
	_plank(56, 36, 60)
	_plank(60, 38, 64)
	_plank(64, 40, 68)
	_plank(68, 42, 73)
	_plank(64, 44, 68)
	# A miss in H falls onto a separate shelf, too low to climb back to H.
	_plank(55, 30, 73)


func _workshop() -> void:
	# C. Open arena with a dry west lip. No encounter or checkpoint.
	_block(48, 46, 73, 49)
	_block(73, 10, 75, 49)
	# D. Service shelves lead past the winch, with a continuous recovery floor.
	_block(17, 48, 48, 49)
	_block(44, 44, 48, 48)
	_block(38, 42, 42, 48)
	_block(32, 40, 36, 48)
	_block(26, 42, 30, 48)
	_block(20, 44, 24, 48)
	for x: int in [18, 24, 30, 36, 42]:
		_plank(x, 46, x + 2)
	_plank(30, 44, 32)
	_plank(36, 44, 38)


func _west_stair() -> void:
	# E. Lower mill and spillway. F. The bolt can only be reached on the west side.
	_block(0, -8, 2, 49)
	_block(2, 48, 17, 49)
	_plank(13, 44, 17)
	_plank(8, 42, 11)
	_plank(3, 44, 7)
	_plank(8, 46, 12)
	_block(16, 34, 18, 38)
	for row: int in range(40, 13, -2):
		var left: int = 3 if row % 4 == 0 else 9
		_plank(left, row, 16 if row == 22 else left + 4)
	_block(16, 12, 27, 16)
	for y: int in range(16, 22):
		for x: int in range(16, 18):
			$Shortcut.set_cell(Vector2i(x, y), 0, WALL)


func _crossing() -> void:
	# G. The 544 px span leaves 170 px on either side of the 204 px raised deck.
	_block(27, 14, 30, 17)
	_block(30, 16, 33, 18)
	_block(32, 18, 33, 25)
	_block(33, 24, 50, 25)
	_block(50, 14, 56, 25)
	_plank(33, 21, 36)
	_plank(33, 19, 35)
	_plank(33, 17, 34)


func _market() -> void:
	# H. The gaps between loading stages open directly onto B.
	_plank(59, 14, 63)
	_plank(66, 12, 70)
	# I. Switch back above the loading stages to the Market doorway.
	_block(73, 10, 88, 12)
	_block(86, -9, 88, 10)
	_plank(82, 8, 86)
	_plank(76, 6, 80)
	_plank(70, 4, 74)
	_plank(64, 2, 68)
	_block(60, 0, 64, 2)


func _unhandled_input(event: InputEvent) -> void:
	# Simulate a remote tide drop from the Market fixture only.
	if market_start and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_T and WorldState.tide == GameTypes.Tide.HIGH:
		controller.request_toggle()
		get_viewport().set_input_as_handled()


func _changing(high: bool) -> void:
	_hint.prompt_text = "R3    /    " + ("Rising" if high else "Falling")
	$Anchor/Prompt.hide()


func _settled(high: bool) -> void:
	_hint.prompt_text = "R3    /    " + ("High tide" if high else "Low tide")
	$Anchor/Prompt.show()
	$Anchor/Prompt.prompt_text = "{interact} Lower tide" if high else "{interact} Raise tide"
	if market_start and high:
		_hint.prompt_text += "      [T] Lower tide"


func _refused(_target: GameTypes.Tide) -> void:
	_hint.prompt_text = "R3    /    Log path blocked"


func _draw() -> void:
	draw_rect(Rect2(-1024, -1024, 5200, 4000), Color("#243644"))
	for x: int in range(-16, 104, 4):
		draw_line(Vector2(x * TILE, -512), Vector2(x * TILE, 1856), Color("#2c414e"), 1)
	for y: int in range(-16, 58, 4):
		draw_line(Vector2(-512, y * TILE), Vector2(3328, y * TILE), Color("#2c414e"), 1)
	# Trace the chain behind the play space and mark the two waterlines.
	var chain: PackedVector2Array = PackedVector2Array([
		Vector2(1328, 704), Vector2(1328, 636), Vector2(962, 636),
		Vector2(962, 746), Vector2(1010, 746), Vector2(1010, 1248), Vector2(1088, 1248)])
	for i: int in range(1, chain.size()):
		draw_dashed_line(chain[i - 1], chain[i], Color("#af8960"), 4, 10)
	for y: int in [530, 722]:
		draw_dashed_line(Vector2(1056, y), Vector2(1600, y), MINT, 2, 14)
	for x: int in [59, 66]:
		var top: int = 14 if x == 59 else 12
		draw_line(Vector2(x, top + 3) * TILE, Vector2(x + 3, top) * TILE, Color("#607481"), 6)
	_sign(22, 18, "A   Street overlook")
	_sign(20, 19, "R2   /   Gallery", GOLD, 19)
	_sign(41, 27, "B   Drain steps")
	_sign(60, 28, "Catch   /   Back to A", MINT, 19)
	_sign(55, 41, "C   Workshop")
	_sign(50, 44, "Lamp", GOLD, 18)
	_sign(36, 37, "D   Chain winch")
	draw_circle(Vector2(1088, 1248), 16, GOLD, false, 4)
	_sign(13, 41, "E   Mill race")
	_sign(21, 8, "F   West anchor")
	_sign(41, 11, "G   Log basin")
	_sign(62, 9, "H   East staging")
	_sign(80, 3, "I   Market stair")
	_sign(63, -4, "R4   /   Market", GOLD)
	for door: Marker2D in [$Gallery, $Market]:
		draw_rect(Rect2(door.position - Vector2(34, 90), Vector2(68, 90)), GOLD, false, 4)


func _sign(x: int, y: int, caption: String, ink: Color = MINT, size: int = 25) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x * TILE - 170, y * TILE),
		caption, HORIZONTAL_ALIGNMENT_CENTER, 340, size, ink)
