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
		_test_r3_to_r2_progression,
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
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	WorldState.gain_ability(Ids.DIVING_BELL)
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	WorldState.tide = GameTypes.Tide.HIGH
	_events.clear()
	WorldState.new_game()
	_check(not WorldState.has_flag(Ids.R3_HANDLE_COLLECTED), "flags cleared")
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
	var needed: Array[StringName] = [Ids.R3_LEVER_RELEASED]
	var first := _make_gate(needed)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	first.free()
	var reloaded := _make_gate(needed)
	_check(reloaded.open, "reloaded object reads current state")
	# A freed listener must not stay connected.
	_check(WorldState.flag_changed.get_connections().size() == 2,
			"only the test and the live object listen")
	reloaded.free()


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


## State sequence of the LT-009 design: handle, tide, return to R2, open the gate.
func _test_r3_to_r2_progression() -> void:
	var installed: Array[StringName] = [Ids.R3_HANDLE_INSTALLED]
	var tide_control := _make_gate(installed)
	WorldState.set_flag(Ids.R3_HANDLE_COLLECTED)
	_check(not tide_control.open, "collected handle alone does not enable the control")
	WorldState.set_flag(Ids.R3_HANDLE_INSTALLED)
	_check(tide_control.open, "installed handle enables the control")
	WorldState.tide = GameTypes.Tide.HIGH
	tide_control.free()

	# Entering another room resets the tide to the spawn's entry tide.
	WorldState.tide = GameTypes.Tide.LOW
	_check(WorldState.has_flag(Ids.R3_HANDLE_INSTALLED), "handle stays installed")

	var sigil: Array[StringName] = [Ids.R4_SIGIL_COLLECTED]
	var tide_gate := _make_gate(sigil)
	_check(not tide_gate.open, "R2 gate cannot be opened without the sigil")
	WorldState.set_flag(Ids.R4_SIGIL_COLLECTED)
	_check(tide_gate.open, "R2 gate can be opened with the sigil")
	WorldState.set_flag(Ids.R2_TIDE_GATE_OPENED)
	_check(WorldState.has_flag(Ids.R2_TIDE_GATE_OPENED), "opened gate is remembered")
	tide_gate.free()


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
