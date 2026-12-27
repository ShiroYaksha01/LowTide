extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/r2_puzzle_test.tscn
## Turns the winches and climbs the finished stair with real input.

const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"
const WINCHES: Array[Vector2] = [Vector2(545, 262), Vector2(690, 262), Vector2(885, 262)]
## Start and landing of each hop from the high walk to the loft.
const STAIR: Array[Array] = [
	[Vector2(520, 262), Vector2(600, 182)],
	[Vector2(645, 182), Vector2(760, 102)],
	[Vector2(835, 102), Vector2(950, 22)],
	[Vector2(1025, 22), Vector2(1130, -58)],
]

var _checks: int = 0
var _failures: int = 0
var _player: CharacterBody2D


func _ready() -> void:
	WorldState.new_game()
	var room: Node = load(R2).instantiate()
	add_child(room)
	_player = room.get_node("Player")
	var hoists: Node = room.get_node("Hoists")
	await _frames(20)

	await _stand(Vector2(1025, 262))
	await _jump(&"player_right", 1130.0)
	_check(_player.global_position.y > 200.0, "the loft is out of reach from the high walk")

	# [1, 0, 2] — one turn of the rightmost winch — can also be climbed, but it is not the
	# solution, so the loft door must stay shut for it. The condition is asked directly:
	# driving the door with real input would transition the room out from under this test.
	hoists.stops.assign([1, 0, 2])
	await _frames(5)
	_check(hoists.stops != hoists.TARGET, "the climbable [1, 0, 2] is not the solved arrangement")
	await _stand(Vector2(1390, -58))
	_check(_player.is_on_floor() and room.get_node("R3Zone").overlaps_body(_player),
			"the player can stand in the R3 doorway without solving the hoist")
	_check(not room.can_enter_r3(), "but an unsolved hoist keeps the way to R3 shut")

	# Put the pallets back where the room starts them for the rest of the run.
	hoists.stops.assign([1, 0, 1])
	await _frames(5)

	await _turn(0)
	_check(hoists.stops == [2, 1, 1], "the first winch moves hoists one and two")
	for winch in [0, 1, 1, 2]:
		await _turn(winch)
	_check(not hoists.is_solved(), "five turns are not enough")
	await _turn(2)
	_check(hoists.is_solved(), "two turns on each winch sets every hoist on its mark")
	_check(not hoists.levers[0].can_interact(), "the finished stair locks")

	for hop in STAIR:
		await _stand(hop[0])
		await _jump(&"player_right", hop[1].x - 8.0)
		_check(absf(_player.global_position.y - hop[1].y) < 4.0, "hop from %s to %s" % hop)

	room.queue_free()
	await _frames(3)
	room = load(R2).instantiate()
	add_child(room)
	_check(room.get_node("Hoists").stops == [0, 1, 2], "the stair is still there on return")

	print("R2 puzzle tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what, " (player at ", _player.global_position, ")")


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _stand(at: Vector2) -> void:
	_player.velocity = Vector2.ZERO
	_player.global_position = at
	await _frames(30)


func _turn(winch: int) -> void:
	await _stand(WINCHES[winch])
	Input.action_press(&"player_interact")
	await _frames(3)
	Input.action_release(&"player_interact")
	await _frames(100)


func _jump(action: StringName, stop_x: float) -> void:
	Input.action_press(action)
	Input.action_press(&"player_jump")
	for i in 90:
		await get_tree().physics_frame
		if _player.global_position.x >= stop_x:
			Input.action_release(action)
		if i > 10 and _player.is_on_floor():
			break
	Input.action_release(action)
	Input.action_release(&"player_jump")
	await _frames(30)
