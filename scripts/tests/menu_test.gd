extends Node
## Title and pause menus, driven with real input. Run scenes/tests/menu_test.tscn.

const TITLE := "res://scenes/ui/title_menu.tscn"
const ControlsPage = preload("res://scripts/ui/controls_page.gd")
const VolumeRow = preload("res://scripts/ui/volume_row.gd")

var _checks := 0
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	var original: String = InputPrompts.bindings.path
	InputPrompts.bindings.path = "user://menu_test_controls.cfg"
	InputPrompts.bindings.reset()
	# Stop being the current scene, so changing scenes does not free the test.
	tree.current_scene = null
	_check(ProjectSettings.get_setting("application/run/main_scene") == TITLE, "starts at the title")

	WorldState.set_flag(Ids.R2_CHEST_OPENED)
	WorldState.set_flag(Ids.R1_PAGE)
	tree.change_scene_to_file(TITLE)
	await _wait(5)
	_check(_focused() == "New Game", "New Game is focused")
	await _tap(&"pause")
	_check(not tree.paused, "the title cannot be paused")
	await _tap(&"player_down")
	_check(_focused() == "Controls", "S moves down the list")
	await _tap(&"player_interact")
	await _test_controls(tree.current_scene.get_node("Menu/Controls"))
	await _tap(&"ui_cancel")
	_check(_focused() == "New Game", "Esc leaves Controls")
	await _test_sound_page()

	await _tap(&"player_interact")
	await _wait(45)
	var room := tree.current_scene
	_check(room is TransitionRoom, "New Game loads a room")
	_check(not WorldState.has_flag(Ids.R1_PAGE), "New Game clears flags")
	_check(not WorldState.has_flag(Ids.R2_CHEST_OPENED), "New Game closes the hub chest")
	var intro := false
	for child in room.get_children():
		intro = intro or (child is CanvasLayer and child.layer == 10)
	_check(intro, "the story opening is showing")
	await _tap(&"player_interact")
	await _wait(5)

	await _tap(&"pause")
	_check(PauseMenu.is_open() and tree.paused, "Esc pauses the room")
	_check(_focused() == "Resume", "Resume is focused")
	await _tap(&"player_down")
	await _tap(&"player_down")
	await _tap(&"player_interact")
	var page: ControlsPage = PauseMenu.find_child("Controls", true, false)
	await _select(page, "pause_0")
	await _key(KEY_P)
	_check(tree.paused and _focused() == "P", "rebinding pause keeps the game paused")
	await _key(KEY_ESCAPE)
	await _key(KEY_P)
	_check(not tree.paused, "custom pause resumes gameplay")
	await _key(KEY_P)
	_check(tree.paused, "custom pause opens the menu")
	InputPrompts.bindings.reset()
	await _test_sound_page(true)
	await _tap(&"pause")
	_check(not PauseMenu.is_open() and not tree.paused, "Esc resumes")
	await _tap(&"pause")
	await _tap(&"ui_cancel")
	_check(not tree.paused, "cancel also resumes")

	var player: Node2D = room.player
	var start := player.global_position
	player.global_position = start + Vector2(300.0, -40.0)
	await _tap(&"pause")
	await _tap(&"player_down")
	_check(_focused() == "Back to lamp", "Back to lamp is second")
	await _tap(&"player_interact")
	await _wait(20)
	_check(not tree.paused and tree.current_scene != room, "Back to lamp reloads the room")

	await _tap(&"pause")
	for step in 5:
		await _tap(&"player_down")
	_check(_focused() == "Quit to title", "Quit to title is last")
	await _tap(&"player_interact")
	await _wait(45)
	_check(tree.current_scene.scene_file_path == TITLE and not tree.paused, "back at the title")

	DirAccess.remove_absolute(InputPrompts.bindings.path)
	InputPrompts.bindings.path = original
	InputPrompts.bindings.load_saved()
	print("Menu tests: %d checks, %d failed" % [_checks, _failures])
	tree.quit(1 if _failures else 0)


