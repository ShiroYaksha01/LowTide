extends Interactable
## The obstruction itself records the shortcut state for this practice scene.
@export var landing: TileMapLayer


func can_interact() -> bool:
	return visible


func _on_interact() -> void:
	landing.clear()
	hide()
