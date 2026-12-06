extends Interactable

signal toggled(high: bool)

@onready var _handle: Node2D = $Handle
@onready var _lamp: Polygon2D = $Lamp

var _active := false


func _on_interact() -> void:
	_active = not _active
	_handle.rotation_degrees = 28.0 if _active else -28.0
	_lamp.color = Color("#ffc38a") if _active else Color("#6c7c7e")
	toggled.emit(_active)
