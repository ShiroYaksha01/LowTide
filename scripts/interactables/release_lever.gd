extends Interactable

var released: bool:
	get:
		return WorldState.has_flag(Ids.R3_LEVER_RELEASED)

@onready var _handle: Node2D = $Handle
@onready var _lamp: Sprite2D = $Lamp
@onready var _status: Label = $Status


func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func can_interact() -> bool:
	return not released


func _on_interact() -> void:
	Sound.play(&"switch", global_position)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == Ids.R3_LEVER_RELEASED:
		_update_presentation()


func _update_presentation() -> void:
	var is_released := released
	_handle.scale.x = -1.0 if is_released else 1.0
	_lamp.modulate = Color("#ffc38a") if is_released else Color("#6c7c7e")
	_status.text = "Released" if is_released else "Latched"
