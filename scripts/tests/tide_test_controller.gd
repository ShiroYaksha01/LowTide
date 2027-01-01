extends Node
## Initialize room water immediately and animate gameplay changes from the Tide Anchor.

signal transition_started(high: bool)
signal change_refused(target: GameTypes.Tide)

const TidePool = preload("res://scripts/world/tide_pool.gd")

@export var tide_pool: TidePool

var is_changing := false


func _ready() -> void:
	if tide_pool.is_node_ready():
		tide_pool.initialize_tide(WorldState.tide)
	else:
		tide_pool.ready.connect(tide_pool.initialize_tide.bind(WorldState.tide), CONNECT_ONE_SHOT)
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
		Sound.play(&"refuse")
		change_refused.emit(target)
		return false
	# Heard here and not on tide_changed, which also fires when a room is entered.
	Sound.play(&"tide_rise" if target == GameTypes.Tide.HIGH else &"tide_drain")
	WorldState.tide = target
	return true


func _on_tide_changed(tide: GameTypes.Tide) -> void:
	if not is_inside_tree():
		# A detached source may be restored if destination initialization fails.
		return
	is_changing = true
	var high := tide == GameTypes.Tide.HIGH
	tide_pool.set_high_tide(high)
	transition_started.emit(high)


func _on_tide_settled(_high: bool) -> void:
	is_changing = false
