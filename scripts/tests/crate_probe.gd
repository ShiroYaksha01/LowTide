extends Node
## Measures whether the R1 lamp ledge can be reached without pushing the tutorial crate.
## Run: godot --headless --fixed-fps 60 --path . res://scenes/tests/crate_probe.tscn

const R1 := "res://scenes/rooms/r1_shallows_tutorial.tscn"


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	WorldState.new_game()
	var room: Node2D = load(R1).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	await _frames(20)
	var player: CharacterBody2D = room.player
	var crate: Node2D = room.get_node("LampCrate")
	var ledge: CollisionShape2D = room.get_node("Terrain/LampLedge")
	var size: Vector2 = (ledge.shape as RectangleShape2D).size
	var ledge_left: float = ledge.position.x - size.x * 0.5
	var ledge_top: float = ledge.position.y - size.y * 0.5
	print("CRATE_X=", crate.position.x, "  LEDGE_LEFT=", ledge_left, "  LEDGE_TOP=", ledge_top)

	# The tutorial intends the crate to be pushed right before the ledge can be reached.
	# This reports whether a sprint-jump straight off the crate, where it starts, already
	# gets there. Any timing that works means the push can be skipped.
	var skipped := await _can_reach(player, crate, crate.position.x, ledge_left, ledge_top)
	print("CRATE_CAN_BE_SKIPPED=", skipped)
	get_tree().quit()


## Mounts the crate at `at` and tries every sprint-jump timing from it.
func _can_reach(player: CharacterBody2D, crate: Node2D, at: float, ledge_left: float, ledge_top: float) -> bool:
	for delay in range(0, 14):
		crate.position.x = at
		player.global_position = Vector2(at - 10.0, crate.position.y - 44.0)
		player.velocity = Vector2.ZERO
		await _frames(16)
		crate.position.x = at
		Input.action_press(&"player_sprint")
		Input.action_press(&"player_right")
		if delay > 0:
			await _frames(delay)
		Input.action_press(&"player_jump")
		await _frames(3)
		Input.action_release(&"player_jump")
		var ok := false
		for _f in 70:
			await get_tree().physics_frame
			if player.is_on_floor() and player.global_position.x >= ledge_left \
					and absf(player.global_position.y - ledge_top) < 6.0:
				ok = true
				break
		Input.action_release(&"player_right")
		Input.action_release(&"player_sprint")
		if ok:
			return true
		await _frames(4)
	return false


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame
