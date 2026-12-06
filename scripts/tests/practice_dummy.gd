extends Area2D

@onready var _flash_timer: Timer = $FlashTimer


func flash() -> void:
	modulate = Color(1.6, 1.6, 1.6)
	_flash_timer.start()


func _on_flash_finished() -> void:
	modulate = Color.WHITE