func _test_controls(page: ControlsPage) -> void:
	_check(_focused() == "A", "Interact opens the keyboard column")
	var jump: Button = page.find_child("player_jump_1", true, false)
	var dpad: Button = page.find_child("player_left_1", true, false)
	var stick: Button = page.find_child("player_left_2", true, false)
	_check(jump.icon is AtlasTexture and jump.text.is_empty() and jump.tooltip_text == "A"
			and (jump.icon as AtlasTexture).region.position == Vector2(16, 64),
			"the default jump shows its Xbox face button before any controller input")
	_check(dpad.icon is AtlasTexture and (dpad.icon as AtlasTexture).region.position == Vector2(16, 112)
			and stick.icon != null and stick.tooltip_text == "LS Left",
			"D-pad and analog movement show distinct glyphs")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(_focused() == "D-pad Left", "D-pad reaches the controller column")
	await _pad(JOY_BUTTON_A)
	_check(_focused() == "Press input" and dpad.icon == null, "capture replaces the glyph with text")
	await _key(KEY_ESCAPE)
	_check(_focused() == "D-pad Left" and dpad.icon != null, "Escape restores the glyph without closing Controls")
	await _select(page, "player_grab_0")
	await _key(KEY_SHIFT, KEY_LOCATION_LEFT)
	_check(InputPrompts.keyboard_hint(&"grab") == "Left Shift" and InputPrompts.keyboard_hint(&"jump") == "Right Shift",
			"left and right modifiers stay distinct")
	await _select(page, "player_jump_0")
	await _pad(JOY_BUTTON_X)
	await _key(KEY_J)
	_check(InputPrompts.keyboard_hint(&"jump") == "J" and _focused() == "J",
			"keyboard capture ignores pad and updates jump prompt")
	await _select(page, "player_hook_0")
	await _key(KEY_J)
	_check(InputPrompts.keyboard_hint(&"jump") == "Slash" and InputPrompts.keyboard_hint(&"slash") == "J",
			"duplicate keys swap")
	await _select(page, "player_interact_0")
	await _key(KEY_K)
	_check(_focused() == "K", "Interact release does not reopen capture")
	await _select(page, "player_jump_1")
	await _axis(JOY_AXIS_RIGHT_X, 0.2)
	await _pad(JOY_BUTTON_X)
	_check(_focused() == "X" and jump.icon is AtlasTexture
			and (jump.icon as AtlasTexture).region.position == Vector2(48, 64)
			and InputPrompts.binding_text(InputMap.action_get_events(&"player_hook")[1]) == "A",
			"pad swap ignores stick drift")
	await _select(page, "player_left_2")
	await _axis(JOY_AXIS_RIGHT_X, -0.9)
	_check(_focused() == "RS Left" and InputMap.action_get_events(&"player_left")[1].button_index == JOY_BUTTON_DPAD_LEFT,
			"remapping a stick direction keeps D-pad bindings")
	await _select(page, "player_special_1")
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.96)
	_check(_focused() == "RT" and InputPrompts.binding_text(InputMap.action_get_events(&"player_sprint")[1]) == "RB",
			"trigger and button swap without losing Run or Dash")
	await _select(page, "player_heal_1")
	await _pad(JOY_BUTTON_B)
	_check(_focused() == "B", "controller Cancel is bindable in capture mode")
	await _select(page, "player_reset_1")
	await _pad(JOY_BUTTON_A)
	_check(_focused() == "Unbound", "empty slot cannot steal another action's button")
	await _select(page, "player_reset_1")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	InputMap.action_erase_events(&"player_jump")
	InputPrompts.bindings.load_saved()
	_check(InputPrompts.keyboard_hint(&"jump") == "Slash" and InputMap.action_get_events(&"player_jump")[1].button_index == JOY_BUTTON_X
			and InputMap.action_get_events(&"player_reset")[1].button_index == JOY_BUTTON_LEFT_SHOULDER,
			"both columns and the optional reset binding reload")
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_X
	press.pressed = true
	Input.parse_input_event(press)
	await _wait(2)
	_check(Input.is_action_pressed(&"player_jump") and not Input.is_action_pressed(&"player_hook")
			and InputPrompts.hint_text(&"jump") == "X" and InputPrompts.controller_icon(&"jump").region.position == Vector2(48, 64),
			"real controller events and icons follow the new action")
	press.pressed = false
	Input.parse_input_event(press)
	await _wait(2)
	await _click(page.find_child("ResetDefaults", true, false).get_global_rect().get_center())
	InputPrompts.bindings.load_saved()
	_check(InputPrompts.keyboard_hint(&"jump") == "Right Shift" and InputPrompts.keyboard_hint(&"interact") == "E"
			and InputMap.action_get_events(&"player_jump")[1].button_index == JOY_BUTTON_A
			and InputMap.action_get_events(&"player_reset").size() == 1
			and InputMap.action_get_events(&"player_left")[2].axis == JOY_AXIS_LEFT_X,
			"Reset restores project defaults and persists")
	_check(InputPrompts.keyboard_hint(&"sprint") == "Space" and not InputMap.has_action(&"player_dash"),
			"Run and Dash still share Space")


