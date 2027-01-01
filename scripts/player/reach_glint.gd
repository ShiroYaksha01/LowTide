extends Node2D
## A small glint on whatever the lantern-bearer could use from here. It never says what to do.

const WARM := Color("#ffe2a8")
const PIXEL := 2.0

var _time := 0.0


func _ready() -> void:
	top_level = true
	z_index = 5
	material = preload("res://resources/fx_unshaded.tres")
	hide()


## Shows the glint at a target's shoulder, or puts it away when there is none.
func settle(target: Node2D) -> void:
	visible = target != null
	if target != null:
		global_position = target.global_position + Vector2(14.0, -34.0)


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var beat := fposmod(_time * 0.8, 1.0)
	var reach := snappedf(sin(minf(beat * 2.0, 1.0) * PI) * 9.0, PIXEL)
	if reach > 0.0:
		draw_rect(Rect2(-reach, -1.0, reach * 2.0 + PIXEL, PIXEL), Color(WARM, 0.75))
		draw_rect(Rect2(0.0, -reach - 1.0, PIXEL, reach * 2.0 + PIXEL), Color(WARM, 0.75))
		draw_rect(Rect2(-2.0, -3.0, 6.0, 6.0), WARM)
