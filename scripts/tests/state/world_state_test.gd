extends Node
## Headless contract tests for WorldState. Exit code 0 = pass, 1 = fail.
## Run: godot --headless --path . res://scenes/tests/world_state_test.tscn

const FixtureGate = preload("res://scripts/tests/state/fixture_gate.gd")
const ReleaseLever = preload("res://scenes/interactables/release_lever.tscn")

var _events: Array = []
var _checks := 0
var _failures := 0


func _ready() -> void:
	WorldState.tide_changed.connect(func(tide): _events.append(["tide", tide]))
	WorldState.flag_changed.connect(func(flag, value): _events.append(["flag", flag, value]))
	WorldState.ability_gained.connect(func(ability): _events.append(["ability", ability]))
	WorldState.checkpoint_changed.connect(
			func(room, spawn): _events.append(["checkpoint", room, spawn]))
	WorldState.state_reset.connect(func(): _events.append(["reset"]))

	for test in [
		_test_initial_values,
		_test_flags,
		_test_tide,
		_test_abilities,
		_test_checkpoint,
		_test_new_game,
		_test_gate_requirements,
		_test_reloaded_objects_match_state,
		_test_interaction,
		_test_r4_locks,
		_test_r2_to_r6_departure,
		_test_engine_and_ending,
		_test_gdd_walkthrough,
		_test_ids_are_unique,
	]:
		WorldState.new_game()
		_events.clear()
		test.call()

	print("WorldState tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 or _checks == 0 else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _test_initial_values() -> void:
	_check(WorldState.tide == GameTypes.Tide.LOW, "tide starts LOW")
	_check(not WorldState.has_flag(Ids.R3_LEVER_RELEASED), "flags start unset")
	_check(not WorldState.has_ability(Ids.DIVING_BELL), "abilities start unowned")
	_check(WorldState.checkpoint_room == Ids.R1, "checkpoint starts in R1")
	_check(WorldState.checkpoint_spawn == Ids.SPAWN_CHECKPOINT, "checkpoint spawn")


func _test_flags() -> void:
	var flag := Ids.R4_SWITCH_LOW
	WorldState.set_flag(flag)
	WorldState.set_flag(flag)
	_check(WorldState.has_flag(flag), "flag is set")
	_check(_events == [["flag", flag, true]], "setting twice emits one signal")

	_events.clear()
	WorldState.set_flag(flag, false)
	WorldState.set_flag(flag, false)
	_check(not WorldState.has_flag(flag), "flag is cleared")
	_check(_events == [["flag", flag, false]], "clearing twice emits one signal")


func _test_tide() -> void:
	WorldState.tide = GameTypes.Tide.LOW
	_check(_events.is_empty(), "setting the current tide emits nothing")
	WorldState.tide = GameTypes.Tide.HIGH
	_check(_events == [["tide", GameTypes.Tide.HIGH]], "tide change emits new value")


func _test_abilities() -> void:
	WorldState.gain_ability(Ids.DIVING_BELL)
	WorldState.gain_ability(Ids.DIVING_BELL)
	_check(WorldState.has_ability(Ids.DIVING_BELL), "ability owned")
	_check(_events == [["ability", Ids.DIVING_BELL]], "gaining twice emits one signal")


func _test_checkpoint() -> void:
	WorldState.set_checkpoint(Ids.R1, Ids.SPAWN_CHECKPOINT)
	_check(_events.is_empty(), "same checkpoint emits nothing")
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	_check(WorldState.checkpoint_room == Ids.R2, "checkpoint room stored")
	_check(_events == [["checkpoint", Ids.R2, Ids.SPAWN_CHECKPOINT]], "checkpoint signal")


func _test_new_game() -> void:
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.gain_ability(Ids.DIVING_BELL)
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	WorldState.tide = GameTypes.Tide.HIGH
	_events.clear()
	WorldState.new_game()
	_check(not WorldState.has_flag(Ids.R3_LEVER_RELEASED), "flags cleared")
	_check(not WorldState.has_ability(Ids.DIVING_BELL), "abilities cleared")
	_check(WorldState.checkpoint_room == Ids.R1, "checkpoint restored")
	_check(WorldState.tide == GameTypes.Tide.LOW, "tide restored")
	_check(_events == [["tide", GameTypes.Tide.LOW], ["reset"]], "reset is emitted last")


func _test_gate_requirements() -> void:
	var both: Array[StringName] = [Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH]
	for order in [[0, 1], [1, 0]]:
		WorldState.new_game()
		var gate := _make_gate(both)
		WorldState.set_flag(both[order[0]])
		_check(not gate.open, "gate closed with one of two flags")
		WorldState.set_flag(both[order[1]])
		_check(gate.open, "gate open with both flags")
		gate.free()

	var bell_gate := FixtureGate.new()
	bell_gate.required_abilities = [Ids.DIVING_BELL]
	add_child(bell_gate)
	_check(not bell_gate.open, "ability gate starts closed")
	WorldState.gain_ability(Ids.DIVING_BELL)
	_check(bell_gate.open, "ability gate opens")
	bell_gate.free()


func _test_reloaded_objects_match_state() -> void:
	# Other autoloads (including DevMenu) also watch flags. Count only the gate's contribution.
	var listeners: int = WorldState.flag_changed.get_connections().size()
	var needed: Array[StringName] = [Ids.R3_LEVER_RELEASED]
	var first := _make_gate(needed)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	first.free()
	var reloaded := _make_gate(needed)
	_check(reloaded.open, "reloaded object reads current state")
	_check(WorldState.flag_changed.get_connections().size() == listeners + 1,
			"only the live gate adds a listener")
	reloaded.free()
	_check(WorldState.flag_changed.get_connections().size() == listeners, "gate releases its listener")


func _test_interaction() -> void:
	var lever = ReleaseLever.instantiate()
	add_child(lever)
	_check(lever.can_interact() and not lever.released, "lever latched and usable at start")
	_check(lever.get_node("Status").text == "Latched", "lever displays Latched at start")
	lever.interact()
	lever.interact()
	_check(lever.released and not lever.can_interact(), "lever unusable once released")
	_check(lever.get_node("Status").text == "Released", "lever displays Released")
	_check(_events == [["flag", Ids.R3_LEVER_RELEASED, true]], "one signal per release")
	lever.free()

	var reloaded = ReleaseLever.instantiate()
	add_child(reloaded)
	_check(reloaded.released and not reloaded.can_interact(), "reloaded lever stays released")
	_check(reloaded.get_node("Status").text == "Released", "reloaded lever displays Released")
	WorldState.new_game()
	_check(not reloaded.released and reloaded.can_interact(), "new game latches lever")
	_check(reloaded.get_node("Status").text == "Latched", "new game updates lever display")
	reloaded.free()


## GDD section 11: either lock persists alone; both open the gate and shortcut.
func _test_r4_locks() -> void:
	var locks: Array[StringName] = [Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH]
	for first in [0, 1]:
		WorldState.new_game()
		_check(not Rules.are_r4_locks_open(), "locks start closed")
		WorldState.set_flag(locks[first])
		_check(not Rules.are_r4_locks_open(), "one lock is not enough")
		WorldState.set_flag(locks[1 - first])
		_check(Rules.are_r4_locks_open(), "both locks open the routes")
		WorldState.tide = GameTypes.Tide.HIGH
		WorldState.tide = GameTypes.Tide.LOW
		_check(Rules.are_r4_locks_open(), "routes stay open after tide changes")


## GDD section 10, R6: the entrance truth table.
func _test_r2_to_r6_departure() -> void:
	for has_bell in [false, true]:
		for tide in [GameTypes.Tide.LOW, GameTypes.Tide.HIGH]:
			WorldState.new_game()
			if has_bell:
				WorldState.gain_ability(Ids.DIVING_BELL)
			WorldState.tide = tide
			var expected: bool = has_bell and tide == GameTypes.Tide.HIGH
			_check(Rules.can_depart_r2_to_r6() == expected,
					"R6 entry with bell=%s tide=%s" % [has_bell, tide])


## GDD section 16: every switch combination, then the ending fires once.
func _test_engine_and_ending() -> void:
	var switches: Array[StringName] = [Ids.R7_SWITCH_A, Ids.R7_SWITCH_B, Ids.R7_SWITCH_C]
	for mask in 8:
		WorldState.new_game()
		for index in 3:
			if mask & (1 << index):
				WorldState.set_flag(switches[index])
		_check(Rules.is_engine_ready() == (mask == 7), "engine with mask %d" % mask)
		_check(Rules.can_trigger_ending() == (mask == 7), "ending with mask %d" % mask)

	_events.clear()
	WorldState.set_flag(Ids.ENDING_TRIGGERED)
	WorldState.set_flag(Ids.ENDING_TRIGGERED)
	_check(_events.size() == 1, "ending signals once")
	_check(Rules.is_engine_ready(), "engine stays completed")
	_check(not Rules.can_trigger_ending(), "ending cannot repeat")


## GDD section 20 paper walkthrough, as state changes only (no rooms or physics).
func _test_gdd_walkthrough() -> void:
	# R3 at Low Tide: release the log, raise the tide, cross to R4.
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.tide = GameTypes.Tide.HIGH
	# R4 arrival is Low: first switch, raise the crate, second switch.
	WorldState.tide = GameTypes.Tide.LOW
	WorldState.set_flag(Ids.R4_SWITCH_LOW)
	WorldState.tide = GameTypes.Tide.HIGH
	WorldState.set_flag(Ids.R4_SWITCH_HIGH)
	_check(Rules.are_r4_locks_open(), "walkthrough: R5 reachable")
	# R5: checkpoint and Diving Bell.
	WorldState.tide = GameTypes.Tide.LOW
	WorldState.set_checkpoint(Ids.R5, Ids.SPAWN_CHECKPOINT)
	WorldState.gain_ability(Ids.DIVING_BELL)
	# Back to R2 at Low Tide: the anchor is needed before R6.
	_check(not Rules.can_depart_r2_to_r6(), "walkthrough: R6 blocked at Low Tide")
	WorldState.tide = GameTypes.Tide.HIGH
	_check(Rules.can_depart_r2_to_r6(), "walkthrough: R6 open at High Tide")
	# R6 checkpoint, then R7 with a reset after one switch.
	WorldState.set_checkpoint(Ids.R6, Ids.SPAWN_CHECKPOINT)
	WorldState.tide = GameTypes.Tide.LOW
	WorldState.set_flag(Ids.R7_SWITCH_A)
	WorldState.tide = GameTypes.Tide.HIGH  # respawn applies the CP3 entry tide
	_check(WorldState.has_flag(Ids.R7_SWITCH_A), "walkthrough: switch survives reset")
	_check(WorldState.has_ability(Ids.DIVING_BELL), "walkthrough: bell survives reset")
	_check(WorldState.checkpoint_room == Ids.R6, "walkthrough: CP3 active")
	WorldState.set_flag(Ids.R7_SWITCH_B)
	WorldState.set_flag(Ids.R7_SWITCH_C)
	_check(Rules.can_trigger_ending(), "walkthrough: ending available")
	WorldState.set_flag(Ids.ENDING_TRIGGERED)
	_check(WorldState.has_flag(Ids.R3_LEVER_RELEASED), "walkthrough: R3 log still released")


func _test_ids_are_unique() -> void:
	var seen := {}
	var constants: Dictionary = (Ids as Script).get_script_constant_map()
	for constant_name in constants:
		var id: StringName = constants[constant_name]
		_check(not seen.has(id), "duplicate ID %s in %s" % [id, constant_name])
		seen[id] = true


func _make_gate(flags: Array[StringName]) -> Node:
	var gate := FixtureGate.new()
	gate.required_flags = flags
	add_child(gate)
	return gate
