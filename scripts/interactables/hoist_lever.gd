extends Interactable
## A winch handle of the R2 cargo hoists. The pips show which hoists it drives.

const IRON := Color("#4b626c")
const WARM := Color("#ffc46b")

signal pulled

## Indices of the hoists this winch moves.
var drives: Array[int] = []
var locked := false
var moving := false

var _turn := 0.0


func can_interact() -> bool:
	return not locked and not moving


func _on_interact() -> void:
	create_tween().tween_property(self, "_turn", _turn + PI, 0.5)
	pulled.emit()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-16.0, -10.0, 32.0, 10.0), Color("#24343c"))
	draw_rect(Rect2(-3.0, -28.0, 6.0, 20.0), IRON)
	var hub := Vector2(0.0, -28.0)
	draw_arc(hub, 14.0, 0.0, TAU, 20, IRON, 4.0)
	for spoke in 3:
		var arm := Vector2.from_angle(_turn + TAU * spoke / 3.0) * 14.0
		draw_line(hub, hub + arm, IRON, 3.0)
	draw_circle(hub, 4.0, WARM if not locked else Color("#8ff0be"))
	# One pip per hoist, left to right: lit ones move with this winch.
	for hoist in 3:
		var at := Vector2((hoist - 1) * 13.0, -56.0)
		if hoist in drives:
			draw_circle(at, 5.0, WARM)
		else:
			draw_arc(at, 4.0, 0.0, TAU, 12, Color(WARM, 0.35), 1.5)
