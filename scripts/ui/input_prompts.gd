extends Node

signal changed

enum Layout { KEYBOARD, XBOX, PLAYSTATION }

const XBOX_SHEET := preload("res://sprite/prompt/icons_xbox_without_outline_colored.png")
const PLAYSTATION_SHEET := preload("res://sprite/prompt/icons_ps4_without_outline_colored.png")
const TILE_SIZE := Vector2i(16, 16)
const ACTIONS := {
	&"jump": &"player_jump",
	&"slash": &"player_hook",
	&"special": &"player_special",
	&"interact": &"player_interact",
	&"grab": &"player_grab",
	&"sprint": &"player_sprint",
	&"up": &"player_up",
	&"down": &"player_down",
}
const Bindings = preload("res://scripts/ui/control_bindings.gd")
const BUTTONS := ["A", "B", "X", "Y", "View", "Guide", "Start", "LS", "RS",
	"LB", "RB", "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right",
	"Misc", "Paddle 1", "Paddle 2", "Paddle 3", "Paddle 4", "Touchpad"]
const PS_BUTTONS := ["Cross", "Circle", "Square", "Triangle", "Share", "PS", "Options",
	"L3", "R3", "L1", "R1"]
# Tile coordinates by physical input, in Xbox and PlayStation order.
const ICONS := {
	"A": [Vector2i(1, 4), Vector2i(3, 4)],
	"B": [Vector2i(2, 4), Vector2i(2, 4)],
	"X": [Vector2i(3, 4), Vector2i(4, 4)],
	"Y": [Vector2i(4, 4), Vector2i(1, 4)],
	"LB": [Vector2i(5, 2), Vector2i(6, 2)],
	"RB": [Vector2i(6, 2), Vector2i(7, 2)],
	"LT": [Vector2i(5, 1), Vector2i(6, 1)],
	"RT": [Vector2i(6, 1), Vector2i(7, 1)],
	"Stick": [Vector2i(6, 6), Vector2i(8, 6)],
}
const BINDING_ICONS := {
	"View": [Vector2i(3, 3), Vector2i(4, 2)],
	"Guide": [Vector2i(3, 2), Vector2i(3, 2)],
	"Start": [Vector2i(4, 3), Vector2i(3, 3)],
	"LS": [Vector2i(7, 7), Vector2i(7, 7)],
	"RS": [Vector2i(8, 8), Vector2i(8, 8)],
	"Right Stick": [Vector2i(8, 6), Vector2i(9, 7)],
	"D-pad Up": [Vector2i(2, 6), Vector2i(1, 7)],
	"D-pad Down": [Vector2i(4, 6), Vector2i(5, 7)],
	"D-pad Left": [Vector2i(1, 7), Vector2i(6, 8)],
	"D-pad Right": [Vector2i(3, 7), Vector2i(3, 7)],
	"Up": [Vector2i(7, 3), Vector2i(6, 4)],
	"Down": [Vector2i(7, 5), Vector2i(6, 6)],
	"Left": [Vector2i(6, 4), Vector2i(5, 5)],
	"Right": [Vector2i(8, 4), Vector2i(7, 5)],
}
const PAIRS := {&"move": [&"player_left", &"player_right"], &"vertical": [&"player_up", &"player_down"]}

var bindings: Bindings = Bindings.new()
var _device := -1
var _layout := Layout.KEYBOARD
var _pad_layout: Layout = Layout.XBOX
var _textures: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# Keep menu navigation available even when Interact is moved to an axis.
	# The project only supplies keyboard events for Accept and Cancel.
	for action: StringName in [&"ui_accept", &"ui_cancel"]:
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_A if action == &"ui_accept" else JOY_BUTTON_B
		button.device = -1
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)
	bindings.changed.connect(_refresh)
	bindings.load_saved()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_select_connected_joypad()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and _device >= 0:
		_select_device(-1)
	elif event is InputEventJoypadButton and event.pressed and event.device != _device:
		_select_device(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5 and event.device != _device:
		_select_device(event.device)


func _refresh() -> void:
	_textures.clear()
	changed.emit()


func keyboard_hint(hint: StringName) -> String:
	return _hint(hint, false)


func hint_text(hint: StringName) -> String:
	return _hint(hint, _layout != Layout.KEYBOARD)


func _hint(hint: StringName, pad: bool) -> String:
	if PAIRS.has(hint):
		return "%s / %s" % [_hint(PAIRS[hint][0], pad), _hint(PAIRS[hint][1], pad)]
	var action: StringName = ACTIONS.get(hint, hint)
	var inputs: Array[InputEvent] = InputMap.action_get_events(action)
	return binding_text(inputs[1 if pad and inputs.size() > 1 else 0])


func binding_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var side: String = ""
		if event.location == KEY_LOCATION_RIGHT:
			side = "Right "
		elif event.location == KEY_LOCATION_LEFT:
			side = "Left "
		return side + OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
	return _pad_text(event, _pad_layout == Layout.PLAYSTATION)


func _pad_text(event: InputEvent, ps: bool) -> String:
	if event is InputEventJoypadButton:
		var index: int = event.button_index
		if ps and index < PS_BUTTONS.size():
			return PS_BUTTONS[index]
		return BUTTONS[index] if index < BUTTONS.size() else "Button %d" % index
	var axis: InputEventJoypadMotion = event
	if axis.axis == JOY_AXIS_TRIGGER_LEFT:
		return "L2" if ps else "LT"
	if axis.axis == JOY_AXIS_TRIGGER_RIGHT:
		return "R2" if ps else "RT"
	var stick: String = "LS " if axis.axis < JOY_AXIS_RIGHT_X else "RS "
	if axis.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]:
		return stick + ("Right" if axis.axis_value > 0 else "Left")
	return stick + ("Down" if axis.axis_value > 0 else "Up")


