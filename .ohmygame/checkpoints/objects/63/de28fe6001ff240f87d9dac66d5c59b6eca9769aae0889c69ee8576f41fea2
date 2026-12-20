extends Node
## Test stand-in for a reacting object (the real gate is LT-050).

var required_flags: Array[StringName] = []
var required_abilities: Array[StringName] = []
var open := false


func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.ability_gained.connect(_on_ability_gained)
	_apply()


func _on_flag_changed(_flag: StringName, _value: bool) -> void:
	_apply()


func _on_ability_gained(_ability: StringName) -> void:
	_apply()


func _apply() -> void:
	open = required_flags.all(WorldState.has_flag) \
			and required_abilities.all(WorldState.has_ability)
