extends Node2D

func _ready() -> void:
	%TideBadge.bind_pool($TidePool)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"practice_reset"):
		get_tree().reload_current_scene()
