extends "res://scripts/rooms/shallows_room.gd"


func _ready() -> void:
	$Switch/LampAnimation.animation_finished.connect(_on_lamp_animation_finished)


func _on_target_hit(target: Area2D, _pogo: bool) -> void:
	if target == $PracticeEnemy:
		$PracticeEnemy.flash()


func _on_lamp_animation_finished(animation: StringName) -> void:
	if animation == &"lamp_on":
		WorldState.tide = GameTypes.Tide.LOW
		get_tree().change_scene_to_file("res://scenes/rooms/r2_shallows_hub.tscn")
