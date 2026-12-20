@tool
extends StaticBody2D

var opened := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		$Hint/Text.prompt_text = "{slash} Break lock"


func _show_hint(_body: Node2D) -> void:
	$Hint.visible = not opened


func _hide_hint(_body: Node2D) -> void:
	$Hint.hide()


func on_target_hit(target: Area2D, _pogo: bool) -> void:
	if opened or target != $Lock:
		return
	opened = true
	$Hint.hide()
	$Lock.collision_layer = 0
	queue_redraw()
	var lift := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	lift.tween_property(self, "position:y", position.y - 318.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var iron := Color("151828")
	for x in [-21, 18]:
		draw_rect(Rect2(x, -486, 6, 90), iron)
	draw_rect(Rect2(-45, -405, 90, 15), Color("503744"))
	draw_rect(Rect2(-45, -405, 90, 3), Color("bd8358"))
	for x in [-30, -3, 24]:
		draw_rect(Rect2(x, -396, 9, 396), iron)
		draw_rect(Rect2(x, -396, 3, 393), Color("56607a"))
	for y in range(-396, 0, 48):
		draw_rect(Rect2(-36, y, 72, 12), iron)
		draw_rect(Rect2(-36, y, 72, 3), Color("636886"))
		for x in [-30, 24]:
			draw_rect(Rect2(x, y+3, 6, 6), Color("b68559"))
	if opened:
		return
	for j in 8:
		draw_rect(Rect2(-42 + j*10, -63 + (j%2)*6, 12, 9), Color("b28057"))
	draw_rect(Rect2(-45, -84, 24, 24), Color("e7bd78"))
	draw_rect(Rect2(-39, -78, 12, 18), iron)
	draw_rect(Rect2(-54, -66, 42, 36), iron)
	draw_rect(Rect2(-51, -63, 36, 30), Color("cc7434"))
	draw_rect(Rect2(-51, -63, 36, 6), Color("ffe089"))
	draw_rect(Rect2(-39, -54, 12, 9), iron)
	draw_rect(Rect2(-36, -45, 6, 6), iron)
