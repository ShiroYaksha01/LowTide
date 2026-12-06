extends Interactable

## The room controller owns tide changes and exposes the LT-017 tide contract.
@export var tide_controller: Node


func can_interact() -> bool:
	return (is_instance_valid(tide_controller)
		and tide_controller.has_method(&"request_toggle")
		and &"is_changing" in tide_controller
		and not tide_controller.get(&"is_changing"))


func _on_interact() -> void:
	tide_controller.call(&"request_toggle")
