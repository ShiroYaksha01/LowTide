extends Area2D
## Test stand-in for the interactable interface (the real base class is LT-028).

var flag: StringName = Ids.R3_LEVER_RELEASED


func can_interact() -> bool:
	return not WorldState.has_flag(flag)


func interact() -> void:
	if can_interact():
		WorldState.set_flag(flag)
