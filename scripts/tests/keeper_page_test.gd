extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/keeper_page_test.tscn

const ROOMS: Array[String] = [
	"res://scenes/rooms/r1_shallows_tutorial.tscn",
	"res://scenes/rooms/r2_shallows_hub.tscn",
	"res://scenes/rooms/r4_market_entrance.tscn",
]

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	WorldState.new_game()
	for index in ROOMS.size():
		await _test_pickup(ROOMS[index], index + 1)
	# From the west beam of the crane gantry, jump west onto the R2 page loft.
	await _test_reach(ROOMS[1], Vector2(545.0, -212.0), &"player_left")
	# From the east side of the R4 roof hatch, jump the gap to the west side.
	await _test_reach(ROOMS[2], Vector2(1040.0, 16.0), &"player_left")
	print("Keeper page tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _open(path: String) -> Node:
	var room: Node = load(path).instantiate()
	add_child(room)
	await _frames(5)
	return room


func _close(room: Node) -> void:
	room.queue_free()
	await _frames(2)


func _test_pickup(path: String, expected_count: int) -> void:
	var room: Node = await _open(path)
	var page: Interactable = room.get_node_or_null("KeeperPage")
	_check(page != null, "%s has a page" % path)
	if page != null:
		var player: CharacterBody2D = room.get_node("Player")
		player.global_position = page.global_position
		await _frames(30)
		_check(player.is_on_floor(), "%s page stands on a floor" % path)
		_check(page.visible and page.can_interact(), "%s page can be read" % path)
		Input.action_press(&"player_interact")
		await _frames(2)
		Input.action_release(&"player_interact")
		await _frames(60)
		_check(WorldState.has_flag(page.flag), "%s interact collects the page" % path)
		_check(not page.visible and not page.can_interact(), "%s page is gone" % path)
		_check(page.get_node("Popup").visible, "%s shows the page text" % path)
		_check(page.get_node("Popup").count_text.contains("%d of 7" % expected_count), "%s counts pages" % path)
		await _close(room)
		room = await _open(path)
		_check(not room.get_node("KeeperPage").visible, "%s page stays found" % path)
	await _close(room)


func _test_reach(path: String, start: Vector2, direction: StringName) -> void:
	WorldState.new_game()
	var room: Node = await _open(path)
	var page: Node2D = room.get_node_or_null("KeeperPage")
	if page == null:
		_check(false, "%s has a page to reach" % path)
		await _close(room)
		return
	var player: CharacterBody2D = room.get_node("Player")
	player.global_position = start
	await _frames(20)
	Input.action_press(direction)
	Input.action_press(&"player_jump")
	var arrived := false
	for i in 150:
		await get_tree().physics_frame
		if i == 30:
			Input.action_release(&"player_jump")
		if player.is_on_floor() and absf(player.global_position.x - page.global_position.x) < 30.0 \
				and absf(player.global_position.y - page.global_position.y) < 4.0:
			arrived = true
			break
	Input.action_release(direction)
	Input.action_release(&"player_jump")
	_check(arrived, "%s page is reachable by jumping" % path)
	await _close(room)
