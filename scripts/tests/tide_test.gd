extends Node2D

@onready var _status: Label = %TideStatus


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"practice_reset"):
		get_tree().reload_current_scene()


func _on_lever_toggled(high: bool) -> void:
	_status.text = "Tide rising" if high else "Tide draining"


func _on_tide_settled(high: bool) -> void:
	_status.text = "High tide" if high else "Low tide"
