extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/shade_test.tscn
## Covers what a death now costs and how it is paid back (docs/COMBAT_DESIGN.md).

const R3 := "res://scenes/rooms/r3_flooded_street.tscn"

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await _test_death_costs()
	await _test_shade_returns_the_flame()
	await _test_second_death_forfeits_the_old_oil()
	await _test_new_game_clears_it()
	print("Shade tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_death_costs() -> void:
	var room := await _open()
	var player: CharacterBody2D = room.player
	for drop in 4:
		Health.add_oil()
	_check(Health.max_flames() == Health.MAX_FLAMES, "the lantern starts whole")

	var died_at := await _kill(player)
	_check(Health.cracked, "dying cracks the lantern")
	_check(Health.max_flames() == Health.MAX_FLAMES - 1, "a shade out costs one flame")
	_check(Health.oil == 0, "the oil is left behind")
	_check(Health.shade_oil == 4, "the shade is holding the four oil")
	_check(Health.shade_room == R3, "the shade stays in the room it fell in")
	_check(Health.shade_at.distance_to(died_at) < 1.0, "it marks the spot")
	_check(Health.flames == Health.MAX_FLAMES - 1, "respawning refills only what is left")


func _test_shade_returns_the_flame() -> void:
	var room := await _open(false)
	await _frames(10)
	var shade := get_tree().get_first_node_in_group(&"shade") as Area2D
	_check(shade != null, "the shade is waiting in the room where it was left")
	if shade == null:
		return
	_check(shade.global_position.distance_to(Health.shade_at) < 60.0, "it waits near the spot")

	Health.flames = 2
	for blow in 3:
		shade.take_slash(room.player)
		await _frames(2)
	_check(not Health.cracked, "breaking the shade mends the lantern")
	_check(Health.max_flames() == Health.MAX_FLAMES, "the fifth flame is back")
	_check(Health.flames == 3, "the mended flame comes back lit")
	_check(Health.oil >= 4, "the oil it carried comes back too")
	_check(Health.shade_room.is_empty(), "no shade is left in the world")


func _test_second_death_forfeits_the_old_oil() -> void:
	var room := await _open()
	var player: CharacterBody2D = room.player
	for drop in 6:
		Health.add_oil()
	await _kill(player)
	_check(Health.shade_oil == 6, "the first death leaves six oil")

	room = await _open(false)
	for drop in 2:
		Health.add_oil()
	await _kill(room.player)
	_check(Health.shade_oil == 2, "the newest death replaces the old shade's oil")
	_check(Health.max_flames() == Health.MAX_FLAMES - 1, "dying twice still costs only one flame")


func _test_new_game_clears_it() -> void:
	WorldState.new_game()
	await _frames(2)
	_check(not Health.cracked, "a new game starts with a whole lantern")
	_check(Health.shade_room.is_empty(), "and with no shade owed")
	_check(Health.max_flames() == Health.MAX_FLAMES, "all five flames")


## Stands the player in R3. fresh restarts the run; otherwise the session carries over.
func _open(fresh: bool = true) -> TransitionRoom:
	# Only a previous room goes; current_scene starts out as this test node itself.
	var old := get_tree().current_scene as TransitionRoom
	get_tree().current_scene = null
	if is_instance_valid(old):
		old.queue_free()
		await get_tree().process_frame
	if fresh:
		WorldState.new_game()
	var room: TransitionRoom = load(R3).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	for enemy_name: String in ["WalkwaySentry", "WorkshopMoth", "WalkwayMite", "WorkshopMite"]:
		var node: Node = room.get_node_or_null(enemy_name)
		if node != null:
			node.queue_free()
	await _frames(8)
	return room


## Spends every flame, which is what drops the shade. Returns where the last one went out:
## the knockback moves the player between blows, so only that final spot is the shade's.
func _kill(player: CharacterBody2D) -> Vector2:
	var fell_at := player.global_position
	while Health.flames > 0 and is_instance_valid(player):
		fell_at = player.global_position
		Health.damage(player, fell_at.x + 40.0)
		Health._safe_left = 0.0
		if Health.flames == 0:
			break          # the room is torn down by the respawn; the player goes with it
		await _frames(2)
	await _frames(12)
	return fell_at


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
