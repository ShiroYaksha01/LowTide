extends Node
## The dev menu, opened with its real key and worked through its real buttons. Run scenes/tests/dev_menu_test.tscn.

const TITLE := "res://scenes/ui/title_menu.tscn"

var _checks := 0
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file(TITLE)
	await _frames(10)
	_check(not DevMenu.is_open(), "closed until it is asked for")
	await _key()
	_check(DevMenu.is_open() and not get_tree().paused, "` opens it, and the game runs on")
	_press("R4")
	_check(await _in_room("r4_") and _room().arrival_spawn_id == Ids.SPAWN_FROM_R3,
			"Market opens at the quay from the title")
	var player: CharacterBody2D = _room().player
	_check(DevMenu.stats().contains("room r4"), "the numbers name the room")

	_toggle("No damage (pits still kill)", true)
	_check(not Health.damage(player, 0.0) and Health.flames == Health.MAX_FLAMES, "no damage while it is on")
	_toggle("No damage (pits still kill)", false)
	_check(Health.damage(player, 0.0) and Health.flames == Health.MAX_FLAMES - 1, "damage counts again")
	await _frames(20)
	_press("Fill flames and oil")
	_check(Health.flames == Health.MAX_FLAMES and Health.oil == Health.MAX_OIL, "everything is filled")

	_press("0.5x")
	_check(is_equal_approx(Engine.time_scale, 0.5), "half speed")
	Juice.impact(player.global_position)
	_press("2.0x")
	await _frames(40)
	_check(is_equal_approx(Engine.time_scale, 2.0), "a speed chosen during a blow's freeze holds after it")
	_press("1.0x")
	_toggle("Freeze the game", true)
	_check(get_tree().paused, "frozen")
	_press("R5")
	_check(await _in_room("r5_") and not get_tree().paused, "changing rooms thaws it")

	player = _room().player
	var layer := player.collision_layer
	_toggle("Fly through walls (run goes faster)", true)
	await _frames(3)
	var start := player.global_position
	Input.action_press(&"player_up")
	await _frames(20)
	Input.action_release(&"player_up")
	_check(player.global_position.y < start.y - 150.0 and player.collision_layer == 0, "flies up through the ceiling")
	_press("R3")
	_check(await _in_room("r3_"), "flying survives a change of room")
	await _frames(3)
	_check(_room().player.collision_layer == 0, "and goes on in the next one")
	_toggle("Fly through walls (run goes faster)", false)
	_check(_room().player.collision_layer == layer and _room().player.is_physics_processing(), "landing puts the player back")

	var tide := WorldState.tide
	_press("Turn the tide")
	_check(WorldState.tide != tide, "the tide turns")
	_press("Kill enemies")
	await _frames(60)
	_check(get_tree().get_nodes_in_group(&"enemies").is_empty(), "the room is cleared")
	_toggle(Ids.R3_PAGE, true)
	_check(WorldState.has_flag(Ids.R3_PAGE), "a flag can be set")
	_toggle(Ids.R3_PAGE, false)
	_check(not WorldState.has_flag(Ids.R3_PAGE), "and cleared")
	_press("Open every door")
	_check(WorldState.has_flag(Ids.R2_HOIST_SOLVED) and _box(Ids.R2_HOIST_SOLVED).button_pressed, "the doors open, and the list shows it")

	_press("Boss")
	_check(await _in_room("r4_") and _room().arrival_spawn_id == Ids.SPAWN_ARENA, "straight to the boss")
	_toggle("Wide camera", true)
	_toggle("Show hitboxes", true)
	await _frames(20)
	_toggle("Show hitboxes", false)
	_toggle("Wide camera", false)
	_check(not DevMenu.stats().is_empty() and DevMenu.report().contains("entered r4 at arena")
			and DevMenu.report().contains(Ids.R2_HOIST_SOLVED), "the report holds the log and the flags")
	_press("New game")
	_check(await _in_room("r1_") and not WorldState.has_flag(Ids.R2_HOIST_SOLVED), "a new game clears the flags")
	await _key()
	_check(not DevMenu.is_open(), "` closes it")
	print("Dev menu tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))


func _room() -> TransitionRoom:
	return get_tree().current_scene as TransitionRoom


func _in_room(start: String) -> bool:
	for frame: int in 240:
		await _frames(1)
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path.get_file().begins_with(start) and not ScreenFade.visible:
			return true
	return false


func _press(text: String) -> void:
	for node: Node in DevMenu.find_children("*", "Button", true, false):
		if (node as Button).text == text and not node.is_queued_for_deletion():
			(node as Button).pressed.emit()
			return
	_check(false, "there is a button %s" % text)


func _box(text: String) -> CheckBox:
	for node: Node in DevMenu.find_children("*", "CheckBox", true, false):
		if (node as CheckBox).text == text:
			return node
	return null


func _toggle(text: String, on: bool) -> void:
	_box(text).button_pressed = on


func _key() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_QUOTELEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _check(passed: bool, description: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", description)
