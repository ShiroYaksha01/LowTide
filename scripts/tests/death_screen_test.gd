extends Node
## Death, beat by beat in R2: the fall, the dark, YOU DIED, the new room behind it, and waking.
## Run res://scenes/tests/death_screen_test.tscn headless. Exit code 0 means every check passed.

const R2 := "res://scenes/rooms/r2_shallows_hub.tscn"

var _checks := 0
var _failures := 0
var _arrivals: Array[StringName] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.change_scene_to_file(R2)
	await _until(func() -> bool: return tree.current_scene is TransitionRoom, 60)
	# This room registers itself; the lamp is the one in it.
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	Respawn.respawned.connect(func(reason: StringName, _r: StringName, _s: StringName) -> void: _arrivals.append(reason))
	await _ticks(20)
	await _test_defeat()
	await _test_second_death_while_opening()
	await _test_reset_is_quick()
	await _test_no_room_to_return_to()
	print("Death screen tests: %d checks, %d failed" % [_checks, _failures])
	tree.quit(1 if _failures > 0 else 0)


func _test_defeat() -> void:
	var room := get_tree().current_scene as TransitionRoom
	var player := room.player
	var light := player.get_node(^"LanternLight") as PointLight2D
	var lit := light.energy
	Health.oil = 6
	Health.flames = 1
	_check(Health.damage(player, player.global_position.x + 10.0), "the last hit lands")
	_check(player.sprite.animation == &"death" and Respawn.is_respawning(), "the fall starts at once")
	_check(not DeathScreen.visible, "nothing covers the fall")
	_check(Health.oil == 0, "the oil spills")
	Input.action_press(&"player_right")
	Input.action_press(&"player_heal")
	await _ticks(60)
	_check(get_tree().current_scene == room, "the room stays while the body is watched")
	_check(is_zero_approx(player.velocity.x), "a body does not walk")
	_check(not Health.damage(player, 0.0) and Health.flames == 0, "a body cannot be hit or healed")
	Input.action_release(&"player_right")
	Input.action_release(&"player_heal")
	await _until(DeathScreen.is_closed, 200)
	_check(DeathScreen.is_closed() and _factor() == 1.0, "the dark closes all the way")
	_check(player.sprite.animation == &"death" and player.sprite.frame == 14, "the fall has finished by then")
	_check(is_zero_approx(light.energy), "the lantern is out")
	_check(_words().modulate.a == 0.0, "the words wait for the dark")
	_press_pause()
	await _ticks(2)
	_check(not PauseMenu.is_open(), "the game cannot be paused here")
	await _until(func() -> bool: return _words().modulate.a == 1.0, 200)
	_check(_words().modulate.a == 1.0 and _words().text == "YOU DIED", "YOU DIED fades all the way in")
	_check(get_tree().current_scene == room, "the room waits for the words")
	await _until(func() -> bool: return get_tree().current_scene != room, 300)
	_check(_arrivals == [Respawn.REASON_DEFEAT], "one arrival")
	_check(_words().modulate.a == 0.0, "the words are gone before the lamp shows")
	_check(_factor() == 1.0 and DeathScreen.visible, "the room changes behind the dark")
	var woken := (get_tree().current_scene as TransitionRoom).player
	_check(woken.sprite.animation == &"respawn" and woken.sprite.frame == 0, "waking waits for the light")
	await _until(func() -> bool: return not DeathScreen.visible, 200)
	_check(not DeathScreen.visible and _factor() == 0.0, "the dark opens all the way")
	_check(woken.sprite.animation == &"respawn", "the player is seen waking")
	await _until(func() -> bool: return woken.sprite.animation == &"idle", 200)
	_check(woken.sprite.animation == &"idle", "and then stands")
	_check(is_equal_approx((woken.get_node(^"LanternLight") as PointLight2D).energy, lit), "the lantern is lit again")
	_check(Health.flames == Health.MAX_FLAMES, "with all of its flames")
	var x := woken.global_position.x
	Input.action_press(&"player_right")
	await _ticks(15)
	Input.action_release(&"player_right")
	_check(woken.global_position.x > x + 10.0, "and the player has control")


func _test_second_death_while_opening() -> void:
	_check(Respawn.respawn(Respawn.REASON_HAZARD), "a hazard kills")
	var first := get_tree().current_scene
	await _until(func() -> bool: return get_tree().current_scene != first, 600)
	_check(Respawn.respawn(Respawn.REASON_OUT_OF_BOUNDS), "a second death can come at once")
	var second := get_tree().current_scene
	await _until(DeathScreen.is_closed, 300)
	_check(DeathScreen.visible and _factor() == 1.0, "the second dark takes over from the first")
	await _until(func() -> bool: return get_tree().current_scene != second, 600)
	await _until(func() -> bool: return not DeathScreen.visible, 300)
	_check(not DeathScreen.visible and _factor() == 0.0, "and opens again")
	await _ticks(130)


func _test_reset_is_quick() -> void:
	var before := get_tree().current_scene
	_check(Respawn.respawn(Respawn.REASON_RESET), "a reset is accepted")
	await _ticks(4)
	_check(get_tree().current_scene != before and not DeathScreen.visible, "a reset has no death screen")
	var player := (get_tree().current_scene as TransitionRoom).player
	await _until(func() -> bool: return player.sprite.animation == &"idle", 60)
	_check(player.sprite.animation == &"idle", "and is over inside a second")


## Every road back refused: the player must not be left lying in the dark.
func _test_no_room_to_return_to() -> void:
	var room := get_tree().current_scene as TransitionRoom
	var rooms: Dictionary = RoomTransitions._rooms.duplicate()
	RoomTransitions._rooms.clear()
	Respawn.respawn(Respawn.REASON_DEFEAT)
	await _until(func() -> bool: return not Respawn.is_respawning(), 600)
	await _until(func() -> bool: return not DeathScreen.visible, 300)
	await _until(func() -> bool: return room.player.sprite.animation == &"idle", 200)
	_check(get_tree().current_scene == room and not DeathScreen.visible and room.player.sprite.animation == &"idle",
			"with no room to return to, the player gets up where they fell")
	RoomTransitions._rooms.merge(rooms)


func _words() -> Label:
	return DeathScreen._words


func _factor() -> float:
	return DeathScreen._ink.get_shader_parameter(&"factor")


func _press_pause() -> void:
	var event := InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	Input.parse_input_event(event)


func _until(done: Callable, max_ticks: int) -> void:
	for tick in max_ticks:
		if done.call():
			return
		await get_tree().physics_frame


func _ticks(count: int) -> void:
	for index in count:
		await get_tree().physics_frame


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if passed:
		print("[PASS] ", what)
	else:
		_failures += 1
		printerr("[FAIL] ", what)
