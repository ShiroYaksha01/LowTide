@tool
extends Node2D
## Decorative low-contrast architectural layer for R1-R3 early visuals (LT-043).
## Purely visual (z_index = -5, zero collision) so gameplay geometry stays dominant.

@export var room_size := Vector2(1152.0, 648.0):
	set(value):
		room_size = Vector2(maxf(value.x, 64.0), maxf(value.y, 64.0))
		queue_redraw()

@export var pillar_spacing := 260.0:
	set(value):
		pillar_spacing = maxf(value, 80.0)
		queue_redraw()

@export var window_y := 175.0:
	set(value):
		window_y = value
		queue_redraw()

@export var water_stain_y := 460.0:
	set(value):
		water_stain_y = value
		queue_redraw()

@export var show_arches := true:
	set(value):
		show_arches = value
		queue_redraw()


func _ready() -> void:
	if z_index == 0:
		z_index = -8
	queue_redraw()


func _draw() -> void:
	var wall_band := Color(0.068, 0.112, 0.138, 0.45)
	var pillar_fill := Color(0.075, 0.125, 0.152, 0.65)
	var pillar_edge := Color(0.145, 0.225, 0.255, 0.55)
	var arch_recess := Color(0.042, 0.074, 0.095, 0.72)
	var arch_rim := Color(0.175, 0.265, 0.29, 0.48)
	var tide_stain := Color(0.095, 0.185, 0.21, 0.26)
	var lamp_glow := Color(1.0, 0.74, 0.36, 0.06)

	# Subtle horizontal stone courses across the upper room wall.
	var course_y := 48.0
	while course_y < room_size.y:
		draw_line(Vector2(0.0, course_y), Vector2(room_size.x, course_y), wall_band, 1.0)
		course_y += 64.0

	# Damp tidal watermark band near floor/basin elevation.
	if water_stain_y < room_size.y:
		draw_rect(Rect2(0.0, water_stain_y - 36.0, room_size.x, 36.0), tide_stain)
		draw_line(Vector2(0.0, water_stain_y - 36.0), Vector2(room_size.x, water_stain_y - 36.0), Color(0.22, 0.38, 0.42, 0.28), 1.5)

	# Recessed coastal bulkhead columns & arched harbor windows.
	var x := pillar_spacing * 0.5
	while x < room_size.x - 40.0:
		# Column shaft
		draw_rect(Rect2(x - 14.0, 0.0, 28.0, room_size.y), pillar_fill)
		draw_line(Vector2(x - 14.0, 0.0), Vector2(x - 14.0, room_size.y), pillar_edge, 1.5)
		draw_line(Vector2(x + 14.0, 0.0), Vector2(x + 14.0, room_size.y), pillar_edge, 1.5)

		# Arched gallery alcove centered between pillars
		var mid_x := x + pillar_spacing * 0.5
		if show_arches and mid_x < room_size.x - 60.0:
			var arch_w := 68.0
			var arch_h := 88.0
			var top_y := window_y
			draw_rect(Rect2(mid_x - arch_w * 0.5, top_y, arch_w, arch_h), arch_recess)
			draw_circle(Vector2(mid_x, top_y), arch_w * 0.5, arch_recess)
			draw_arc(Vector2(mid_x, top_y), arch_w * 0.5, PI, TAU, 16, arch_rim, 2.0)
			draw_line(Vector2(mid_x - arch_w * 0.5, top_y), Vector2(mid_x - arch_w * 0.5, top_y + arch_h), arch_rim, 1.5)
			draw_line(Vector2(mid_x + arch_w * 0.5, top_y), Vector2(mid_x + arch_w * 0.5, top_y + arch_h), arch_rim, 1.5)
			draw_line(Vector2(mid_x - arch_w * 0.5 - 6.0, top_y + arch_h), Vector2(mid_x + arch_w * 0.5 + 6.0, top_y + arch_h), arch_rim, 3.0)
			# Subtle warm ambient lantern halo inside alcove
			draw_circle(Vector2(mid_x, top_y + 18.0), 42.0, lamp_glow)

		x += pillar_spacing
