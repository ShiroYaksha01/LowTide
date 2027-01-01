extends Node
## Title and pause menus, driven with real input. Run scenes/tests/menu_test.tscn.

const TITLE := "res://scenes/ui/title_menu.tscn"

var _checks := 0
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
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
	_check(_focused() == "Back", "Interact opens Controls")
	var controls: Array[Node] = tree.current_scene.find_children("*", "GridContainer", true, false)
	var dash_hint: String = ""
	if controls.size() == 1:
		var grid: Node = controls[0]
		for index: int in range(0, grid.get_child_count(), 2):
			var label: Label = grid.get_child(index)
			if label.text.begins_with("Dash"):
				var hint: RichTextLabel = grid.get_child(index + 1)
				dash_hint = hint.get_parsed_text()
	_check(dash_hint == "[Space]" and not InputMap.has_action(&"player_dash"),
			"Controls shows Space for the dash, which has no key of its own")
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

	print("Menu tests: %d checks, %d failed" % [_checks, _failures])
	tree.quit(1 if _failures else 0)


func _test_sound_page() -> void:
	var was: int = Sound.volume(&"Music")
	Sound.set_volume(&"Music", 8)
	await _tap(&"player_down")
	await _tap(&"player_down")
	_check(_focused() == "Sound", "Sound is under Controls")
	await _tap(&"player_interact")
	_check(_focused() == "Music   80%", "the Sound page starts on the music")
	await _tap(&"player_left")
	_check(_focused() == "Music   70%" and Sound.volume(&"Music") == 7, "left turns it down")
	await _tap(&"player_right")
	await _tap(&"player_right")
	await _tap(&"player_right")
	await _tap(&"player_right")
	_check(Sound.volume(&"Music") == 10, "right turns it up, and stops at full")
	await _tap(&"player_interact")
	_check(Sound.volume(&"Music") == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")),
			"pressing goes round to silence")
	var saved := ConfigFile.new()
	saved.load(Sound.SETTINGS)
	_check(saved.get_value("volume", "Music") == 0, "the choice is saved")
	await _tap(&"player_down")
	_check(_focused().begins_with("Effects"), "the effects have their own volume")
	await _tap(&"ui_cancel")
	_check(_focused() == "New Game", "Esc leaves the Sound page")
	# Leaves the volume of whoever plays on this computer as it was.
	Sound.set_volume(&"Music", was)


func _focused() -> String:
	var button := get_viewport().gui_get_focus_owner() as Button
	return button.text if button else ""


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
