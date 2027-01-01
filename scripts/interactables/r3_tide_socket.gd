extends Interactable

const TideController = preload("res://scripts/tests/tide_test_controller.gd")

@export var controller: TideController


func _ready() -> void:
	controller.tide_pool.tide_started.connect(refresh.unbind(1))
	controller.tide_pool.tide_settled.connect(refresh.unbind(1))
	refresh()


func can_interact() -> bool:
	return not controller.is_changing


func refresh() -> void:
	var installed := WorldState.has_flag(Ids.R3_HANDLE_INSTALLED)
	$Handle.visible = installed
	$Lamp.modulate = Color("#ffc38a") if installed else Color("#6c7c7e")
	$Handle.scale.x = -1.0 if WorldState.tide == GameTypes.Tide.HIGH else 1.0
	if installed:
		prompt = ""
		if not controller.tide_pool.is_transitioning:
			prompt = "Lower tide" if WorldState.tide == GameTypes.Tide.HIGH else "Raise tide"
	elif WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		prompt = "Fit brass handle"
		$Message.text = "Brass handle ready"
	else:
		prompt = "Inspect empty socket"


func _on_interact() -> void:
	if WorldState.has_flag(Ids.R3_HANDLE_INSTALLED):
		controller.request_toggle()
	elif WorldState.has_flag(Ids.R3_HANDLE_COLLECTED):
		Sound.play(&"switch", global_position)
		WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
		$Message.text = "Handle fitted"
		refresh()
	else:
		Sound.play(&"refuse")
		$Message.text = "Find the handle in the workshop"
