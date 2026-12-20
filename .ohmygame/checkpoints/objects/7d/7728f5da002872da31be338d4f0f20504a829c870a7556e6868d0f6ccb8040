class_name FlagSwitch
extends Interactable
## Sets one session flag. Configure each independent switch with its own Ids flag.

enum TideRequirement { ANY = -1, LOW = GameTypes.Tide.LOW, HIGH = GameTypes.Tide.HIGH }

@export var flag: StringName
@export var required_tide: TideRequirement = TideRequirement.ANY

@onready var _button: Polygon2D = $Button


func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func can_interact() -> bool:
	return not flag.is_empty() and not WorldState.has_flag(flag) \
			and (required_tide == TideRequirement.ANY or int(required_tide) == WorldState.tide)


func _on_interact() -> void:
	WorldState.set_flag(flag)


func _on_flag_changed(changed_flag: StringName, _value: bool) -> void:
	if changed_flag == flag:
		_update_presentation()


func _update_presentation() -> void:
	var active := WorldState.has_flag(flag)
	_button.position.y = 6.0 if active else 0.0
	_button.color = Color("#ffc38a") if active else Color("#6c7c7e")
