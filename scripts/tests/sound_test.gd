extends Node
## The Sound autoload in the real rooms: music and ambience by room, the boss's layers, the quiet of a
## death, the muffling of water, and that nothing is heard just because a room was built.
## Run scenes/tests/sound_test.tscn.

const ShallowsRoom = preload("res://scripts/rooms/shallows_room.gd")
const Tollkeeper = preload("res://scripts/enemies/tollkeeper.gd")

var _checks := 0
var _failures := 0
var _heard: Array[StringName] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	Sound.played.connect(func(cue: StringName) -> void: _heard.append(cue))
	_test_files()
	WorldState.new_game()
	await _test_rooms()
	await _test_cues()
	await _test_water()
	await _test_death()
	await _test_fight()
	print("Sound tests: %d checks, %d failed" % [_checks, _failures])
	tree.quit(1 if _failures else 0)


func _test_files() -> void:
	for folder: String in ["music/", "ambience/"]:
		for file: String in ResourceLoader.list_directory(Sound.DIR + folder):
			var loop := load(Sound.DIR + folder + file) as AudioStreamOggVorbis
			_check(loop != null and loop.get_length() > 15.0, "%s is a long loop" % file)
	var used := 0
	for cue: StringName in Sound.CUES:
		used += Sound.CUES[cue][2]
		for take: AudioStream in Sound._streams[cue]:
			_check(take != null and take.get_length() > 0.02, "%s has sound in it" % cue)
	_check(ResourceLoader.list_directory(Sound.DIR + "sfx/").size() == used, "every effect file has a cue")
	for bus: StringName in [&"Music", &"World", &"SFX", &"Ambience", &"UI"]:
		_check(AudioServer.get_bus_index(bus) > 0, "there is a %s bus" % bus)


func _test_rooms() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/title_menu.tscn")
	await _wait(0.3)
	_check(Sound.music_track() == &"title" and Sound.ambience_track() == &"harbour", "the title has its theme")
	_heard.clear()
	get_tree().change_scene_to_file("res://scenes/rooms/r1_shallows_tutorial.tscn")
	await _wait(1.0)
	_check(Sound.music_track() == &"cellar", "R1 has its own music")
	_check(_only_steps(), "building a room is silent: %s" % [_heard])
	var heard: Array[StringName] = [&"title", &"cellar"]
	for stop: Array in [
		[Ids.R2, Ids.SPAWN_FROM_R1, &"dock", &"dock_air", &""],
		[Ids.R3, Ids.SPAWN_FROM_R2, &"street", &"street_air", &"door"],
		[Ids.R4, Ids.SPAWN_FROM_R3, &"market", &"bazaar_air", &"door"],
		[Ids.R5, Ids.SPAWN_FROM_R4, &"archive", &"deep", &"door"],
		[Ids.R4, Ids.SPAWN_FROM_R2, &"market", &"bazaar_air", &"surface"],
	]:
		_heard.clear()
		_check(RoomTransitions.go_to(stop[0], stop[1]), "%s lets the player in" % stop[0])
		await _wait(0.5)
		_check(Sound.music_track() == stop[2] and Sound.ambience_track() == stop[3], "%s sounds like itself" % stop[0])
		if stop[1] != Ids.SPAWN_FROM_R2 or stop[0] == Ids.R3:
			_check(stop[2] not in heard, "%s has music of its own" % stop[0])
			heard.append(stop[2])
			_check(Sound._music.level == 0.0, "%s waits for the old music to sink" % stop[2])
		_check(_heard.has(stop[4]) if stop[4] != &"" else not _heard.has(&"door"), "%s is entered by the right way: %s" % [stop[0], _heard])
		_heard.erase(stop[4])
		_check(_only_steps(), "%s restores its state in silence: %s" % [stop[0], _heard])
	await _wait(7.0)
	_check(Sound._leaving.is_empty(), "pieces that faded out are gone")
	_check(is_equal_approx(Sound._music.level, 1.0), "the new one is fully in")


func _test_cues() -> void:
	RoomTransitions.go_to(Ids.R1, Ids.SPAWN_CHECKPOINT)
	await _wait(0.8)
	_heard.clear()
	await _hold(&"player_right", 0.8)
	_check(_heard.count(&"step") >= 2, "walking is heard: %s" % [_heard])
	_heard.clear()
	await _hold(&"player_jump", 0.3)
	await _wait(0.8)
	_check(_heard.count(&"jump") == 1 and _heard.count(&"land") == 1, "a jump and its landing are heard once: %s" % [_heard])
	_heard.clear()
	await _hold(&"player_hook", 0.05)
	await _wait(0.5)
	_check(_heard.count(&"slash") == 1, "one swing, one slash")
	_heard.clear()
	await _hold(&"player_special", 0.05)
	await _wait(1.5)
	_check(_heard.count(&"flare") == 1 and _heard.count(&"flare_burst") == 1, "the flare leaves and bursts: %s" % [_heard])
	_heard.clear()
	for press in 5:
		Sound.play(&"refuse")
	_check(_heard.size() == 1, "the same sound asked for many times at once is one sound")
	RoomTransitions.go_to(Ids.R2, Ids.SPAWN_FROM_R1)
	await _wait(0.5)
	var lamp: Node2D = get_tree().current_scene.find_children("*Lamp*", "Area2D", true, false).filter(
			func(node: Node) -> bool: return node.has_method(&"is_active_checkpoint"))[0]
	_heard.clear()
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	lamp.call(&"_on_body_entered", _room().player)
	_check(not _heard.has(&"checkpoint"), "a lamp that already burns says nothing")
	WorldState.set_checkpoint(Ids.R1, Ids.SPAWN_CHECKPOINT)
	lamp.call(&"_on_body_entered", _room().player)
	_check(_heard.has(&"checkpoint"), "a newly lit one does")
	# The death test wakes at this lamp.
	_heard.clear()
	Respawn.respawn(Respawn.REASON_RESET)
	await _wait(1.0)
	_check(_only_steps(), "a reset is quiet: %s" % [_heard])
	get_tree().paused = true
	await _wait(0.6)
	_check(is_equal_approx(Sound._duck, Sound.PAUSED_MUSIC), "the pause menu turns the music down")
	get_tree().paused = false


