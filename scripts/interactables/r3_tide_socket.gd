extends Interactable

@export var controller: Node


func _ready() -> void:
	WorldState.tide_changed.connect(_on_tide_changed)
	refresh()


func _on_tide_changed(_tide: GameTypes.Tide) -> void:
	refresh()


func refresh() -> void:
	var installed := WorldState.has_flag(Ids.R3_HANDLE_INSTALLED)
	$Handle.visible = installed
	$SquareHole.visible = not installed
	$Handle.rotation_degrees = 28 if WorldState.tide == GameTypes.Tide.HIGH else -28
	if installed:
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
		WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
		$Message.text = "Handle fitted"
		refresh()
	else:
		$Message.text = "Find the handle in the workshop"