func controller_icon(hint: StringName) -> Texture2D:
	if _layout == Layout.KEYBOARD:
		return null
	var code: String
	if PAIRS.has(hint):
		for action: StringName in PAIRS[hint]:
			var defaults: Array = ProjectSettings.get_setting("input/" + action).events
			if not InputMap.action_has_event(action, defaults[2]):
				return null
		code = "Stick"
	else:
		var inputs: Array[InputEvent] = InputMap.action_get_events(ACTIONS.get(hint, hint))
		if inputs.size() < 2:
			return null
		code = _pad_text(inputs[1], false)
	if not ICONS.has(code):
		return null
	return _binding_glyph(code)


func binding_icon(event: InputEvent) -> Texture2D:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return null
	var code: String = _pad_text(event, false)
	if ICONS.has(code) or BINDING_ICONS.has(code):
		return _binding_glyph(code)
	if event is InputEventJoypadMotion:
		if not _textures.has(code):
			var stick_code: String = "Stick" if code.begins_with("LS ") else "Right Stick"
			var stick: Image = _binding_glyph(stick_code).get_image()
			var arrow: Image = _binding_glyph(code.substr(3)).get_image()
			var pair: Image = Image.create_empty(TILE_SIZE.x * 2, TILE_SIZE.y, false, stick.get_format())
			pair.blit_rect(stick, Rect2i(Vector2i.ZERO, TILE_SIZE), Vector2i.ZERO)
			pair.blit_rect(arrow, Rect2i(Vector2i.ZERO, TILE_SIZE), Vector2i(TILE_SIZE.x, 0))
			_textures[code] = ImageTexture.create_from_image(pair)
		return _textures[code]
	return null


func _binding_glyph(code: String) -> Texture2D:
	if _textures.has(code):
		return _textures[code]
	var atlas: AtlasTexture = AtlasTexture.new()
	var playstation: bool = _pad_layout == Layout.PLAYSTATION
	var tiles: Array = ICONS[code] if ICONS.has(code) else BINDING_ICONS[code]
	var tile: Vector2i = tiles[1 if playstation else 0]
	var region_size: Vector2i = TILE_SIZE
	if playstation and code in ["Start", "View"]:
		region_size.x *= 2
	atlas.atlas = PLAYSTATION_SHEET if playstation else XBOX_SHEET
	atlas.region = Rect2i(tile * TILE_SIZE, region_size)
	atlas.filter_clip = true
	_textures[code] = atlas
	return atlas


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected and _device < 0:
		_select_device(device)
	elif not connected and _device == device:
		_select_connected_joypad(device)


func _select_connected_joypad(exclude := -1) -> void:
	for device in Input.get_connected_joypads():
		if device != exclude:
			_select_device(device)
			return
	_select_device(-1)


func _select_device(device: int) -> void:
	_device = device
	var layout := Layout.KEYBOARD if device < 0 else _controller_layout(Input.get_joy_name(device))
	if layout != _layout:
		_layout = layout
		if device >= 0:
			_pad_layout = layout
		_refresh()


func _controller_layout(device_name: String) -> Layout:
	var name_lower := device_name.to_lower()
	for family in ["playstation", "dualshock", "dualsense", "ps4", "ps5", "sony", "054c"]:
		if name_lower.contains(family):
			return Layout.PLAYSTATION
	return Layout.XBOX