func _test_water() -> void:
	RoomTransitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2)
	await _wait(0.5)
	WorldState.gain_ability(Ids.DIVING_BELL)
	WorldState.tide = GameTypes.Tide.HIGH
	await _wait(2.8)
	var pool: Area2D = _room().get_node(^"TidePool")
	var surface: float = pool.call(&"get_surface_y")
	var depth: float = pool.to_global(Vector2.ZERO).y - surface
	_check(depth > 100.0, "the street is deep enough to dive in")
	var shape: Node2D = pool.get_node(^"WaterShape")
	_heard.clear()
	_room().player.global_position = Vector2(shape.global_position.x, surface - 30.0)
	_room().player.velocity = Vector2(0.0, 500.0)
	await _wait(0.3)
	_check(_heard.count(&"splash") == 1, "falling in splashes once: %s" % [_heard])
	_room().player.global_position.y = surface + 95.0
	Input.action_press(&"player_down")
	await _wait(0.6)
	var filter: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Music"), 0)
	_check(filter.cutoff_hz < 700.0 and Sound._deep.level > 0.9, "under water the music is muffled: %d Hz" % filter.cutoff_hz)
	Input.action_release(&"player_down")
	RoomTransitions.go_to(Ids.R3, Ids.SPAWN_FROM_R2)
	await _wait(0.8)
	_check(filter.cutoff_hz > 19000.0 and Sound._deep.level == 0.0, "and clear again in the air")


func _test_death() -> void:
	_heard.clear()
	Respawn.respawn(Respawn.REASON_HAZARD)
	await _wait(1.15)
	_check(Sound._hush == 0.0 and Sound._music.player.volume_linear < 0.001, "a death silences the music")
	_check(_heard.count(&"death") == 1 and not _heard.has(&"hurt"), "the fall is heard: %s" % [_heard])
	while Respawn.is_dying():
		await get_tree().process_frame
	_check(_heard.count(&"you_died") == 1, "the words have their sound")
	await _wait(3.5)
	_check(_heard.count(&"wake") == 1, "so does waking")
	_check(is_equal_approx(Sound._hush, 1.0) and Sound._music.player.volume_linear > 0.3, "and the music is back")


func _test_fight() -> void:
	RoomTransitions.go_to(Ids.R4, Ids.SPAWN_FROM_R3)
	await _wait(0.5)
	var boss: Tollkeeper = _room().find_children("*", "", true, false).filter(
			func(node: Node) -> bool: return node is Tollkeeper)[0]
	_heard.clear()
	_room().player.global_position = Vector2(boss.trigger_x + 30.0, boss.position.y)
	await _wait(0.6)
	_check(Sound.fighting and Sound.music_track() == &"", "the market falls silent as the gate drops")
	await _wait(1.0)
	_check(_heard.count(&"gate_slam") == 1 and _heard.count(&"boss_roar") == 1, "the gate and one roar: %s" % [_heard])
	_check(Sound.music_track() == &"boss", "the fight's music answers")
	_check(_heard.has(&"boss_wake"), "it is heard getting up")
	_heard.clear()
	for act: int in [Tollkeeper.State.THROW, Tollkeeper.State.LEAP, Tollkeeper.State.WHIRL, Tollkeeper.State.EMBER, Tollkeeper.State.TOLL, Tollkeeper.State.HAUL,
			Tollkeeper.State.STAGGER]:
		Health.flames = Health.MAX_FLAMES
		boss.begin(act)
		await _wait(1.0)
	for cue: StringName in [&"boss_throw", &"boss_anchor", &"boss_leap", &"boss_slam", &"boss_wave", &"boss_whirl", &"boss_coals", &"boss_bell", &"boss_haul",
			&"boss_stagger"]:
		_check(_heard.has(cue), "%s is heard in the fight" % cue)
	boss.position.y = boss._floor
	boss.health = Tollkeeper.MAX_HEALTH / 2 + 1
	boss.begin(Tollkeeper.State.RECOVER)
	boss.take_slash(_room().player)
	await _wait(1.7)
	_check(boss.enraged and Sound.music_track() == &"boss_rage", "its rage has its own music")
	_check(_heard.has(&"boss_hit") and _heard.has(&"boss_hurt"), "a bite is heard, and so is the pain")
	boss.health = 1
	boss.begin(Tollkeeper.State.RECOVER)
	_heard.clear()
	boss.take_slash(_room().player)
	_check(_heard.has(&"boss_fall") and not Sound.fighting, "its fall ends the music")
	await _wait(3.6)
	_check(_heard.count(&"elite_felled") == 1 and Sound.music_track() == &"", "its name stands in silence")
	await _wait(6.5)
	_check(Sound.music_track() == &"market", "then the market's music comes back")


func _room() -> ShallowsRoom:
	return get_tree().current_scene as ShallowsRoom


## Settling onto the floor is the player's own doing, and a creature may notice them at once.
func _only_steps() -> bool:
	return _heard.all(func(cue: StringName) -> bool: return cue in [&"land", &"step", &"sentry", &"flutter", &"skitter", &"arrive", &"sentry_charge", &"dive"])


func _hold(action: StringName, seconds: float) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(seconds if pressed else 0.05)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		print("FAIL: %s" % label)