func _select(page: ControlsPage, cell: String) -> void:
	var button: Button = page.find_child(cell, true, false)
	await _click(button.get_global_rect().get_center())


func _key(code: Key, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.location = location
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)


func _pad(index: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(2)


func _axis(index: JoyAxis, value: float) -> void:
	for strength: float in [value, 0.0]:
		var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
		event.axis = index
		event.axis_value = strength
		Input.parse_input_event(event)
		await _wait(2)


func _test_sound_page(paused: bool = false) -> void:
	var master_before: int = Sound.volume(&"Master")
	var restore_master: int = Sound.last_audible(&"Master")
	var music_before: int = Sound.volume(&"Music")
	var effects_before: int = Sound.volume(&"Sound")
	var restore_music: int = Sound.last_audible(&"Music")
	var restore_effects: int = Sound.last_audible(&"Sound")
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("volume", "Music", 0)
	legacy.set_value("volume", "Sound", 6)
	Sound._read_volumes(legacy)
	_check(Sound.volume(&"Master") == 100 and Sound.volume(&"Music") == 0 and Sound.volume(&"Sound") == 60,
			"old settings keep zero and scale six to sixty percent")
	legacy.set_value("volume", "steps", 100)
	legacy.set_value("volume", "Music", 37)
	Sound._read_volumes(legacy)
	_check(Sound.volume(&"Master") == 100 and Sound.volume(&"Music") == 37 and Sound.volume(&"Sound") == 6,
			"two-slider saves keep their exact mix")
	Sound.set_volume(&"Music", 80)
	Sound.set_volume(&"Sound", 60)
	if paused:
		await _tap(&"player_down")
	await _tap(&"player_down")
	await _tap(&"player_down")
	_check(_focused() == "Sound", "Sound is under Controls")
	await _tap(&"player_interact")
	var master: VolumeRow = get_viewport().gui_get_focus_owner().get_parent()
	var music: VolumeRow = master.get_parent().get_node("Music")
	var effects: VolumeRow = master.get_parent().get_node("Sound")
	var master_bus: int = AudioServer.get_bus_index(&"Master")
	_check(master.name == &"Master" and master.slider.value == 100
			and is_zero_approx(AudioServer.get_bus_volume_db(master_bus)), "Master starts at unity gain")
	_check(master.slider.global_position.x == music.slider.global_position.x
			and master.slider.global_position.x == effects.slider.global_position.x, "volume tracks align")
	await _click(master.slider.get_global_rect().get_center())
	_check(Sound.volume(&"Master") == 50 and is_equal_approx(AudioServer.get_bus_volume_linear(master_bus), 0.25)
			and is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))),
			"Master attenuates the whole mix without changing the music bus")
	await _click(master.speaker.get_global_rect().get_center())
	Sound._load_volumes()
	_check(AudioServer.is_bus_mute(master_bus) and Sound.last_audible(&"Master") == 50
			and Sound.volume(&"Music") == 80 and Sound.volume(&"Sound") == 60, "Master mute preserves the mix on reload")
	await _tap(&"player_interact")
	_check(not AudioServer.is_bus_mute(master_bus) and master.slider.value == 50, "Master restores its own level")
	await _tap(&"player_down")
	_check(music.slider.has_focus() and music.slider.value == 80, "down selects Music")
	await _tap(&"player_left")
	_check(Sound.volume(&"Music") == 79, "left turns it down one percent")
	await _tap(&"player_right")
	_check(Sound.volume(&"Music") == 80, "right turns it up")
	await _tap(&"ui_left")
	_check(Sound.volume(&"Music") == 79, "arrow turns it down")
	var bar: Rect2 = music.slider.get_global_rect()
	await _click(bar.get_center())
	_check(Sound.volume(&"Music") == 50, "click sets the level directly")
	_mouse_button(bar.get_center(), true)
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = bar.get_center() + Vector2(bar.size.x * 0.2, 0)
	drag.relative = drag.position - bar.get_center()
	get_viewport().push_input(drag, true)
	await _wait(2)
	var level: int = Sound.volume(&"Music")
	_check(level > 65 and level < 80, "drag previews the new level before release")
	_mouse_button(drag.position, false)
	await _wait(2)
	await _click(music.speaker.get_global_rect().get_center())
	_check(Sound.volume(&"Music") == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music"))
			and Sound.volume(&"Sound") == 60, "one click mutes music only")
	var saved: ConfigFile = ConfigFile.new()
	saved.load(Sound.SETTINGS)
	_check(saved.get_value("volume", "Music") == 0 and saved.get_value("unmuted", "Music") == level,
			"mute and the previous slider level are saved")
	Sound._load_volumes()
	_check(Sound.volume(&"Music") == 0 and Sound.last_audible(&"Music") == level,
			"reloading preserves both mute and the restore level")
	await _click(music.speaker.get_global_rect().get_center())
	_check(Sound.volume(&"Music") == level, "speaker restores the exact level")
	await _tap(&"player_down")
	_check(effects.slider.has_focus(), "down moves to Effects")
	await _tap(&"player_interact")
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"World"))
			and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"UI"))
			and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "Interact mutes effects only")
	await _tap(&"ui_accept")
	_check(Sound.volume(&"Sound") == 60, "Accept restores effects")
	var track: Rect2 = effects.slider.get_global_rect()
	await _click(track.get_center() + Vector2(track.size.x * 0.49, 0))
	await _tap(&"player_right")
	_check(Sound.volume(&"Sound") == 100, "right stops at full")
	await _click(track.get_center() - Vector2(track.size.x * 0.49, 0))
	_check(Sound.volume(&"Sound") == 0, "left end of the bar is silent")
	_check(Sound.volume(&"Master") == 50 and not AudioServer.is_bus_mute(master_bus),
			"channel adjustments leave Master alone")
	await _tap(&"player_down")
	_check(_focused() == "Back", "down reaches Back")
	await _tap(&"ui_cancel")
	_check(_focused() == ("Resume" if paused else "New Game"), "Esc leaves the Sound page")
	# Leaves the volume of whoever plays on this computer as it was.
	Sound.set_volume(&"Master", restore_master)
	Sound.set_volume(&"Master", master_before)
	Sound.set_volume(&"Music", restore_music)
	Sound.set_volume(&"Sound", restore_effects)
	Sound.set_volume(&"Music", music_before)
	Sound.set_volume(&"Sound", effects_before)


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _click(at: Vector2) -> void:
	_mouse_button(at, true)
	await _wait(1)
	_mouse_button(at, false)
	await _wait(2)


func _focused() -> String:
	var button := get_viewport().gui_get_focus_owner() as Button
	if button == null:
		return ""
	return button.tooltip_text if button.icon != null else button.text


func _tap(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(3)


func _wait(frames: int) -> void:
	for frame in frames:
		await get_tree().process_frame


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		print("FAIL: %s" % label)
