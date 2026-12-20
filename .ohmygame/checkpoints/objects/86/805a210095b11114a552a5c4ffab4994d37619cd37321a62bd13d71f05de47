extends Node2D

@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var size := get_viewport_rect().size
	camera.zoom = Vector2.ONE * maxf(size.y / 752.0, size.x / 2880.0)
	camera.position.x = _target_x()


func _target_x() -> float:
	var half := get_viewport_rect().size.x * 0.5 / camera.zoom.x
	return clampf(player.position.x + 72.0, half, 2880.0 - half)


func _process(delta: float) -> void:
	camera.position.x = lerpf(camera.position.x, _target_x(), 1.0 - exp(-9.0 * delta))
	$Harbour.position.x = floorf((camera.position.x - 668.0) * 0.78 / 3.0) * 3.0


func _on_lever_toggled(high: bool) -> void:
	$Lever.prompt = "Lower tide" if high else "Raise tide"
