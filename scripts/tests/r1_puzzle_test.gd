extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/r1_puzzle_test.tscn
## Solves R1's stair lamp puzzle with real input, including the crate.

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"

var _checks: int = 0
var _failures: int = 0
var _player: CharacterBody2D


func _ready() -> void:
	WorldState.new_game()
	var room: Node = load(R1).instantiate()
	add_child(room)
	_player = room.get_node("Player")
	var door: Area2D = room.get_node("Switch")
	var crate: CharacterBody2D = room.get_node("LampCrate")

	await _stand(Vector2(2120, -55))
	_check(door.prompt.begins_with("Sealed"), "the door starts sealed")
	await _tap(&"player_interact")
	_check(not door.active, "a sealed door does not open")

	await _stand(Vector2(1035, 115))
	await _tap(&"player_interact")
	_check(WorldState.has_flag(Ids.R1_LAMP_STAIR), "the stair lamp can be lit")

	await _stand(Vector2(1900, 460))
	await _jump(&"player_right")
	_check(_player.global_position.y > 400.0, "the high ledge is out of reach without the crate")

	await _stand(Vector2(1575, 460))
	Input.action_press(&"player_grab")
	Input.action_press(&"player_right")
	await _frames(240)
	Input.action_release(&"player_right")
	Input.action_release(&"player_grab")
	_check(absf(crate.global_position.x - 1840.0) < 2.0, "the crate slides under the ledge's edge")

	await _stand(Vector2(1765, 460))
	await _jump(&"player_right", 1832.0)
	_check(absf(_player.global_position.y - 388.0) < 4.0, "the crate can be climbed")
	await _jump(&"player_right", 1945.0)
	_check(absf(_player.global_position.y - 310.0) < 4.0, "the crate gives the height for the ledge")
	await _tap(&"player_interact")
	_check(WorldState.has_flag(Ids.R1_LAMP_LEDGE), "the ledge lamp can be lit")

	_check(door.prompt == "Open door", "two lamps unseal the door")
	await _stand(Vector2(2120, -55))
	# Check at once: the room change that follows would take this test with it.
	Input.action_press(&"player_interact")
	for i in 60:
		await get_tree().physics_frame
		if door.active:
			break
	Input.action_release(&"player_interact")
	_check(door.active, "the unsealed door opens")

	print("R1 puzzle tests: %d checks, %d failed" % [_checks, _failures])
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


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(60)


## Jumps in a direction, letting go of it once past stop_x.
func _jump(action: StringName, stop_x := INF) -> void:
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
	# Long enough for the landing animation, which blocks other actions.
	await _frames(60)
