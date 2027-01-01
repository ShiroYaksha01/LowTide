extends Interactable

signal toggled(high: bool)

@onready var _handle: Node2D = $Handle
@onready var _lamp: Sprite2D = $Lamp

var _active := false


func _on_interact() -> void:
	_active = not _active
	_handle.scale.x = -1.0 if _active else 1.0
	_lamp.modulate = Color("#ffc38a") if _active else Color("#6c7c7e")
	toggled.emit(_active)
