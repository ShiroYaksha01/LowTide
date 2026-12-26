@tool
extends "res://scripts/world/castle_depths.gd"
## R1: the water gate cellar. See docs/STORY.md.

const BACKDROP := preload("res://sprite/rooms/cellar.png")
const BODY := preload("res://sprite/rooms/cellar_body.png")
const CAP := preload("res://sprite/rooms/cellar_cap.png")
const WATER := preload("res://sprite/rooms/water.png")
const GRATE := Color("#8ea4ac")
const SHAFT := Rect2(880.0, 460.0, 200.0, 240.0)

## The room's collision body. The stone is drawn exactly over its rectangles.
@export var terrain: StaticBody2D


func _light_spots() -> Array[Array]:
	# The door lamps, the wall lanterns and the shaft below the grate.
	var spots: Array[Array] = [[Vector2(2150.0, -250.0), 3.2, 1.0, WARM],
			[Vector2(1420.0, -180.0), 3.0, 0.6, Color("#bfe0ff")], [Vector2(980.0, 620.0), 1.6, 0.9, Color("#58e0d0")]]
	for lamp: Vector2 in [Vector2(540, 300), Vector2(1180, 250), Vector2(1620, 300)]:
		spots.append([lamp, 1.6, 0.75, WARM])
	return spots


func _draw_room() -> void:
	draw_texture_rect(BACKDROP, Rect2(0.0, -560.0, 2400.0, 1220.0), false)
	_draw_gate_shimmer()
	for child in terrain.get_children():
		var shape := child as CollisionShape2D
		var size := (shape.shape as RectangleShape2D).size
		_draw_stone(Rect2(shape.position - size * 0.5, size), BODY, CAP)
	_draw_shaft()
	_draw_grate()
	_draw_drips()
	_draw_motes()


## Light moving on the sea beyond the water gate.
func _draw_gate_shimmer() -> void:
	for index in 12:
		var x := 214.0 + index * 18.0
		var y := 372.0 + (index * 37 % 60) + snappedf(sin(_time * 2.0 + index) * 4.0, PIXEL)
		_box(x, y, 10.0, 2.0, Color(0.5, 0.85, 0.85, 0.5))


## The flooded shaft under the grate: somewhere to come back to with the Diving Bell.
func _draw_shaft() -> void:
	draw_rect(SHAFT, Color("#07131c"))
	_tile(WATER, Rect2(SHAFT.position.x, 500.0, SHAFT.size.x, 200.0))
	for index in 9:
		var rise := fposmod(_time * 18.0 + index * 47.0, 190.0)
		_box(SHAFT.position.x + 20.0 + index * 20.0, snappedf(690.0 - rise, PIXEL), 4.0, 4.0,
				Color(0.55, 0.85, 0.85, 0.45))


func _draw_grate() -> void:
	for bar in 11:
		_box(SHAFT.position.x + bar * 20.0 - 2.0, 460.0, 4.0, 28.0, GRATE)
	_box(SHAFT.position.x, 460.0, SHAFT.size.x, 4.0, GRATE)
	_box(SHAFT.position.x, 484.0, SHAFT.size.x, 6.0, IRON)


func _draw_drips() -> void:
	for x: float in [150.0, 560.0, 990.0, 1610.0]:
		var fall := fposmod(_time * 0.5 + x * 0.013, 1.0)
		if fall < 0.85:
			var t := fall / 0.85
			_box(x, snappedf(-300.0 + t * t * 756.0, PIXEL), 2.0, 8.0, Color(0.55, 0.8, 0.85, 0.6))
		else:
			var spread := snappedf((fall - 0.85) * 90.0, PIXEL)
			_box(x - spread, 456.0, 4.0, 2.0, Color(0.55, 0.8, 0.85, 0.6))
			_box(x + spread, 456.0, 4.0, 2.0, Color(0.55, 0.8, 0.85, 0.6))


## Straw practice dummy, drawn from its feet; the room uses it as the dummy's art.
func _draw_dummy() -> void:
	_box(-3.0, -44.0, 6.0, 44.0, Color("#4a3626"))
	_box(-20.0, -2.0, 40.0, 5.0, Color("#4a3626"))
	_box(-14.0, -46.0, 28.0, 26.0, Color("#a98a4e"))
	_box(-22.0, -42.0, 44.0, 6.0, Color("#8c6f3c"))
	_box(-10.0, -62.0, 20.0, 16.0, Color("#bfa066"))
	draw_circle(Vector2(0.0, -34.0), 7.0, Color("#e8d9ae"))
	draw_circle(Vector2(0.0, -34.0), 3.0, Color("#a4473c"))
