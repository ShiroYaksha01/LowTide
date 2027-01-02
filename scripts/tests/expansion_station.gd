extends Interactable

var activate: Callable
var rope: bool


func can_interact() -> bool:
	return not rope


func _on_interact() -> void:
	activate.call()


func take_slash(_source: Node) -> void:
	if rope:
		activate.call()
