extends Node2D
## R2's cargo hoists (docs/STORY.md). Three hanging pallets must be stopped at rising
## heights to make a stair up to the loft. Each winch moves its pallets one stop on, and
## the top stop wraps to the bottom, so no sequence of pulls can strand the player.
## Solving it locks the stair for the rest of the session.

const PALLET := preload("res://sprite/props/pallet.png")
const PULLEY := preload("res://sprite/props/pulley.png")
const ROPE := preload("res://sprite/props/rope.png")
const PIXEL := 2.0
const Lever := preload("res://scripts/interactables/hoist_lever.gd")

## Pallet centres, left to right, and the top surface of each of the three stops.
const COLUMNS: Array[float] = [600.0, 790.0, 980.0]
const STOPS: Array[float] = [182.0, 102.0, 22.0]
const WIDTH := 110.0
## Under the crane gantry.
const PULLEY_Y := -186.0
## Two pallets already hang where they belong here, but every winch moves two at once.
const START: Array[int] = [2, 1, 2]
## The only arrangement that can be climbed.
const TARGET: Array[int] = [0, 1, 2]
## Which pallets each winch moves, and where it stands on the high walk.
const DRIVES: Array = [[0, 1], [1, 2], [0, 2]]
const LEVER_SPOTS: Array[Vector2] = [Vector2(545, 262), Vector2(690, 262), Vector2(885, 262)]
const MOVE_TIME := 0.8

var stops: Array[int] = []
var levers: Array[Lever] = []

var _pallets: Array[AnimatableBody2D] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for index in COLUMNS.size():
		_add_pallet(index)
		_add_lever(index)
	WorldState.state_reset.connect(_restore)
	_restore()


func is_solved() -> bool:
	return WorldState.has_flag(Ids.R2_HOIST_SOLVED)


func _add_pallet(index: int) -> void:
	var pallet := AnimatableBody2D.new()
	pallet.name = "Pallet%d" % index
	pallet.sync_to_physics = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(WIDTH, 16.0)
	shape.shape = box
	shape.position = Vector2(0.0, 8.0)
	shape.one_way_collision = true
	pallet.add_child(shape)
	add_child(pallet)
	_pallets.append(pallet)


func _add_lever(index: int) -> void:
	var lever := Lever.new()
	lever.name = "Winch%d" % index
	lever.collision_layer = 4
	lever.collision_mask = 0
	lever.monitoring = false
	lever.prompt = "Turn winch"
	lever.prompt_height = 108.0
	lever.position = LEVER_SPOTS[index]
	lever.drives.assign(DRIVES[index])
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(36.0, 48.0)
	shape.shape = box
	shape.position = Vector2(0.0, -24.0)
	lever.add_child(shape)
	lever.pulled.connect(_pull.bind(index))
	add_child(lever)
	levers.append(lever)


func _restore() -> void:
	stops.assign(TARGET if is_solved() else START)
	for index in _pallets.size():
		_pallets[index].position = Vector2(COLUMNS[index], STOPS[stops[index]])
		levers[index].locked = is_solved()
	queue_redraw()


func _pull(winch: int) -> void:
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for lever in levers:
		lever.moving = true
	for index: int in DRIVES[winch]:
		stops[index] = (stops[index] + 1) % STOPS.size()
		tween.tween_property(_pallets[index], "position:y", STOPS[stops[index]], MOVE_TIME)
	tween.chain().tween_callback(_settle)


func _settle() -> void:
	for lever in levers:
		lever.moving = false
	if stops == TARGET:
		Sound.play(&"solved")
		WorldState.set_flag(Ids.R2_HOIST_SOLVED)
		for lever in levers:
			lever.locked = true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for index in _pallets.size():
		var x := COLUMNS[index]
		var top := _pallets[index].position.y
		for side: float in [-1.0, 1.0]:
			_draw_rope(x + side * 12.0, PULLEY_Y + 26.0, top + 2.0)
		draw_texture_rect(PULLEY, Rect2(Vector2(x - PULLEY.get_width(), PULLEY_Y), PULLEY.get_size() * PIXEL), false)
		draw_texture_rect(PALLET, Rect2(Vector2(x - PALLET.get_width(), top - 2.0), PALLET.get_size() * PIXEL), false)


func _draw_rope(x: float, from: float, to: float) -> void:
	var step := ROPE.get_size() * PIXEL
	var y := to
	while y > from:
		var tall := minf(step.y, y - from)
		y -= tall
		draw_texture_rect_region(ROPE, Rect2(x - 4.0, y, step.x, tall), Rect2(0.0, 0.0, ROPE.get_width(), tall / PIXEL))
