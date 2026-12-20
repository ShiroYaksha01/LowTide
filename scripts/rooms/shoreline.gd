@tool
extends Node2D

var clock := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	clock += delta
	queue_redraw()


func _draw() -> void:
	for basin in [Vector2(256, 176)]:
		draw_rect(Rect2(basin.x, basin.y-9, 48, 9), Color("275671bc"))
		for x in 48:
			var crest := roundf(sin(clock*2.0+x*0.24))
			draw_rect(Rect2(basin.x+x, basin.y-10+crest, 1, 2), Color("73bab8"))
		for j in 6:
			draw_rect(Rect2(basin.x+3+floorf(fmod(clock*4+j*11,36)), basin.y-7+j, 5, 1), Color("539195"))

	# The tide laps at the base of the quay below the playable steps.
	draw_rect(Rect2(0, 209, 960, 50), Color("0a1728"))
	for x in range(0, 960, 3):
		var y := roundf(208 + sin(x * 0.14 + clock * 1.8) + sin(x * 0.25 - clock))
		draw_rect(Rect2(x, y, 3, 5), Color("10273c"))
		draw_rect(Rect2(x, y, 3, 1), Color("30536a"))
	for x in range(0, 950, 21):
		draw_rect(Rect2(x + roundf(3 * sin(clock + x)), 215 + x % 7, 11, 1), Color("204059"))
	for x in [9, 72, 236, 364, 550, 695, 813, 920]:
		var y: int = 188 + x % 19
		draw_rect(Rect2(x, y, 9, 80), Color("080e1c"))
		draw_rect(Rect2(x-1, y, 11, 2), Color("192538"))
		for j in 3:
			draw_rect(Rect2(x-1, y+4+j*2, 11, 1), Color("242537"))
		for j in 54:
			var sag := roundf(sin(j * PI / 54.0) * 11)
			draw_rect(Rect2(x+9+j, y+6+sag, 1, 2), Color("080e1c"))
		draw_rect(Rect2(x+63, y+3, 6, 80), Color("080e1c"))

