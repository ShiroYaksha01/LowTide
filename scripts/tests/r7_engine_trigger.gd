extends Interactable
## LT-072. The flag change is the stub ending event. Restoring the display never fires it.

@onready var status: Label = $Status
@onready var _light: Polygon2D = $Light


func _ready() -> void:
	WorldLabel.apply(status)
	WorldState.flag_changed.connect(_refresh.unbind(2))
	WorldState.state_reset.connect(_refresh)
	_refresh()


func can_interact() -> bool:
	return Rules.can_trigger_ending()


func _on_interact() -> void:
	WorldState.set_flag(Ids.ENDING_TRIGGERED)


func _refresh() -> void:
	if WorldState.has_flag(Ids.ENDING_TRIGGERED):
		status.text = "Completed"
		_light.color = Color("#8ff0be")
	elif Rules.is_engine_ready():
		status.text = "Ready"
		_light.color = Color("#ffda81")
	else:
		status.text = "Locked"
		_light.color = Color("#f28b7c")
	status.add_theme_color_override(&"font_color", _light.color)
