extends RefCounted
## Project events are ordered keyboard, controller, then a second controller
## direction for movement. Back to lamp has no controller event by default.

signal changed

const LABELS: Dictionary[StringName, String] = {
	&"player_left": "Move left",
	&"player_right": "Move right",
	&"player_up": "Up",
	&"player_down": "Down",
	&"player_jump": "Jump",
	&"player_sprint": "Run (hold) / Dash (tap)",
	&"player_hook": "Attack",
	&"player_special": "Lantern Flare (3 oil)",
	&"player_grab": "Grab",
	&"player_interact": "Interact",
	&"player_heal": "Heal (hold)",
	&"player_reset": "Back to lamp",
	&"pause": "Pause",
}

var path: String = "user://controls.cfg"


func load_saved() -> void:
	var config: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(path) and config.load(path) != OK:
		push_error("Cannot read " + path)
		return
	_apply(config)


func reset() -> String:
	return _save(ConfigFile.new(), "Default controls restored")


func _save(config: ConfigFile, message: String) -> String:
	if config.save(path) != OK:
		push_error("Cannot save " + path)
		return "Could not save controls"
	_apply(config)
	return message


func _apply(config: ConfigFile) -> void:
	for action: StringName in LABELS:
		var defaults: Array = ProjectSettings.get_setting("input/" + action).events
		Input.action_release(action)
		InputMap.action_erase_events(action)
		for slot: int in maxi(2, defaults.size()):
			if config.has_section_key(action, str(slot)):
				InputMap.action_add_event(action, config.get_value(action, str(slot)))
			elif slot < defaults.size():
				InputMap.action_add_event(action, defaults[slot])
	changed.emit()


## Store only the physical input, without transient modifiers, pressure or device ID.
func capture(event: InputEvent, keyboard: bool) -> InputEvent:
	if keyboard:
		if not event is InputEventKey or not event.pressed or event.echo:
			return null
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = event.physical_keycode if event.physical_keycode else event.keycode
		if key.physical_keycode in [KEY_NONE, KEY_UNKNOWN, KEY_QUOTELEFT]:
			return null
		key.location = event.location
		key.device = -1
		return key
	if event is InputEventJoypadButton and event.pressed:
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = event.button_index
		button.device = -1
		return button
	if event is InputEventJoypadMotion and absf(event.axis_value) >= 0.75:
		var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
		axis.axis = event.axis
		axis.axis_value = signf(event.axis_value)
		axis.device = -1
		return axis
	return null


func bind_input(action: StringName, slot: int, binding: InputEvent) -> String:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	var config: ConfigFile = ConfigFile.new()
	var message: String = LABELS[action] + " updated"
	for other: StringName in LABELS:
		var inputs: Array[InputEvent] = InputMap.action_get_events(other)
		for index: int in inputs.size():
			var current: InputEvent = inputs[index]
			if current.is_match(binding, true) and (other != action or index != slot):
				if slot >= events.size():
					return "Already used by %s. Choose a free input." % LABELS[other]
				current = events[slot]
				message = "Swapped %s and %s" % [LABELS[action], LABELS[other]]
			config.set_value(other, str(index), current)
	config.set_value(action, str(slot), binding)
	return _save(config, message)
