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
# Each pair is the tile coordinate in the Xbox and PlayStation sheets.
const ICONS := {
	&"move": [Vector2i(6, 6), Vector2i(8, 6)],
	&"vertical": [Vector2i(6, 6), Vector2i(8, 6)],
	&"jump": [Vector2i(1, 4), Vector2i(3, 4)],
	&"slash": [Vector2i(3, 4), Vector2i(4, 4)],
	&"special": [Vector2i(6, 2), Vector2i(7, 2)],
	&"interact": [Vector2i(4, 4), Vector2i(1, 4)],
	&"grab": [Vector2i(5, 1), Vector2i(6, 1)],
	&"sprint": [Vector2i(6, 1), Vector2i(7, 1)],
	&"up": [Vector2i(2, 6), Vector2i(2, 6)],
	&"down": [Vector2i(4, 6), Vector2i(4, 8)],
}

var _device := -1
var _layout := Layout.KEYBOARD
var _textures: Dictionary[StringName, AtlasTexture] = {}


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_select_connected_joypad()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and _device >= 0:
		_select_device(-1)
	elif event is InputEventJoypadButton and event.pressed and event.device != _device:
		_select_device(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5 and event.device != _device:
		_select_device(event.device)


func keyboard_hint(hint: StringName) -> String:
	match hint:
		&"move":
			return "%s / %s" % [_keyboard_key(&"player_left"), _keyboard_key(&"player_right")]
		&"vertical":
			return "%s / %s" % [_keyboard_key(&"player_up"), _keyboard_key(&"player_down")]
	return _keyboard_key(ACTIONS.get(hint, hint))


func controller_icon(hint: StringName) -> Texture2D:
	if _layout == Layout.KEYBOARD or not ICONS.has(hint):
		return null
	if not _textures.has(hint):
		var atlas := AtlasTexture.new()
		var playstation := _layout == Layout.PLAYSTATION
		var tile: Vector2i = ICONS[hint][1 if playstation else 0]
		atlas.atlas = PLAYSTATION_SHEET if playstation else XBOX_SHEET
		atlas.region = Rect2i(tile * TILE_SIZE, TILE_SIZE)
		atlas.filter_clip = true
		_textures[hint] = atlas
	return _textures[hint]


func _keyboard_key(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
			if code == KEY_SHIFT and event.location == KEY_LOCATION_RIGHT:
				return "Right Shift"
			return OS.get_keycode_string(code)
	return ""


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
		_textures.clear()
		changed.emit()


func _controller_layout(device_name: String) -> Layout:
	var name_lower := device_name.to_lower()
	for family in ["playstation", "dualshock", "dualsense", "ps4", "ps5", "sony", "054c"]:
		if name_lower.contains(family):
			return Layout.PLAYSTATION
	return Layout.XBOX
