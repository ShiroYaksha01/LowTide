extends "res://scripts/props/puzzle_switch.gd"
## LT-072. The polygon switch owns activation, tide requirements and persistence.

const TideControl = preload("res://scripts/tests/tide_test_controller.gd")

@export var controller: TideControl


func _ready() -> void:
	super()
	WorldState.ability_gained.connect(_update_presentation.unbind(1))
	controller.tide_pool.tide_settled.connect(_update_presentation.unbind(1))


func can_interact() -> bool:
	return super() and _blocked_reason().is_empty()


func _blocked_reason() -> String:
	if require_tide and controller.is_changing:
		return "Water moving"
	if flag_id == Ids.R7_SWITCH_C and not WorldState.has_ability(Ids.DIVING_BELL):
		return "Need Diving Bell"
	return ""


func _update_presentation() -> void:
	super()
	var reason: String = _blocked_reason()
	if not is_activated() and not reason.is_empty():
		_status.text = reason
		_indicator.color = Color("#d96452")
		_status.add_theme_color_override(&"font_color", Color("#f28b7c"))
