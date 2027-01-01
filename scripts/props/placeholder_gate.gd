extends StaticBody2D

@export var required_flags: Array[StringName] = []
@export var require_diving_bell := false
@export var require_high_tide := false

@onready var _collider: CollisionShape2D = $Collider
@onready var _door: Polygon2D = $Door
@onready var _trim: Line2D = $Trim
@onready var _status: Label = $Status


func _ready() -> void:
	WorldLabel.apply(_status)
	WorldState.flag_changed.connect(_on_state_changed_two)
	WorldState.ability_gained.connect(_on_state_changed_one)
	WorldState.tide_changed.connect(_on_state_changed_one)
	WorldState.state_reset.connect(_update_gate)
	_update_gate()


func is_open() -> bool:
	for flag in required_flags:
		if flag != &"" and not WorldState.has_flag(flag):
			return false
	if require_diving_bell and not WorldState.has_ability(Ids.DIVING_BELL):
		return false
	if require_high_tide and WorldState.tide != GameTypes.Tide.HIGH:
		return false
	return true


func _on_state_changed_one(_arg: Variant) -> void:
	_update_gate()


func _on_state_changed_two(_a: Variant, _b: Variant) -> void:
	_update_gate()


func _update_gate() -> void:
	var open := is_open()
	_collider.set_deferred(&"disabled", open)
	_door.color = Color(0.18, 0.44, 0.36, 0.25) if open else Color(0.28, 0.16, 0.16, 1.0)
	_trim.default_color = Color("#6be0a6") if open else Color("#e06854")
	_status.text = "Open" if open else "Locked Gate"
	_status.add_theme_color_override(&"font_color", Color("#8ff0be") if open else Color("#f28b7c"))
