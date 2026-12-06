class_name Interactable
extends Area2D

@export var prompt := "Interact"


func can_interact() -> bool:
	return true


func interact() -> void:
	if can_interact():
		_on_interact()


func _on_interact() -> void:
	push_error("%s must override _on_interact()" % name)
