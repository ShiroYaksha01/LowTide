extends Node
## Autoload "WorldState": the only owner of session state. Nothing is saved to disk.
## Signals fire only when a value actually changes. Contract: docs/STATE_API.md

signal tide_changed(tide: GameTypes.Tide)
signal flag_changed(flag: StringName, value: bool)
signal ability_gained(ability: StringName)
signal checkpoint_changed(room_id: StringName, spawn_id: StringName)
## Everything was cleared. The caller reloads the starting room.
signal state_reset

## Written only by the tide controller, room transitions and respawn.
var tide: GameTypes.Tide = GameTypes.Tide.LOW:
	set(value):
		if value == tide:
			return
		tide = value
		tide_changed.emit(tide)

## Read-only outside this script; use set_checkpoint().
var checkpoint_room: StringName = Ids.R1
var checkpoint_spawn: StringName = Ids.SPAWN_CHECKPOINT

var _flags: Dictionary = {}
var _abilities: Dictionary = {}


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


func set_flag(flag: StringName, value := true) -> void:
	if has_flag(flag) == value:
		return
	if value:
		_flags[flag] = true
	else:
		_flags.erase(flag)
	flag_changed.emit(flag, value)


func has_ability(ability: StringName) -> bool:
	return _abilities.has(ability)


func gain_ability(ability: StringName) -> void:
	if has_ability(ability):
		return
	_abilities[ability] = true
	ability_gained.emit(ability)


func set_checkpoint(room_id: StringName, spawn_id: StringName) -> void:
	if room_id == checkpoint_room and spawn_id == checkpoint_spawn:
		return
	checkpoint_room = room_id
	checkpoint_spawn = spawn_id
	checkpoint_changed.emit(room_id, spawn_id)


## Restores every initial value, then emits state_reset.
func new_game() -> void:
	_flags.clear()
	_abilities.clear()
	checkpoint_room = Ids.R1
	checkpoint_spawn = Ids.SPAWN_CHECKPOINT
	tide = GameTypes.Tide.LOW
	state_reset.emit()
