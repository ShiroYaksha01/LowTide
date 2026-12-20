extends Node
## Drives a prototype pool in the test scenes using the Tide Anchor contract.

signal transition_started(high: bool)
signal change_refused(target: GameTypes.Tide)

const TidePool = preload("res://scripts/world/tide_pool.gd")

@export var tide_pool: TidePool

var is_changing := false


func _ready() -> void:
	# Both test scenes load with their prototype pool already at Low Tide.
	WorldState.tide = GameTypes.Tide.LOW
	WorldState.tide_changed.connect(_on_tide_changed)
	tide_pool.tide_settled.connect(_on_tide_settled)


func can_change_tide(target: GameTypes.Tide) -> bool:
	if is_changing:
		return false
	for blocker in get_tree().get_nodes_in_group(&"tide_blockers"):
		if is_instance_valid(blocker) and blocker.has_method(&"can_change_tide"):
			if not bool(blocker.call(&"can_change_tide", target)):
				return false
	return true


func request_toggle() -> bool:
	if is_changing:
		return false
	var target := GameTypes.Tide.HIGH if WorldState.tide == GameTypes.Tide.LOW else GameTypes.Tide.LOW
	if not can_change_tide(target):
		change_refused.emit(target)
		return false
	WorldState.tide = target
	return true


func _on_tide_changed(tide: GameTypes.Tide) -> void:
	is_changing = true
	var high := tide == GameTypes.Tide.HIGH
	tide_pool.set_high_tide(high)
	transition_started.emit(high)


func _on_tide_settled(_high: bool) -> void:
	is_changing = false
