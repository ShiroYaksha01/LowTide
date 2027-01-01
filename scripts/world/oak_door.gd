@tool
extends Node2D
## The arched oak double door used between Tidewatch's rooms. The origin is the middle of
## its threshold. Decoration only: exits and switches keep their own nodes.

const LEAF := preload("res://sprite/rooms/door_leaf.png")
const FRAME := preload("res://sprite/rooms/door_frame.png")
const LAMP_LIT := preload("res://sprite/rooms/lantern_lit.png")
const LAMP_DARK := preload("res://sprite/rooms/lantern_dark.png")
const LampLight := preload("res://scripts/world/lamp_light.gd")
const WARM := Color("#ffc46b")
const PIXEL := 2.0
const HALF := 40.0
const SPRING := -66.0

## 0 is closed, 1 is wide open.
@export_range(0.0, 1.0) var open := 0.0:
	set(value):
		open = value
		queue_redraw()

## The lanterns beside the door. Each can be dark, to show something is still missing.
var left_lit := true:
	set(value):
		left_lit = value
		queue_redraw()
var right_lit := true:
	set(value):
		right_lit = value
		queue_redraw()

## A third lantern hangs over a door that waits for three lights.
@export var crowned := false
var crown_lit := false:
	set(value):
		crown_lit = value
		queue_redraw()

var _time := 0.0
var _frame := -1
var _light: PointLight2D


func _process(delta: float) -> void:
	_time += delta
	if _light:
		# As bright as the lanterns that burn.
		_light.energy = LampLight.flicker(_time) * (0.6 * float(left_lit) + 0.6 * float(right_lit) + 0.6 * float(crowned and crown_lit))
	var frame := int(_time * 10.0)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint():
		_light = LampLight.make(Vector2(0.0, -74.0), 5.0)
		add_child(_light)


## The latch holds: the door jumps against it.
func rattle() -> void:
	Sound.play(&"door_locked", global_position)
	var home := position.x
	var shake := create_tween()
	for push: float in [3.0, -3.0, 2.0, -2.0, 0.0]:
		shake.tween_property(self, "position:x", home + push, 0.04)


func _draw() -> void:
	_draw_passage()
	# Each leaf narrows towards its hinge as the door opens; the right one is mirrored.
	var shown := 1.0 - open * 0.86
	for side: float in [1.0, -1.0]:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1.0))
		draw_texture_rect(LEAF, Rect2(-HALF, -106.0, HALF * shown, 106.0), false)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(FRAME, Rect2(-68.0, -128.0, 136.0, 128.0), false)
	_draw_lantern(Vector2(-68.0, -74.0), left_lit)
	_draw_lantern(Vector2(68.0, -74.0), right_lit)
	if crowned:
		_draw_lantern(Vector2(0.0, -138.0), crown_lit)


## The stair beyond, warm once the leaves part.
func _draw_passage() -> void:
	var hole := PackedVector2Array([Vector2(-HALF, 0.0)])
	for step in 13:
		var angle := PI + PI * step / 12.0
		hole.append(Vector2(0.0, SPRING) + Vector2.from_angle(angle) * HALF)
	hole.append(Vector2(HALF, 0.0))
	draw_colored_polygon(hole, Color("#04090e"))
	if open > 0.0:
		for step in 5:
			var width := 58.0 - step * 9.0
			draw_rect(Rect2(-width * 0.5, -10.0 - step * 10.0, width, 8.0),
					Color(WARM, open * (0.7 - step * 0.12)))


func _draw_lantern(at: Vector2, lit: bool) -> void:
	if lit:
		var flicker := 0.85 + 0.15 * sin(_time * 7.0 + at.x) * sin(_time * 2.3)
		for ring in 3:
			draw_circle(at + Vector2(0.0, 7.0), 30.0 - ring * 9.0, Color(WARM, 0.045 * flicker))
	var lamp: Texture2D = LAMP_LIT if lit else LAMP_DARK
	draw_texture_rect(lamp, Rect2(at - Vector2(9.0, 14.0), lamp.get_size() * PIXEL), false)
