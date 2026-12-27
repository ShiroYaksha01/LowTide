extends Node2D
## R2's cargo hoists (docs/STORY.md). Three hanging pallets must be stopped at the crew's
## chalk marks to make a stair up to the loft. Each winch moves its pallets one stop on, and
## the top stop wraps to the bottom, so no sequence of pulls can strand the player.
## Solving it locks the stair for the rest of the session.

const Lever := preload("res://scripts/interactables/hoist_lever.gd")

## Pallet centres, left to right, and the top surface of each of the three stops.
const COLUMNS: Array[float] = [600.0, 790.0, 980.0]
const STOPS: Array[float] = [182.0, 102.0, 22.0]
const WIDTH := 110.0
const PULLEY_Y := -190.0
const START: Array[int] = [1, 0, 1]
## The only arrangement that can be climbed.
const TARGET: Array[int] = [0, 1, 2]
## Which pallets each winch moves, and where it stands on the high walk.
const DRIVES: Array = [[0, 1], [1, 2], [2]]
const LEVER_SPOTS: Array[Vector2] = [Vector2(545, 262), Vector2(690, 262), Vector2(885, 262)]
const MOVE_TIME := 0.8

var stops: Array[int] = []
var levers: Array[Lever] = []

var _pallets: Array[AnimatableBody2D] = []


func _ready() -> void:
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
		WorldState.set_flag(Ids.R2_HOIST_SOLVED)
		for lever in levers:
			lever.locked = true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var rope := Color("#56707a")
	draw_rect(Rect2(COLUMNS[0] - 90.0, PULLEY_Y - 14.0, COLUMNS[2] - COLUMNS[0] + 180.0, 10.0),
			Color("#1d1a18"))
	for index in _pallets.size():
		var x := COLUMNS[index]
		# The crew's chalk mark: where this pallet has to stop.
		var mark := STOPS[TARGET[index]]
		for side in [-1.0, 1.0]:
			var corner := Vector2(x + side * (WIDTH * 0.5 + 8.0), mark)
			draw_line(corner, corner - Vector2(side * 16.0, 0.0), Color("#dfe9e6"), 2.0)
			draw_line(corner, corner + Vector2(0.0, 14.0), Color("#dfe9e6"), 2.0)
		draw_circle(Vector2(x, PULLEY_Y), 11.0, Color("#3c4d58"))
		var top := _pallets[index].position.y
		for side in [-1.0, 1.0]:
			draw_line(Vector2(x, PULLEY_Y), Vector2(x + side * (WIDTH * 0.5 - 8.0), top), rope, 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - WIDTH * 0.5, top), Vector2(x + WIDTH * 0.5, top),
			Vector2(x + WIDTH * 0.5 - 12.0, top + 20.0), Vector2(x - WIDTH * 0.5 + 12.0, top + 20.0),
		]), Color("#3a2c20"))
		draw_rect(Rect2(x - WIDTH * 0.5, top, WIDTH, 5.0), Color("#b08a5c"))
