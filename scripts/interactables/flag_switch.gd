class_name FlagSwitch
extends Interactable
## Sets one session flag. Configure each independent switch with its own Ids flag.

enum TideRequirement { ANY = -1, LOW = GameTypes.Tide.LOW, HIGH = GameTypes.Tide.HIGH }

@export var flag: StringName
@export var required_tide: TideRequirement = TideRequirement.ANY
@export var linked_gate: ConditionalGate

@onready var _button: Polygon2D = $Button
@onready var _indicator: Polygon2D = $Indicator
@onready var _status: Label = $Status
var _confirmation: Tween


func _ready() -> void:
	if linked_gate:
		linked_gate.opened.connect(_on_gate_opened)
	WorldState.tide_changed.connect(_on_tide_changed)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.state_reset.connect(_update_presentation)
	_update_presentation()


func can_interact() -> bool:
	return not flag.is_empty() and not WorldState.has_flag(flag) \
			and (required_tide == TideRequirement.ANY or int(required_tide) == WorldState.tide)


func _on_interact() -> void:
	WorldState.set_flag(flag)


func _on_flag_changed(changed_flag: StringName, _value: bool) -> void:
	if changed_flag == flag or (_confirmation and (not is_instance_valid(linked_gate) or not linked_gate.is_open())):
		_update_presentation()


func _on_tide_changed(_tide: GameTypes.Tide) -> void:
	if not WorldState.has_flag(flag):
		_update_presentation()


func _on_gate_opened(trigger: StringName) -> void:
	if trigger != flag or linked_gate.is_passage_on_screen():
		return
	_status.text = "Gate Open\nActivated"
	_confirmation = create_tween()
	_confirmation.tween_interval(1.5)
	_confirmation.tween_callback(_update_presentation)


func _update_presentation() -> void:
	if _confirmation:
		_confirmation.kill()
		_confirmation = null
	var active: bool = WorldState.has_flag(flag)
	_button.position.y = 6.0 if active else 0.0
	_indicator.rotation_degrees = 90.0 if active else 0.0
	if active:
		_status.text = "Activated"
		_indicator.color = Color("#8ff0be")
	elif flag.is_empty():
		_status.text = ""
		_indicator.color = Color("#6c7c7e")
	elif not can_interact():
		_status.text = "Need High Tide" if required_tide == TideRequirement.HIGH else "Need Low Tide"
		_indicator.color = Color("#f28b7c")
	else:
		_status.text = "Ready"
		_indicator.color = Color("#ffd6a8")
	_button.color = _indicator.color
	_status.modulate = _indicator.color
