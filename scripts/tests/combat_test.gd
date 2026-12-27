extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/combat_test.tscn
## Fights the Room 3 soot mites with real input.

const R3 := "res://scenes/rooms/r3_flooded_street.tscn"
const ROOMS: Array[String] = [
	"res://scenes/rooms/r1_shallows_tutorial.tscn",
	"res://scenes/rooms/r2_shallows_hub.tscn",
	R3,
	"res://scenes/rooms/r4_market_entrance.tscn",
]

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	# Stay out of the way of the room change that follows a defeat.
	get_tree().current_scene = null
	WorldState.new_game()
	var room: TransitionRoom = load(R3).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	var player: CharacterBody2D = room.player
	room.get_node("WalkwaySentry").queue_free()
	room.get_node("WorkshopMoth").queue_free()
	var mite: Area2D = room.get_node("WalkwayMite")
	var other: Area2D = room.get_node("WorkshopMite")
	await _frames(20)

	var start_x := mite.position.x
	await _frames(30)
	_check(not is_equal_approx(mite.position.x, start_x), "the mite walks")

	player.global_position = mite.global_position
	await _frames(10)
	_check(Health.flames == 4, "touching a mite costs one flame")
	_check(absf(player.velocity.x) > 0.0, "the hit knocks the player back")
	player.global_position = mite.global_position
	await _frames(10)
	_check(Health.flames == 4, "no second hit during the safe second")

	await _frames(80)
	for slash in 2:
		# Face right from just left of the mite, then slash.
		player.global_position = mite.global_position + Vector2(-62.0, 0.0)
		player.velocity = Vector2.ZERO
		Input.action_press(&"player_right")
		await _frames(2)
		Input.action_release(&"player_right")
		var event := InputEventAction.new()
		event.action = &"player_hook"
		event.pressed = true
		Input.parse_input_event(event)
		await _frames(20)
		# Step back out of the mite's path, as a player would.
		player.global_position = Vector2(960.0, 374.0)
		await _frames(30)
		if slash == 0:
			_check(is_instance_valid(mite) and mite.health == 1, "one slash wounds the mite")
	_check(not is_instance_valid(mite), "two slashes defeat it")
	_check(Health.flames == 4, "slashing from range costs nothing")

	Health.refill()
	var defeats: Array[StringName] = []
	Respawn.respawned.connect(func(reason, _room, _spawn): defeats.append(reason))
	for hit in 5:
		await _frames(75)
		_check(Health.flames == 5 - hit, "flames left before hit %d" % (hit + 1))
		player.global_position = other.global_position
		await _frames(3)
	await _frames(120)
	_check(defeats == [Respawn.REASON_DEFEAT], "five hits send the player back to the lamp once")
	# A defeat now leaves a shade behind, and the lantern cannot hold its fifth flame
	# until that shade is broken. See scripts/tests/shade_test.gd.
	_check(Health.flames == Health.max_flames(), "the lantern refills to what is left after defeat")
	_check(Health.cracked and Health.max_flames() == Health.MAX_FLAMES - 1,
			"a defeat costs a flame until the shade is reclaimed")
	Health.reclaim()

	await _test_moth()
	await _test_sentry()
	await _test_boss()
	await _test_fight_rhythm()
	await _test_arena()
	await _test_arena_checkpoint()
	await _test_oil_and_dash()
	await _test_rooms()
	print("Combat tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Loads a room alone, keeps one enemy and stands the player where it can see them.
func _open(enemy_name: String, offset: Vector2) -> TransitionRoom:
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
		await _frames(2)
	WorldState.new_game()
	var room: TransitionRoom = load(R3).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.name != enemy_name:
			enemy.queue_free()
	var home: Vector2 = room.get_node(enemy_name).position
	room.player.position = Vector2(home.x + offset.x, offset.y)
	await _frames(5)
	return room


func _slash() -> void:
	_press(&"player_hook", true)


## A real event, so the player's own input handling sees it. Input.action_press alone is not
## enough: the jump reads is_action_just_pressed, which a bare state change can miss.
func _press(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _test_moth() -> void:
	var room := await _open("WorkshopMoth", Vector2(-90.0, 680.0))
	var moth: Area2D = room.get_node("WorkshopMoth")
	var home := moth.position
	for i in 240:
		if Health.flames < Health.MAX_FLAMES:
			break
		await _frames(1)
	_check(Health.flames == 4, "the moth dives and hits a player who stands still")
	_check(moth.position.distance_to(home) > 40.0, "it leaves its perch to do so")
	Health.refill()
	moth.take_slash(room.player)
	await _frames(30)
	_check(not is_instance_valid(moth), "one slash defeats a moth")


func _test_sentry() -> void:
	var room := await _open("WalkwaySentry", Vector2(-150.0, 374.0))
	var sentry: Area2D = room.get_node("WalkwaySentry")
	_check(sentry.state == sentry.State.WINDUP, "the sentry warns before charging")
	sentry.take_slash(room.player)
	_check(sentry.health == 4, "slashes ring off while it is guarded")
	# Get out of the way of the charge.
	room.player.position = Vector2(400.0, 374.0)
	for i in 180:
		if sentry.state == sentry.State.RECOVER:
			break
		await _frames(1)
	_check(sentry.state == sentry.State.RECOVER, "it pants after the charge")
	room.player.position = sentry.position + Vector2(-62.0, 0.0)
	room.player.velocity = Vector2.ZERO
	Input.action_press(&"player_right")
	await _frames(2)
	Input.action_release(&"player_right")
	_slash()
	await _frames(30)
	_check(sentry.health == 3, "a real slash counts while it pants")
	for hit in 3:
		sentry.take_slash(room.player)
	await _frames(30)
	_check(not is_instance_valid(sentry), "four hits defeat it")


## Arriving in a room must never put the player in immediate danger.
func _test_rooms() -> void:
	for path: String in ROOMS:
		var probe: TransitionRoom = load(path).instantiate()
		var spawns: Array[StringName] = []
		for spawn in probe.get_node("Spawns").get_children():
			spawns.append(spawn.name)
		probe.free()
		for spawn_name in spawns:
			if get_tree().current_scene != null:
				get_tree().current_scene.queue_free()
				await _frames(2)
			WorldState.new_game()
			Health.refill()
			var room: TransitionRoom = load(path).instantiate()
			get_tree().root.add_child(room)
			get_tree().current_scene = room
			room.player.global_position = room.get_node("Spawns/%s" % spawn_name).global_position
			await _frames(240)
			_check(Health.flames == Health.MAX_FLAMES, "%s is safe to arrive at in %s" % [spawn_name, path.get_file()])


func _load_market(at: Vector2) -> TransitionRoom:
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
		await _frames(2)
	Health.refill()
	var room: TransitionRoom = load(ROOMS[3]).instantiate()
	get_tree().root.add_child(room)
	get_tree().current_scene = room
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy.name != "Tollkeeper":
			enemy.queue_free()
	room.player.position = at
	await _frames(5)
	return room


func _wait_for(boss: Node, wanted: int) -> void:
	for i in 900:
		if boss.state == wanted:
			return
		await _frames(1)
	_check(false, "boss reaches state %d" % wanted)


## Puts the player somewhere safe and well, then asks the boss for one attack.
func _face_off(boss: Node, player: CharacterBody2D, at: float, attack: int) -> void:
	boss.waves.clear()
	boss.position = Vector2(2240.0, 405.0)
	player.position = Vector2(at, 405.0)
	player.velocity = Vector2.ZERO
	# Staggered, it neither moves nor hurts while the case is set up.
	boss.begin(boss.State.STAGGER)
	await _frames(70)
	Health.refill()
	boss.waves.clear()
	boss.bells.clear()
	boss._direction = 1.0 if at > 2240.0 else -1.0
	boss.begin(attack)


func _test_boss() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(1700.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	var stairs: Node2D = room.get_node("Geometry/AuctionStairs")
	# Read from the warden, not written in: the hall has moved once already, to clear the Sluice.
	var left: float = boss.arena_left
	_check(boss.state == boss.State.SLEEP, "it waits until the player steps in")
	# R4's puzzle is required progress and this fight is not (docs/LT-064.md 7), so the
	# auction stairs to the balcony and SW2 must stay usable while the warden is alive.
	_check(stairs.visible, "the stairs stay up while it lives")
	_check(not stairs.get_node(^"Slope").disabled, "and can still be climbed")
	player.position = Vector2(boss.trigger_x + 20.0, 405.0)
	await _frames(5)
	_check(boss.state == boss.State.INTRO, "stepping in starts the entrance")
	boss.take_slash(player)
	_check(boss.health == boss.MAX_HEALTH, "no free hits during the entrance")
	await _wait_for(boss, boss.State.IDLE)

	Input.action_press(&"player_left")
	await _frames(70)
	Input.action_release(&"player_left")
	_check(player.position.x > left - 40.0, "the gate shuts the player in")

	await _face_off(boss, player, 2120.0, boss.State.SLAM_UP)
	await _frames(60)
	_check(Health.flames < 5, "the slam hits a player in front of it")

	await _face_off(boss, player, left + 40.0, boss.State.THROW_WIND)
	await _frames(110)
	_check(Health.flames < 5, "the thrown anchor hits a player who stands still")

	await _face_off(boss, player, left + 90.0, boss.State.THROW_WIND)
	for i in 120:
		if boss.state == boss.State.THROW and absf(boss.anchor_x - player.position.x) < 140.0:
			break
		await _frames(1)
	Input.action_press(&"player_jump")
	await _frames(32)
	var ducked: int = Health.flames
	Input.action_release(&"player_jump")
	_check(ducked == 5, "the thrown anchor can be jumped")

	await _face_off(boss, player, 2000.0, boss.State.LEAP_WIND)
	await _wait_for(boss, boss.State.LAND)
	await _frames(3)
	_check(Health.flames < 5, "the leap crushes a player who stands still")

	await _face_off(boss, player, 2000.0, boss.State.LEAP_WIND)
	await _wait_for(boss, boss.State.LEAP)
	Input.action_press(&"player_right")
	Input.action_press(&"player_sprint")
	await _frames(40)
	Input.action_release(&"player_right")
	Input.action_release(&"player_sprint")
	_check(Health.flames == 5, "running under the leap avoids it")

	# A real slash from in front of it.
	await _face_off(boss, player, 2140.0, boss.State.STAGGER)
	await _frames(10)
	var before: int = boss.health
	await _hold(&"player_right", 6)
	_slash()
	await _frames(30)
	_check(boss.health == before - boss.SLASH_DAMAGE, "a real slash wounds it")

	boss.begin(boss.State.IDLE)
	while boss.health > boss.MAX_HEALTH / 2:
		boss.take_slash(player)
	_check(boss.state == boss.State.ROAR and boss.enraged, "half health starts the second phase")
	await _wait_for(boss, boss.State.IDLE)
	await _face_off(boss, player, 2000.0, boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.SLAM)
	_check(boss.bells.size() == 2, "bells fall in the second phase")
	Health.refill()
	player.position = Vector2(boss.bells[0].x, 405.0)
	boss.waves.clear()
	await _frames(100)
	_check(Health.flames < 5, "a bell hits a player under it")

	boss.begin(boss.State.IDLE)
	while boss.health > 0:
		boss.take_slash(player)
	_check(WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED), "it can be defeated")
	_check(WorldState.has_ability(Ids.LANTERN_DASH), "beating it wins the dash")
	await get_tree().create_timer(3.5, true, false, true).timeout
	_check(not is_instance_valid(boss), "it collapses and is gone")
	_check(stairs.visible, "the stairs are still there once it falls")
	Health.refill()
	player.position = Vector2(left + 40.0, 405.0)
	await _hold(&"player_left", 70)
	_check(player.position.x < left, "the gate is open again")

	room = await _load_market(Vector2(1700.0, 405.0))
	_check(not room.has_node("Tollkeeper") or room.get_node("Tollkeeper").is_queued_for_deletion(),
			"a defeated boss stays defeated")
	await _frames(5)
	_check(room.get_node("Geometry/AuctionStairs").visible, "and its stairs stay usable")

## The fight's rhythm is read, dodge, punish. These hold it to that: every blow is marked on
## the floor first, nothing hurts the player outside a marked blow, and a dodge buys a window
## long enough to strike or to heal in.
func _test_fight_rhythm() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(1700.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player

	player.position = Vector2(boss.trigger_x + 20.0, 405.0)
	await _frames(5)
	# The arena spawn still exists and still sits by the gate, but stepping in no longer
	# makes it the active checkpoint: that would overwrite the lamp the player actually lit
	# and send a Reset in R2 back to R4 (LT-018, LT-052).
	_check(WorldState.checkpoint_room != Ids.R4 or WorldState.checkpoint_spawn != Ids.SPAWN_ARENA,
			"stepping in does not steal the active checkpoint")
	var gate: Node2D = room.find_spawn(Ids.SPAWN_ARENA)
	_check(absf(gate.position.x - boss.arena_left) < 200.0, "the arena spawn is still beside the arena")
	await _wait_for(boss, boss.State.IDLE)

	# Each wind-up names the ground its blow will cover.
	await _face_off(boss, player, 2120.0, boss.State.SLAM_UP)
	var slam_zone: Vector2 = boss.marked_zone()
	_check(slam_zone != Vector2.ZERO and player.position.x > slam_zone.x and player.position.x < slam_zone.y,
			"the slam marks the floor it is about to cover")
	_check(Health.flames == 5, "and the wind-up itself takes nothing")
	await _wait_for(boss, boss.State.SLAM)
	await _frames(3)
	_check(Health.flames < 5, "standing in the marked ground is what costs a flame")

	await _face_off(boss, player, 2000.0, boss.State.LEAP_WIND)
	var leap_zone: Vector2 = boss.marked_zone()
	_check(leap_zone != Vector2.ZERO and absf((leap_zone.x + leap_zone.y) * 0.5 - boss._leap_to) < 1.0,
			"the leap marks where it will land, before it jumps")

	await _face_off(boss, player, boss.arena_left + 40.0, boss.State.THROW_WIND)
	var throw_zone: Vector2 = boss.marked_zone()
	_check(throw_zone.y - throw_zone.x > 400.0, "the thrown anchor marks its whole lane")

	# Winded, it is the player's turn.
	await _face_off(boss, player, 2200.0, boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.RECOVER)
	Health.refill()
	player.position = Vector2(boss.position.x, 405.0)
	await _frames(20)
	_check(boss.state == boss.State.RECOVER and Health.flames == 5,
			"a winded warden is safe to stand against")
	_check(boss.RECOVER_TIME > Health.HEAL_TIME,
			"and winded lasts longer than a heal, so a clean dodge can pay for one")
	var before: int = boss.health
	boss.take_slash(player)
	_check(boss.health == before - boss.SLASH_DAMAGE, "it can be struck while winded")

	# The turn into the second phase cannot be dodged, so it must not wound.
	await _face_off(boss, player, 2240.0, boss.State.STAGGER)
	player.position = Vector2(boss.position.x, 405.0)
	await _frames(5)
	Health.refill()
	boss.enraged = false
	boss.health = boss.MAX_HEALTH / 2 + 1
	boss.take_slash(player)
	await _frames(30)
	_check(boss.state == boss.State.ROAR, "half health turns the fight")
	_check(Health.flames == 5, "the turn takes no flame from a player standing against it")
	_check(absf(player.position.x - boss.position.x) > 30.0, "it throws them clear instead")

	# It cannot be answered by counting.
	var seen: Array[int] = []
	for i in 40:
		player.position = Vector2(boss.position.x - 280.0, 405.0)
		boss.begin(boss.State.IDLE)
		boss._choose(player)
		seen.append(boss.state)
	var longest := 1
	var run := 1
	for i in range(1, seen.size()):
		run = run + 1 if seen[i] == seen[i - 1] else 1
		longest = maxi(longest, run)
	_check(longest <= 2, "it never opens with the same attack three times running")
	_check(seen.count(boss.State.SLAM_UP) > 0 and seen.count(boss.State.THROW_WIND) > 0
			and seen.count(boss.State.LEAP_WIND) > 0, "and at mid range it uses all three")


## A flat corridor gives the player nothing to do but walk left and right. These hold the arena
## to offering height: planks to reach, to dodge a ground blow from, and to jump at its head from
## — and hold the warden to having an answer, so a plank is a refuge and not a hiding place.
func _test_arena() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(1700.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	var floor_y := 405.0
	var rise: float = player.jump_speed * player.jump_speed / (2.0 * player.gravity)

	var crate: Node2D = room.get_node("Geometry/TollCrateWest")
	var west: Node2D = room.get_node("Geometry/TollPlankWest")
	var high: Node2D = room.get_node("Geometry/TollPlankHigh")
	var east: Node2D = room.get_node("Geometry/TollPlankEast")

	# A climb out of the warden's reach, one jump at a time: crate, plank, perch.
	_check(floor_y - crate.position.y < rise, "the crates can be stepped onto from the floor")
	_check(crate.position.y - west.position.y < rise and crate.position.y - east.position.y < rise,
			"and the planks from the crates")
	_check(west.position.y - high.position.y < rise, "and the high perch from the planks")
	for plank: Node2D in [crate, west, high, east]:
		_check(plank.position.x > boss.arena_left and plank.position.x < boss.arena_right,
				"%s is inside the arena" % plank.name)
	# All of it is jumped up through, so nothing in the climb walls off the walkway.
	for plank: Node2D in [crate, west, high, east]:
		_check(plank.one_way, "%s can be jumped up through, not walked into" % plank.name)

	# And it really is solid: given the jump's own launch speed from the crate, the player lands
	# on the plank. The launch is set directly because this harness cannot deliver a jump press --
	# the player polls is_action_just_pressed, which does not register from a headless script.
	player.position = Vector2(west.position.x + 50.0, crate.position.y)
	await _frames(10)
	player.velocity.y = -player.jump_speed
	await _frames(60)
	_check(player.is_on_floor() and absf(player.position.y - west.position.y) < 2.0,
			"and a jump from the crate lands the player on the plank")

	# From up there a ground blow passes beneath.
	Health.refill()
	boss.waves.clear()
	boss.bells.clear()
	boss.position = Vector2(west.position.x + 120.0, floor_y)
	boss._direction = -1.0
	player.position = Vector2(west.position.x + 50.0, west.position.y)
	boss.begin(boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.SLAM)
	await _frames(4)
	_check(Health.flames == 5, "a slam passes under a player on the planks")
	_check(boss.bells.size() > 0 and absf(boss.bells[0].x - player.position.x) < 40.0,
			"but it shakes a bell loose overhead, so the planks are no hiding place")

	# In the second phase the bells come from where they hang, with a lane between them.
	boss.enraged = true
	for i in 30:
		boss.bells.clear()
		player.position = Vector2(2000.0, floor_y)
		boss._drop_bells(player)
		_require(boss.bells.size() == 2, "two bells come down in the second phase")
		_require(absf(boss.bells[0].x - boss.bells[1].x) > 200.0,
				"and never close enough to seal the floor")
	_check(true, "second-phase bells always leave a lane between them")
	var posts: Array[float] = []
	for post in boss.BELL_POSTS:
		posts.append(boss._bell_x(post))
	_check(posts[0] > boss.arena_left and posts[boss.BELL_POSTS - 1] < boss.arena_right,
			"the bells hang inside the hall")


## Like _check, but only reports the first failure of a loop.
func _require(passed: bool, what: String) -> void:
	if not passed and not _quiet.has(what):
		_quiet.append(what)
		_check(false, what)


var _quiet: Array[String] = []


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


func _test_oil_and_dash() -> void:
	var room := await _open("WorkshopMite", Vector2(400.0, 680.0))
	var player: CharacterBody2D = room.player
	var mite: Area2D = room.get_node("WorkshopMite")
	Health.refill()
	_check(Health.oil == 0, "a new game starts with no oil")
	mite.take_slash(player)
	_check(Health.oil == 1, "a wounding slash fills oil")
	_check(Engine.time_scale < 1.0, "the hit freezes for a moment")
	await get_tree().create_timer(0.3, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, 1.0), "time runs again")

	mite.queue_free()
	await _frames(10)
	for extra in 2:
		Health.add_oil()
	Health.flames = 3
	await _hold(&"player_heal", 20)
	_check(Health.flames == 3, "a short press does not heal")
	await _hold(&"player_heal", 70)
	_check(Health.flames == 4 and Health.oil == 0, "holding heal spends three oil on a flame")

	var from := player.position.x
	await _hold(&"player_dash", 3)
	await _frames(20)
	_check(absf(player.position.x - from) < 5.0, "no dash before the boss is beaten")
	WorldState.gain_ability(Ids.LANTERN_DASH)
	player.position = Vector2(400.0, 680.0)
	await _frames(5)
	await _hold(&"player_right", 2)
	await _frames(10)
	from = player.position.x
	await _hold(&"player_dash", 3)
	await _frames(25)
	_check(player.position.x - from > 90.0, "the dash carries the player forward")


## LT-018 / LT-052: walking into the warden's hall must not move the player's checkpoint.
## It used to: _wake() wrote R4/arena over the active lamp, so a player who stepped in, left
## by the auction stairs, took the ferry to R2 and pressed Reset woke up back in R4.
func _test_arena_checkpoint() -> void:
	var room := await _load_market(Vector2(1700.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_FROM_R4)
	var before_room: StringName = WorldState.checkpoint_room
	var before_spawn: StringName = WorldState.checkpoint_spawn

	# Step into the hall so the fight starts for real.
	player.position = Vector2(boss.trigger_x + 20.0, 405.0)
	await _frames(10)
	_check(boss.state != boss.State.SLEEP, "stepping in wakes the warden")
	_check(WorldState.checkpoint_room == before_room and WorldState.checkpoint_spawn == before_spawn,
			"entering the arena leaves the active checkpoint alone")

	# Climb back out the way the auction stairs now allow.
	player.position = Vector2(boss.arena_left - 260.0, 405.0)
	await _frames(20)
	_check(boss.state == boss.State.SLEEP, "leaving the hall puts the warden back to sleep")
	_check(boss.health == boss.MAX_HEALTH, "and the fight resets rather than staying half-fought")
	_check(WorldState.checkpoint_room == before_room,
			"the checkpoint is still the lamp the player actually lit")
