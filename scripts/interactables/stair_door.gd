extends "res://scripts/tests/practice_switch.gd"
## R1's exit door: sealed until both stair lamps burn. Each lantern beside the door
## lights with one of them, so the player can see how far along they are.

const LAMPS: Array[StringName] = [Ids.R1_LAMP_STAIR, Ids.R1_LAMP_LEDGE]
const OakDoor := preload("res://scripts/world/oak_door.gd")

@export var door: OakDoor


func _ready() -> void:
	WorldState.flag_changed.connect(_refresh.unbind(2))
	WorldState.state_reset.connect(_refresh)
	_refresh()


func is_unsealed() -> bool:
	return LAMPS.all(WorldState.has_flag)


func _on_interact() -> void:
	if is_unsealed():
		super()


func _refresh() -> void:
	prompt = "Open door" if is_unsealed() else "Sealed: light both stair lamps"
	door.left_lit = WorldState.has_flag(LAMPS[0])
	door.right_lit = WorldState.has_flag(LAMPS[1])
