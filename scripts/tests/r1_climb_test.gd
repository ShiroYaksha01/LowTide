extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/r1_climb_test.tscn
## Jumps every step of the R1 climb with real input, so a layout change cannot strand the player.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"
## Each hop: start point, landing point. All points are on a surface.
const HOPS: Array[Array] = [
	[Vector2(1130, 460), Vector2(1250, 375)],
	[Vector2(1310, 375), Vector2(1470, 290)],
	[Vector2(1410, 290), Vector2(1270, 200)],
	[Vector2(1210, 200), Vector2(1060, 115)],
	[Vector2(1130, 115), Vector2(1290, 30)],
	[Vector2(1350, 30), Vector2(1530, -55)],
	# The side route to the Keeper's page.
	# Up the undercroft's ledges on both sides, and along the gallery to its lamp. room_wings_test
	# covers getting out of the water below them.
	[Vector2(-960, 618), Vector2(-1050, 538)],
	[Vector2(-1070, 538), Vector2(-1140, 460)],
	[Vector2(-600, 618), Vector2(-500, 538)],
	[Vector2(-460, 538), Vector2(-390, 460)],
	[Vector2(-1150, 460), Vector2(-1050, 375)],
	[Vector2(-980, 375), Vector2(-870, 290)],
	[Vector2(-770, 290), Vector2(-660, 205)],
	[Vector2(-560, 205), Vector2(-450, 130)],
	[Vector2(970, 115), Vector2(780, 40)],
	[Vector2(720, 40), Vector2(560, -30)],
]

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	WorldState.new_game()
	var room: Node = load(R1).instantiate()
	add_child(room)
	var player: CharacterBody2D = room.get_node("Player")
	for hop in HOPS:
		await _jump(player, hop[0], hop[1])
	var page: Node2D = room.get_node("KeeperPage")
	_check(page.position.distance_to(HOPS[-1][1]) < 80.0, "the page sits at the end of the side route")
	print("R1 climb tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _jump(player: CharacterBody2D, from: Vector2, to: Vector2) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = from
	await _frames(30)
	_check(player.is_on_floor() and absf(player.global_position.y - from.y) < 4.0,
			"%s is a surface" % from)
	var action := &"player_right" if to.x > from.x else &"player_left"
	Input.action_press(action)
	Input.action_press(&"player_jump")
	var landed := false
	for i in 90:
		await get_tree().physics_frame
		if absf(player.global_position.x - to.x) < 12.0:
			Input.action_release(action)
		if i > 10 and player.is_on_floor():
			landed = absf(player.global_position.y - to.y) < 4.0
			break
	Input.action_release(action)
	Input.action_release(&"player_jump")
	_check(landed, "jump from %s lands at height %d (got %s)" % [from, to.y, player.global_position])
