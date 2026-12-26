extends Interactable

@export var flag_id: StringName = Ids.R4_SWITCH_LOW
@export var require_tide := false
@export var required_tide: GameTypes.Tide = GameTypes.Tide.LOW

@onready var _lever: Polygon2D = $Lever
@onready var _indicator: Polygon2D = $Indicator
@onready var _status: Label = $Status


func _ready() -> void:
	WorldLabel.apply(_status)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.tide_changed.connect(_on_tide_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func is_activated() -> bool:
	return flag_id != &"" and WorldState.has_flag(flag_id)


func can_interact() -> bool:
	if flag_id == &"" or is_activated():
		return false
	if require_tide and WorldState.tide != required_tide:
		return false
	return true


func _on_interact() -> void:
	if flag_id != &"":
		WorldState.set_flag(flag_id)


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag == flag_id:
		_update_presentation()


func _on_tide_changed(_tide: GameTypes.Tide) -> void:
	_update_presentation()


func _update_presentation() -> void:
	if is_activated():
		_lever.rotation_degrees = 26.0
		_indicator.color = Color("#6be0a6")
		_status.text = "Activated"
		_status.add_theme_color_override(&"font_color", Color("#8ff0be"))
	elif require_tide and WorldState.tide != required_tide:
		_lever.rotation_degrees = -26.0
		_indicator.color = Color("#d96452")
		_status.text = "Need High Tide" if required_tide == GameTypes.Tide.HIGH else "Need Low Tide"
		_status.add_theme_color_override(&"font_color", Color("#f28b7c"))
	else:
		_lever.rotation_degrees = -26.0
		_indicator.color = Color("#ffc38a")
		_status.text = "Switch Ready"
		_status.add_theme_color_override(&"font_color", Color("#ffd6a8"))
