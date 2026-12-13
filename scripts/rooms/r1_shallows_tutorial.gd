extends "res://scripts/rooms/shallows_room.gd"


func _ready() -> void:
	super._ready()
	$Switch/LampAnimation.animation_finished.connect(_on_lamp_animation_finished)


func _on_target_hit(target: Area2D, _pogo: bool) -> void:
	if target == $PracticeEnemy:
		$PracticeEnemy.flash()


func _on_lamp_animation_finished(animation: StringName) -> void:
	if animation == &"lamp_on":
		RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R1)
