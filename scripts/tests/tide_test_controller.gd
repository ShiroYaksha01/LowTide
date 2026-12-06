extends Node
## Drives a prototype pool in the test scenes using the Tide Anchor contract.

signal transition_started(high: bool)

const TidePool = preload("res://scripts/world/tide_pool.gd")

@export var tide_pool: TidePool

var is_changing := false


func _ready() -> void:
	# Both test scenes load with their prototype pool already at Low Tide.
	WorldState.tide = GameTypes.Tide.LOW
	WorldState.tide_changed.connect(_on_tide_changed)
	tide_pool.tide_settled.connect(_on_tide_settled)


func request_toggle() -> bool:
	if is_changing:
		return false
	WorldState.tide = GameTypes.Tide.HIGH if WorldState.tide == GameTypes.Tide.LOW else GameTypes.Tide.LOW
	return true


func _on_tide_changed(tide: GameTypes.Tide) -> void:
	is_changing = true
	var high := tide == GameTypes.Tide.HIGH
	tide_pool.set_high_tide(high)
	transition_started.emit(high)


func _on_tide_settled(_high: bool) -> void:
	is_changing = false
