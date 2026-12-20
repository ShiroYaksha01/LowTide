@tool
extends Node2D

const LIGHTS := [Vector2(50, 114), Vector2(171, 103), Vector2(323, 98), Vector2(411, 79), Vector2(671, 61), Vector2(755, 106), Vector2(843, 89), Vector2(883, 106)]
var clock := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	clock += delta
	queue_redraw()


func _draw() -> void:
	# The two brass bands mark the low and high waterlines on the quay.
	draw_rect(Rect2(643, 141, 5, 35), Color("10172a"))
	for y in range(144, 173, 4):
		var endpoint := y == 144 or y == 172
		draw_rect(Rect2(642, y, 6 if endpoint else 3, 1), Color("fac277") if endpoint else Color("92b7b6"))
	# Iron hangers support the beams above the quays.
	for beam in [Vector3(0, 8, 1), Vector3(20, 28, 1), Vector3(41, 49, 2), Vector3(51, 59, 1)]:
		for x in [beam.x*16+6, beam.y*16+10]:
			draw_rect(Rect2(x, -12, 2, beam.z*16+14), Color("171729"))
			draw_rect(Rect2(x-1, beam.z*16, 4, 6), Color("342539"))
	for p in LIGHTS:
		var pole := Color("171729")
		var foot := 112 if p.x == 671.0 else 176 if p.x in [50.0, 171.0] else (144 if p.x in [411.0,843.0,883.0] else 160)
		draw_rect(Rect2(p.x-9, p.y-12, 3, foot-p.y+12), pole)
		draw_rect(Rect2(p.x-8, p.y-12, 1, foot-p.y+12), Color("69413b"))
		draw_rect(Rect2(p.x-11, p.y-11, 15, 3), pole)
		draw_rect(Rect2(p.x, p.y-8, 1, 5), pole)
		var glow := 0.9 + 0.1 * sin(clock * 4.0 + p.x)
		for i in range(12, 0, -1):
			draw_circle(p, i * 2.5, Color(1.0,0.46,0.1,0.052 * glow))
		draw_rect(Rect2(p.x-4, p.y-4, 9, 10), pole)
		draw_rect(Rect2(p.x-5, p.y-5, 11, 2), pole)
		draw_rect(Rect2(p.x-3, p.y-3, 7, 7), Color("ff8b30"))
		draw_rect(Rect2(p.x-2, p.y-3, 5, 6), Color("ffe38c"))
		draw_rect(Rect2(p.x-1, p.y-2, 3, 5), Color("fff5cd"))
		for j in 6:
			var drift := fmod(clock * 5.0 + j * 8.3 + p.x, 38.0)
			draw_rect(Rect2(p.x+roundf(13 * sin(j*3.1+clock+drift)), p.y+15-floorf(drift), 1, 1), Color("ffdc80"))
