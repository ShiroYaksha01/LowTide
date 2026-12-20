extends Node2D
## Run with: godot --headless --path . res://scenes/tests/switch_gate_test.tscn

const GATE_SCENE := preload("res://scenes/interactables/conditional_gate.tscn")
const SWITCH_SCENE := preload("res://scenes/interactables/flag_switch.tscn")

var _checks := 0
var _failures := 0

@onready var _low_switch: FlagSwitch = $LowSwitch
@onready var _high_switch: FlagSwitch = $HighSwitch
@onready var _gate: ConditionalGate = $Gate
@onready var _player: CharacterBody2D = $Player


func _ready() -> void:
	await _test_lock_order(_low_switch, _high_switch, GameTypes.Tide.LOW)
	await _test_lock_order(_high_switch, _low_switch, GameTypes.Tide.HIGH)
	await _test_loaded_state()
	print("Switch and gate tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_lock_order(first: FlagSwitch, second: FlagSwitch, first_tide: GameTypes.Tide) -> void:
	var second_tide := GameTypes.Tide.HIGH if first_tide == GameTypes.Tide.LOW else GameTypes.Tide.LOW
	WorldState.new_game()
	await _expect_gate(false, "neither switch active")
	await _expect_passage(false)
	WorldState.set_flag(Ids.R3_LEVER_RELEASED)
	WorldState.tide = second_tide
	await _press_switch(first)
	_check(not WorldState.has_flag(first.flag), "wrong tide blocks %s" % first.name)
	await _expect_gate(false, "unrelated flag and wrong tide")

	WorldState.tide = first_tide
	await _press_switch(first)
	_check(WorldState.has_flag(first.flag), "player activates %s" % first.name)
	_check(not WorldState.has_flag(second.flag), "the second switch has its own flag")
	_check(not first.can_interact(), "activated switch cannot be used again")
	await _expect_gate(false, "only %s active" % first.name)

	WorldState.tide = second_tide
	await _press_switch(second)
	_check(WorldState.has_flag(second.flag), "player activates %s" % second.name)
	await _expect_gate(true, "both switches active")
	await _expect_passage(true)
	WorldState.tide = first_tide
	await _expect_gate(true, "tide changes after opening")
	WorldState.set_flag(first.flag, false)
	await _expect_gate(false, "required flag cleared")
	_check(first.can_interact(), "cleared switch can be activated again")


func _test_loaded_state() -> void:
	WorldState.new_game()
	WorldState.set_flag(Ids.R4_SWITCH_LOW)
	WorldState.set_flag(Ids.R4_SWITCH_HIGH)
	var reloaded := GATE_SCENE.instantiate() as ConditionalGate
	reloaded.required_flags = [Ids.R4_SWITCH_LOW, Ids.R4_SWITCH_HIGH]
	add_child(reloaded)
	var switch_copy := SWITCH_SCENE.instantiate() as FlagSwitch
	switch_copy.flag = Ids.R4_SWITCH_LOW
	add_child(switch_copy)
	await get_tree().physics_frame
	_check(reloaded.is_open() and reloaded.get_node("Blocker").disabled, "new gate reads existing flags")
	_check(not switch_copy.can_interact(), "new switch reads existing flag")
	var ability_gate := GATE_SCENE.instantiate() as ConditionalGate
	ability_gate.required_flags = [Ids.R4_SWITCH_LOW]
	ability_gate.required_abilities = [Ids.DIVING_BELL]
	add_child(ability_gate)
	_check(not ability_gate.is_open(), "gate also requires the configured ability")
	WorldState.gain_ability(Ids.DIVING_BELL)
	await get_tree().physics_frame
	_check(ability_gate.is_open() and ability_gate.get_node("Blocker").disabled,
			"ability gain satisfies the final requirement")
	WorldState.new_game()
	await _expect_gate(false, "new game clears both flags")
	_check(not ability_gate.is_open() and not ability_gate.get_node("Blocker").disabled,
			"new game closes the ability gate")
	WorldState.tide = GameTypes.Tide.HIGH
	_check(switch_copy.can_interact(), "unrestricted switch can activate at high tide after reset")
	switch_copy.interact()
	_check(WorldState.has_flag(Ids.R4_SWITCH_LOW), "unrestricted switch sets its flag")
	reloaded.queue_free()
	ability_gate.queue_free()
	switch_copy.queue_free()


func _press_switch(target: FlagSwitch) -> void:
	_player.position = target.position + Vector2(30, 0)
	_player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press(&"player_interact")
	await get_tree().physics_frame
	Input.action_release(&"player_interact")
	await get_tree().create_timer(0.8).timeout


func _expect_gate(expected_open: bool, scenario: String) -> void:
	await get_tree().physics_frame
	_check(_gate.is_open() == expected_open, "gate state: " + scenario)
	_check(_gate.get_node("Blocker").disabled == expected_open, "gate collider: " + scenario)
	_check(_gate.get_node("Panel").visible != expected_open, "gate panel: " + scenario)


func _expect_passage(expected_open: bool) -> void:
	_player.position = Vector2(300, 240)
	_player.velocity = Vector2.ZERO
	Input.action_press(&"player_right")
	for frame in 36:
		await get_tree().physics_frame
	Input.action_release(&"player_right")
	var reached_gate := _player.position.x > _gate.position.x - 50.0
	var passed_gate := _player.position.x > _gate.position.x
	_check(reached_gate and passed_gate == expected_open, "player passage matches gate state")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)
