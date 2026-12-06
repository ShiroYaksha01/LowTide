class_name ConditionalGate
extends StaticBody2D
## Opens when every configured requirement is satisfied by the current session.

@export var required_flags: Array[StringName] = []
@export var required_abilities: Array[StringName] = []

@onready var _blocker: CollisionShape2D = $Blocker
@onready var _panel: Polygon2D = $Panel


func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.ability_gained.connect(_on_ability_gained)
	WorldState.state_reset.connect(_apply_state)
	_apply_state()


func is_open() -> bool:
	return required_flags.all(WorldState.has_flag) and required_abilities.all(WorldState.has_ability)


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag in required_flags:
		_apply_state()


func _on_ability_gained(ability: StringName) -> void:
	if ability in required_abilities:
		_apply_state()


func _apply_state() -> void:
	var open := is_open()
	_blocker.set_deferred(&"disabled", open)
	_panel.visible = not open
