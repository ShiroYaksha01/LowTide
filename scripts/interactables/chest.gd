extends Interactable

signal activated

var used := false

@onready var _art: Sprite2D = $Art


func can_interact() -> bool:
	return not used


func _on_interact() -> void:
	Sound.play(&"chest", global_position)
	set_opened()
	activated.emit()


func set_opened() -> void:
	used = true
	_art.frame = 1
	$Hint.text = "Opened"


func set_closed() -> void:
	used = false
	_art.frame = 0
