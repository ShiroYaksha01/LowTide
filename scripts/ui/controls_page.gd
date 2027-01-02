extends VBoxContainer
## Shared by the title and pause menus. Only intercept input while listening
## for a binding, before Godot's built-in button and focus handling.

signal back_requested

const Bindings = preload("res://scripts/ui/control_bindings.gd")
const GOLD := Color("#d8b878")
const INK := Color("#091a21dd")
const PAPER := Color("#fff4d6")
const HELP := "Select a binding to change it. Inputs already in use will swap."

var _buttons: Dictionary[StringName, Array] = {}
var _status: Label
var _action: StringName = &""
var _slot: int
var _captured: InputEvent
var _timeout: Timer


func _ready() -> void:
	name = "Controls"
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override(&"separation", 8)
	add_child(_label("C O N T R O L S", 30, PAPER))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 20)
	grid.add_theme_constant_override(&"v_separation", 4)
	add_child(grid)
	grid.add_child(_label("Action", 19, GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_label("Keyboard", 19, GOLD))
	grid.add_child(_label("Controller", 19, GOLD))
	for action: StringName in Bindings.LABELS:
		var label: Label = _label(Bindings.LABELS[action], 18, PAPER, HORIZONTAL_ALIGNMENT_LEFT)
		label.custom_minimum_size.x = 205
		grid.add_child(label)
		_buttons[action] = []
		grid.add_child(_cell(action, 0, 155))
		var pair: HBoxContainer = HBoxContainer.new()
		pair.add_theme_constant_override(&"separation", 8)
		grid.add_child(pair)
		var double: bool = InputMap.action_get_events(action).size() == 3
		pair.add_child(_cell(action, 1, 121 if double else 250))
		if double:
			pair.add_child(_cell(action, 2, 121))
	_status = _label(HELP, 16, GOLD)
	add_child(_status)
	var footer: HBoxContainer = HBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	footer.add_theme_constant_override(&"separation", 20)
	add_child(footer)
	var reset: Button = _button("Reset Defaults", 212, 38)
	reset.name = "ResetDefaults"
	reset.pressed.connect(_reset)
	footer.add_child(reset)
	var back: Button = _button("Back", 130, 38)
	back.pressed.connect(back_requested.emit)
	footer.add_child(back)
	_timeout = Timer.new()
	_timeout.one_shot = true
	_timeout.timeout.connect(_cancel)
	add_child(_timeout)
	InputPrompts.changed.connect(_refresh)
	_refresh()
	_buttons[&"player_left"][0].grab_focus()


func _label(caption: String, pixels: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label: Label = Label.new()
	label.text = caption
	label.horizontal_alignment = align
	label.add_theme_font_size_override(&"font_size", pixels)
	label.add_theme_color_override(&"font_color", color)
	return label


func _button(caption: String, width: int, height: int) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(width, height)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override(&"font_size", 20 if caption else 18)
	button.add_theme_color_override(&"font_color", GOLD if caption else Color("#e8d9ae"))
	for state: StringName in [&"normal", &"hover", &"focus", &"pressed"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		var active: bool = state != &"normal"
		box.bg_color = Color("#39504b") if active else INK
		box.border_color = GOLD if active else Color("#65847e")
		box.set_border_width_all(2 if active else 1)
		box.set_corner_radius_all(4)
		button.add_theme_stylebox_override(state, box)
		if active:
			button.add_theme_color_override("font_" + state + "_color", PAPER)
	button.pressed.connect(Sound.play.bind(&"ui_pick"))
	button.mouse_entered.connect(func() -> void:
		if _action == &"":
			button.grab_focus())
	return button


func _cell(action: StringName, slot: int, width: int) -> Button:
	var cell: Button = _button("", width, 29)
	cell.name = "%s_%d" % [action, slot]
	cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.expand_icon = true
	cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cell.pressed.connect(_listen.bind(action, slot))
	_buttons[action].append(cell)
	return cell


func _refresh() -> void:
	for action: StringName in _buttons:
		var events: Array[InputEvent] = InputMap.action_get_events(action)
		for slot: int in _buttons[action].size():
			var cell: Button = _buttons[action][slot]
			var caption: String
			var glyph: Texture2D
			if action == _action and slot == _slot:
				caption = "Press key" if slot == 0 else "Press input"
			elif slot < events.size():
				caption = InputPrompts.binding_text(events[slot])
				glyph = InputPrompts.binding_icon(events[slot])
			else:
				caption = "Unbound"
			cell.icon = glyph
			cell.text = "" if glyph else caption
			cell.tooltip_text = caption if glyph else ""
			cell.accessibility_name = "%s, %s, %s" % [Bindings.LABELS[action],
					"keyboard" if slot == 0 else "controller", caption]


func _reset() -> void:
	_status.text = InputPrompts.bindings.reset()


func _listen(action: StringName, slot: int) -> void:
	_action = action
	_slot = slot
	_timeout.start(12)
	var prompt: String = "Press a key" if slot == 0 else "Press a button, trigger or stick direction"
	_status.text = prompt + "    /    Esc or click to cancel"
	_refresh()


func _cancel() -> void:
	_timeout.stop()
	_action = &""
	_status.text = HELP
	_refresh()


func _input(event: InputEvent) -> void:
	# Swallow the release too. Interact otherwise opens the same cell again.
	if _captured != null and _captured.is_match(event):
		get_viewport().set_input_as_handled()
		if not event.is_pressed():
			_captured = null
		return
	if _action == &"":
		return
	get_viewport().set_input_as_handled()
	var cancel: bool = event.is_action_pressed(&"ui_cancel") and (_slot == 0 or not event is InputEventJoypadButton)
	if cancel or (event is InputEventMouseButton and event.pressed):
		_cancel()
		return
	var binding: InputEvent = InputPrompts.bindings.capture(event, _slot == 0)
	if binding == null:
		return
	_captured = binding
	var action: StringName = _action
	_cancel()
	_status.text = InputPrompts.bindings.bind_input(action, _slot, binding)
