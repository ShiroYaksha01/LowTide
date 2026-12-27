class_name ConditionalGate
extends StaticBody2D
## Opens when every configured requirement is satisfied by the current session.

signal opened(trigger: StringName)

@export var required_flags: Array[StringName] = []
@export var required_abilities: Array[StringName] = []

@onready var _blocker: CollisionShape2D = $Blocker
@onready var _panel: Polygon2D = $Panel
@onready var _status: Label = $Status
@onready var _locks: HBoxContainer = $Locks
var _opening: Tween


func _ready() -> void:
	WorldLabel.apply(_status)
	for _index: int in required_flags.size() + required_abilities.size():
		var indicator: Label = Label.new()
		indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		indicator.add_theme_constant_override(&"outline_size", 5)
		_locks.add_child(indicator)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.ability_gained.connect(_on_ability_gained)
	WorldState.state_reset.connect(_apply_state)
	_apply_state()


func is_open() -> bool:
	return required_flags.all(WorldState.has_flag) and required_abilities.all(WorldState.has_ability)


func _on_flag_changed(flag: StringName, _value: bool) -> void:
	if flag in required_flags:
		_apply_state(flag)


func _on_ability_gained(ability: StringName) -> void:
	if ability in required_abilities:
		_apply_state(ability)


func _apply_state(trigger: StringName = &"") -> void:
	if _opening:
		_opening.kill()
		_opening = null
	var count: int = _refresh_locks()
	_panel.scale.y = 1.0
	var open: bool = is_open()
	if open and not trigger.is_empty():
		_status.text = "Opening"
		_opening = create_tween()
		_opening.tween_property(_panel, "scale:y", 0.0, 0.4)
		_opening.tween_callback(_finish_opening.bind(trigger))
		return
	_blocker.set_deferred(&"disabled", open)
	_show_passage(open)
	if not open:
		_status.text = "Locked %d/%d" % [count, _locks.get_child_count()]
		_status.modulate = Color("#ffd6a8")


func _refresh_locks() -> int:
	var count: int = 0
	for index: int in _locks.get_child_count():
		var is_flag: bool = index < required_flags.size()
		var key: StringName = required_flags[index] if is_flag else required_abilities[index - required_flags.size()]
		var active: bool = WorldState.has_flag(key) if is_flag else WorldState.has_ability(key)
		var title: String = str(index + 1)
		match key:
			Ids.R4_SWITCH_LOW: title = "Low"
			Ids.R4_SWITCH_HIGH: title = "High"
			Ids.DIVING_BELL: title = "Bell"
		var indicator: Label = _locks.get_child(index) as Label
		indicator.text = ("[x] " if active else "[ ] ") + title
		indicator.modulate = Color("#8ff0be") if active else Color("#ffd6a8")
		if active:
			count += 1

	return count


func _finish_opening(trigger: StringName) -> void:
	_opening = null
	# This idle tween callback runs outside physics queries. Listeners can cross immediately.
	_blocker.disabled = true
	_show_passage(true)
	opened.emit(trigger)


func _show_passage(open: bool) -> void:
	_panel.visible = not open
	if open:
		_status.text = "Open"
		_status.modulate = Color("#8ff0be")


func is_passage_on_screen() -> bool:
	var passage: Rect2 = Rect2(-16, -160, 32, 160)
	return get_viewport_rect().intersects(get_global_transform_with_canvas() * passage)
