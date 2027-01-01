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
	await _frames(520)
	_check(defeats == [Respawn.REASON_DEFEAT], "five hits send the player back to the lamp once")
	_check(Health.flames == Health.MAX_FLAMES, "the lantern is whole again after a defeat")
	_check(Health.oil == 0, "a defeat spills the oil")

	await _test_moth()
	await _test_sentry()
	await _test_boss()
	await _test_fight_rhythm()
	await _test_attack_boundaries()
	await _test_warden_moves()
	await _test_arena_checkpoint()
	await _test_oil_and_dash()
	await _test_flare()
	await _test_slash_spam()
	await _test_overlapping_hit_stop()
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


## Where the cases below stand the warden: mid-hall, with room on both sides.
const POST_X := 4100.0


## Puts the player somewhere safe and well, `away` from the warden, then asks it for one attack.
func _face_off(boss: Node, player: CharacterBody2D, away: float, attack: int) -> void:
	_clear(boss)
	boss.position = Vector2(POST_X, 405.0)
	player.position = Vector2(POST_X + away, 405.0)
	player.velocity = Vector2.ZERO
	# Staggered, it neither moves nor hurts while the case is set up.
	boss.begin(boss.State.STAGGER)
	await _frames(70)
	Health.refill()
	_clear(boss)
	boss._direction = signf(away)
	boss.begin(attack)


func _clear(boss: Node) -> void:
	boss.waves.clear()
	boss.bells.clear()
	boss.coals.clear()


func _test_boss() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(3300.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	var left: float = boss.arena_left
	_check(boss.state == boss.State.SLEEP, "it waits until the player steps in")
	# R4's puzzle and the way to R5 are required progress and this fight is not
	# (docs/LT-064.md 7), so everything they need must lie on the near side of its gate.
	for path: String in ["SW1", "Sluice", "SigilChest", "Floodgate", "ArchiveDoor", "Spawns/from_r5", "Geometry/AuctionStairs"]:
		_require(room.get_node(path).global_position.x < left - 60.0, "%s lies outside the warden's hall" % path)
	_check(true, "the market, the Floodgate and the Archive door all lie outside its hall")
	_check(boss.arena_right - left > 1200.0, "the hall is wider than the screen")
	# On foot from the lift: through the open Floodgate, past the Archive door and into the hall.
	WorldState.set_flag(Ids.R4_SWITCH_LOW)
	WorldState.set_flag(Ids.R4_SWITCH_HIGH)
	player.position = room.get_node("Spawns/from_r5").global_position
	await _frames(60)
	Input.action_press(&"player_right")
	for i in 300:
		if player.position.x > boss.trigger_x:
			break
		_require(boss.state == boss.State.SLEEP, "it sleeps until the trigger")
		await _frames(1)
	Input.action_release(&"player_right")
	await _frames(3)
	_check(boss.state == boss.State.INTRO, "the open Floodgate leads into the hall, and stepping in starts the entrance")
	boss.take_slash(player)
	boss.take_flare(player)
	_check(boss.health == boss.MAX_HEALTH, "no free hits during the entrance")
	await _wait_for(boss, boss.State.IDLE)

	boss.set_physics_process(false)
	var oil_before: int = Health.oil
	boss.take_slash(player)
	_check(boss.health == boss.MAX_HEALTH - 1 and Health.oil == oil_before, "a swing only chips the shuttered armour, and pays no oil")
	boss.take_flare(player)
	_check(boss.health == boss.MAX_HEALTH - 1 - boss.FLARE_SWINGS and Health.oil == oil_before,
			"a flare counts as four swings on the warden and pays no oil")
	boss.health = boss.MAX_HEALTH
	boss.begin(boss.State.RECOVER)
	boss.take_slash(player)
	_check(boss.health == boss.MAX_HEALTH - boss.OPEN_DAMAGE and Health.oil == oil_before + 1,
			"the open lantern takes four times that, and pays")
	boss.health = boss.MAX_HEALTH
	boss.begin(boss.State.IDLE)
	boss.set_physics_process(true)

	player.position = Vector2(left + 60.0, 405.0)
	Input.action_press(&"player_left")
	await _frames(40)
	Input.action_release(&"player_left")
	_check(player.position.x > left - 40.0, "the gate shuts the player in")

	await _face_off(boss, player, -120.0, boss.State.SLAM_UP)
	await _frames(60)
	_check(Health.flames < 5, "the slam hits a player in front of it")

	await _face_off(boss, player, -500.0, boss.State.THROW_WIND)
	await _frames(110)
	_check(Health.flames < 5, "the thrown anchor hits a player who stands still")

	await _face_off(boss, player, -500.0, boss.State.THROW_WIND)
	for i in 120:
		if boss.state == boss.State.THROW and absf(boss.anchor_x - player.position.x) < 200.0:
			break
		await _frames(1)
	Input.action_press(&"player_jump")
	await _frames(32)
	var ducked: int = Health.flames
	Input.action_release(&"player_jump")
	_check(ducked == 5, "the thrown anchor can be jumped")

	await _face_off(boss, player, -300.0, boss.State.LEAP_WIND)
	await _wait_for(boss, boss.State.LAND)
	await _frames(3)
	_check(Health.flames < 5, "the leap crushes a player who stands still")

	await _face_off(boss, player, -300.0, boss.State.LEAP_WIND)
	await _wait_for(boss, boss.State.LEAP)
	Input.action_press(&"player_right")
	Input.action_press(&"player_sprint")
	await _frames(40)
	Input.action_release(&"player_right")
	Input.action_release(&"player_sprint")
	_check(Health.flames == 5, "running under the leap avoids it")

	# A real slash from in front of it.
	await _face_off(boss, player, -100.0, boss.State.STAGGER)
	await _frames(10)
	var before: int = boss.health
	await _hold(&"player_right", 6)
	_slash()
	await _frames(30)
	_check(boss.health == before - boss.OPEN_DAMAGE, "a real slash wounds it")

	boss.begin(boss.State.RECOVER)
	while boss.health > boss.MAX_HEALTH / 2:
		boss.state = boss.State.RECOVER
		boss.take_slash(player)
	_check(boss.state == boss.State.ROAR and boss.enraged, "half health starts the second phase")
	await _wait_for(boss, boss.State.IDLE)
	await _face_off(boss, player, -300.0, boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.SLAM)
	_check(boss.bells.size() == 2, "bells fall in the second phase")
	Health.refill()
	player.position = Vector2(boss.bells[0].x, 405.0)
	player.velocity = Vector2.ZERO
	boss.waves.clear()
	for i in 100:
		boss.waves.clear()
		await _frames(1)
		if boss.bells.is_empty():
			break
	_check(Health.flames < 5, "a bell hits a player under it")

	boss.begin(boss.State.IDLE)
	while boss.health > 0:
		boss.state = boss.State.RECOVER
		boss.take_slash(player)
	_check(WorldState.has_flag(Ids.R4_TOLLKEEPER_DEFEATED), "it can be defeated")
	_check(WorldState.has_ability(Ids.LANTERN_DASH), "beating it wins the dash")
	await get_tree().create_timer(4.5, true, false, true).timeout
	_check(not is_instance_valid(boss), "it collapses and is gone")
	var title := room.get_node_or_null("BigTitle") as BigTitle
	_check(title != null and title.words == "ELITE FELLED" and title.modulate.a == 1.0,
			"ELITE FELLED stands in the room at once")
	_check(title != null and title.line == "LANTERN DASH  -  TAP SPACE", "it names the reward and its configured key")
	_check(title != null and title.z_index < player.z_index + player.sprite.z_index, "it stands behind the player")
	var camera := player.get_node("Camera") as Camera2D
	var words_at := title.get_global_transform_with_canvas().origin
	await _hold(&"player_right", 60)
	_check(title.get_global_transform_with_canvas().origin.distance_to(words_at) < 1.0 and is_equal_approx(camera.zoom.x, 1.0),
			"it does not slide while the player runs")
	await get_tree().create_timer(BigTitle.HOLD + BigTitle.FADE + BigTitle.SETTLE, true, false, true).timeout
	_check(not is_instance_valid(title) and camera.zoom.x > 1.2, "it fades away by itself and the view closes in again")
	Health.refill()
	player.position = Vector2(left + 40.0, 405.0)
	await _hold(&"player_left", 70)
	_check(player.position.x < left - 40.0, "the gate is open again")

	room = await _load_market(Vector2(3300.0, 405.0))
	_check(not room.has_node("Tollkeeper") or room.get_node("Tollkeeper").is_queued_for_deletion(),
			"a defeated boss stays defeated")


## The fight's rhythm is read, dodge, punish. These hold it to that: every blow is marked on
## the floor first, nothing hurts the player outside a marked blow, and a dodge buys a window
## long enough to strike or to heal in.
func _test_fight_rhythm() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(3300.0, 405.0))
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
	await _face_off(boss, player, -120.0, boss.State.SLAM_UP)
	var slam_zone: Vector2 = boss.marked_zone()
	_check(slam_zone != Vector2.ZERO and player.position.x > slam_zone.x and player.position.x < slam_zone.y,
			"the slam marks the floor it is about to cover")
	_check(Health.flames == 5, "and the wind-up itself takes nothing")
	await _wait_for(boss, boss.State.SLAM)
	await _frames(3)
	_check(Health.flames < 5, "standing in the marked ground is what costs a flame")

	await _face_off(boss, player, -300.0, boss.State.LEAP_WIND)
	var leap_zone: Vector2 = boss.marked_zone()
	_check(leap_zone != Vector2.ZERO and absf((leap_zone.x + leap_zone.y) * 0.5 - boss._leap_to) < 1.0,
			"the leap marks where it will land, before it jumps")

	await _face_off(boss, player, -600.0, boss.State.THROW_WIND)
	var throw_zone: Vector2 = boss.marked_zone()
	_check(throw_zone == Vector2(POST_X - boss.THROW_REACH - boss.THROW_RADIUS, POST_X + boss.THROW_RADIUS),
			"the thrown anchor marks its lane and damage radius")

	# Winded, it is the player's turn.
	await _face_off(boss, player, -80.0, boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.RECOVER)
	Health.refill()
	player.position = Vector2(boss.position.x, 405.0)
	await _frames(20)
	_check(boss.state == boss.State.RECOVER and Health.flames == 5,
			"a winded warden is safe to stand against")
	_check(boss.RECOVER_TIME * 0.78 > Health.HEAL_TIME,
			"and winded lasts longer than a heal in either phase, so a clean dodge can pay for one")

	# The turn into the second phase cannot be dodged, so it must not wound.
	await _face_off(boss, player, -10.0, boss.State.STAGGER)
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
	boss.set_physics_process(false)
	for late: bool in [false, true]:
		boss.enraged = late
		var seen: Array[int] = []
		for i in 200:
			_clear(boss)
			player.position = Vector2(boss.position.x - (280.0 if i % 2 == 0 else 120.0), 405.0)
			boss._choose(player)
			seen.append(boss.state)
		var longest := 1
		var run := 1
		for i in range(1, seen.size()):
			run = run + 1 if seen[i] == seen[i - 1] else 1
			longest = maxi(longest, run)
		var kinds: Dictionary[int, bool] = {}
		for one in seen:
			kinds[one] = true
		_check(longest <= 2, "it never opens with the same attack three times running")
		_check(kinds.size() == (7 if late else 5), "phase %d uses all its attacks (%d)" % [2 if late else 1, kinds.size()])
	boss.set_physics_process(true)
	boss.enraged = false


func _test_attack_boundaries() -> void:
	WorldState.new_game()
	var room: TransitionRoom = await _load_market(Vector2(3300.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	boss.set_physics_process(false)
	player.set_physics_process(false)
	boss.position = Vector2(POST_X, 405.0)
	for direction: float in [-1.0, 1.0]:
		boss.begin(boss.State.IDLE)
		boss._direction = direction
		boss.begin(boss.State.SLAM_UP)
		var slam: Vector2 = boss.marked_zone()
		var front: float = slam.x if direction < 0.0 else slam.y
		var rear: float = slam.y if direction < 0.0 else slam.x
		for offset: float in [-1.0, 1.0]:
			player.position = Vector2(front + direction * offset, 405.0)
			await _frames(3)
			Health.refill()
			boss.begin(boss.State.SLAM_UP)
			boss.begin(boss.State.SLAM)
			boss._physics_process(0.0)
			_check((Health.flames < Health.MAX_FLAMES) == (offset < 0.0),
					"slam follows its far marker (direction %s, offset %s)" % [direction, offset])
			_clear(boss)
			boss.begin(boss.State.IDLE)
		player.position = Vector2(rear - direction * 5.0, 405.0)
		await _frames(3)
		_check(boss.overlaps_body(player), "the player overlaps the warden just behind the slam marker")
		Health.refill()
		boss.begin(boss.State.SLAM)
		boss.waves.clear()
		boss._physics_process(0.0)
		_check(Health.flames == Health.MAX_FLAMES, "touching behind the marked slam is safe")

		boss.begin(boss.State.THROW_WIND)
		var lane: Vector2 = boss.marked_zone()
		var reach: float = POST_X + direction * boss.THROW_REACH
		var far_edge: float = lane.x if direction < 0.0 else lane.y
		var near_edge: float = lane.y if direction < 0.0 else lane.x
		_check(far_edge == reach + direction * boss.THROW_RADIUS
				and near_edge == boss.position.x - direction * boss.THROW_RADIUS,
				"throw marks the endpoint and both radii (direction %s)" % direction)
		boss.begin(boss.State.THROW)
		for offset: float in [-1.0, 1.0]:
			player.position = Vector2(far_edge + direction * offset, 405.0)
			await _frames(3)
			Health.refill()
			boss._timer = boss._throw_time * 0.5
			boss._physics_process(0.0)
			_check(is_equal_approx(boss.anchor_x, reach)
					and (Health.flames < Health.MAX_FLAMES) == (offset < 0.0),
					"throw follows its far marker (direction %s, offset %s)" % [direction, offset])
		player.position = Vector2(near_edge - direction * 5.0, 405.0)
		await _frames(3)
		_check(boss.overlaps_body(player), "the player overlaps the warden behind the throw lane")
		Health.refill()
		boss._timer = boss._throw_time
		boss._physics_process(0.0)
		_check(Health.flames == Health.MAX_FLAMES, "touching behind the marked throw is safe")

		# The whirl clears the ground on both sides, and no further than it says.
		for offset: float in [-1.0, 1.0]:
			player.position = Vector2(POST_X + direction * (boss.WHIRL_REACH + offset), 405.0)
			await _frames(3)
			Health.refill()
			boss.begin(boss.State.WHIRL_WIND)
			_check(boss.marked_zone() == Vector2(POST_X - boss.WHIRL_REACH, POST_X + boss.WHIRL_REACH), "the whirl marks both sides")
			boss.begin(boss.State.WHIRL)
			boss._physics_process(0.0)
			_check((Health.flames < Health.MAX_FLAMES) == (offset < 0.0),
					"whirl follows its marker (direction %s, offset %s)" % [direction, offset])


## What hacking at the armour is worth, and what the new attacks promise.
func _test_warden_moves() -> void:
	WorldState.new_game()
	var room := await _load_market(Vector2(3300.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	player.position = Vector2(boss.trigger_x + 20.0, 405.0)
	await _frames(5)
	await _wait_for(boss, boss.State.IDLE)

	# Spamming at its feet: the armour is chipped, and answered.
	await _face_off(boss, player, -90.0, boss.State.IDLE)
	var before: int = boss.health
	for i in boss.PATIENCE:
		boss.take_slash(player)
	await _frames(2)
	_check(before - boss.health == boss.PATIENCE and boss.state == boss.State.WHIRL_WIND,
			"four swings at the armour are answered with the whirl")
	await _wait_for(boss, boss.State.RECOVER)
	_check(Health.flames == 4, "and it catches a player who stays")
	_check(boss._span < boss.RECOVER_TIME * 0.6, "who then gets only half an opening")

	# A player who runs from the marker is out of it in time, and the wave behind can be jumped.
	await _face_off(boss, player, -90.0, boss.State.WHIRL_WIND)
	await _frames(12)
	await _hold(&"player_left", 45)
	await _wait_for(boss, boss.State.RECOVER)
	_check(Health.flames == 5, "running from the whirl at its mark is enough, without a sprint")
	_check(is_equal_approx(boss._span, boss.RECOVER_TIME), "and earns the whole opening")

	# Just outside the slam, its shockwave gives time to jump.
	await _face_off(boss, player, -200.0, boss.State.SLAM_UP)
	await _wait_for(boss, boss.State.SLAM)
	await _frames(10)
	Input.action_press(&"player_jump")
	await _frames(45)
	Input.action_release(&"player_jump")
	_check(Health.flames == 5, "a shockwave can be jumped from the edge of the slam")

	# Coals leave ground between them.
	await _face_off(boss, player, -350.0, boss.State.EMBER_WIND)
	_check(boss.coals.size() == 5, "the lantern throws five coals")
	for i in range(1, boss.coals.size()):
		_require(absf(boss.coals[i].to_x - boss.coals[i - 1].to_x) >= boss.EMBER_RADIUS * 2.0 + 60.0, "two coals leave room between them")
	player.position.x += 65.0
	await _wait_for(boss, boss.State.RECOVER)
	await _frames(60)
	_check(Health.flames == 5 and not boss.coals.is_empty(), "standing between the fires is safe")
	await _face_off(boss, player, -350.0, boss.State.EMBER_WIND)
	await _wait_for(boss, boss.State.EMBER)
	_check(boss.is_open(), "it bares its lantern to throw them")
	await _wait_for(boss, boss.State.RECOVER)
	_check(Health.flames < 5, "standing where one falls is not safe")

	# The second phase: the toll, and the fall from the rafters.
	boss.enraged = true
	await _face_off(boss, player, -500.0, boss.State.TOLL_WIND)
	var fallen: Dictionary[float, bool] = {}
	for i in 220:
		for bell: Vector3 in boss.bells:
			fallen[bell.x] = true
		if boss.bells.size() == 2:
			_require(absf(boss.bells[0].x - boss.bells[1].x) > 200.0, "bells never come close enough to seal the floor")
		await _frames(1)
	_check(fallen.size() == boss.rack.posts, "the toll brings every bell down once (%d)" % fallen.size())
	_check(boss.rack.post_x(0) > boss.arena_left and boss.rack.post_x(5) < boss.arena_right, "the bells hang inside the hall")
	boss.enraged = true
	await _face_off(boss, player, -300.0, boss.State.HAUL)
	await _wait_for(boss, boss.State.DROP_WIND)
	_check(boss.position.y < -300.0, "it hauls itself up out of sight")
	await _frames(24)
	var promised: Vector2 = boss.marked_zone()
	player.position.x += 260.0
	await _wait_for(boss, boss.State.DROP)
	_check(boss.marked_zone() == Vector2.ZERO and absf(boss.position.x - (promised.x + promised.y) * 0.5) < 1.0,
			"and falls where it last marked, not where the player went")
	for left_over in [2, 1]:
		await _wait_for(boss, boss.State.HAUL)
		_check(boss._falls_left == left_over, "it falls again (%d to come)" % left_over)
		await _wait_for(boss, boss.State.DROP)
	await _wait_for(boss, boss.State.RECOVER)
	_check(is_equal_approx(boss.position.y, 405.0), "and is back on the floor after the third")

	# Leaving puts everything back.
	player.position = Vector2(3200.0, 405.0)
	await _frames(3)
	_check(boss.state == boss.State.SLEEP and boss.health == boss.MAX_HEALTH and not boss.enraged
			and boss.position == boss._initial_position and boss.waves.is_empty() and boss.bells.is_empty() and boss.coals.is_empty(),
			"a player taken out of the hall resets the fight")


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


func _press_special() -> void:
	var event := InputEventAction.new()
	event.action = &"player_special"
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)


func _flares() -> int:
	return get_tree().current_scene.find_children("*", "LanternFlare", true, false).size()


func _test_flare() -> void:
	var on_q := InputMap.action_get_events(&"player_special").any(func(event: InputEvent) -> bool:
		return event is InputEventKey and event.physical_keycode == KEY_Q)
	_check(on_q, "the special is on Q")
	var room := await _open("WalkwayMite", Vector2(760.0, 374.0))
	var player: CharacterBody2D = room.player
	var mite: Area2D = room.get_node("WalkwayMite")
	player.position = Vector2(760.0, 374.0)
	mite.set_physics_process(false)
	mite.position.x = 940.0
	mite.health = 5
	var second: Area2D = mite.duplicate()
	room.add_child(second)
	second.set_physics_process(false)
	second.position = Vector2(1000.0, mite.position.y)
	second.health = 5
	player._face(1.0)
	await _frames(10)

	Health.oil = 2
	await _press_special()
	await _frames(20)
	_check(_flares() == 0 and Health.oil == 2, "no flare without three oil, and none is spent")

	Health.oil = 4
	await _press_special()
	await _frames(12)
	_check(_flares() == 1, "the special throws one flare")
	_check(Health.oil == 1, "a flare costs three oil")
	await _frames(70)
	_check(mite.health == 3 and second.health == 3, "it burns through every creature in line, once each")
	_check(Health.oil == 1, "its wounds pay no oil back")
	_check(_flares() == 0, "it burns out at the end of its reach")

	# Hit before the fire leaves the lantern: the cast is lost, the oil is not.
	Health.oil = 3
	Health._safe_left = 0.0
	await _press_special()
	player.take_hit(player.position.x + 10.0)
	await _frames(30)
	_check(_flares() == 0 and Health.oil == 3, "a hit during the wind-up cancels it and keeps the oil")

	# In the air he hangs behind the flare instead of dropping.
	await _frames(40)
	player.position = Vector2(760.0, 300.0)
	player.velocity = Vector2.ZERO
	await _press_special()
	var height := player.position.y
	await _frames(8)
	_check(absf(player.position.y - height) < 2.0, "casting in the air hangs in place")
	await _frames(60)

	# A wall stops it, even one the lantern is already touching.
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20.0, 200.0)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector2(player.position.x + 28.0, 300.0)
	room.add_child(wall)
	mite.health = 5
	Health.oil = 3
	await _frames(3)
	await _press_special()
	await _frames(60)
	_check(Health.oil == 0 and mite.health == 5, "a wall stops the flare")

	room = await _open("WalkwaySentry", Vector2(-300.0, 0.0))
	var sentry: Area2D = room.get_node("WalkwaySentry")
	sentry.take_slash(room.player)
	_check(sentry.health == 4, "a slash still rings off a guarded sentry")
	sentry.take_flare(room.player)
	_check(sentry.health == 2, "a flare burns through its armour")
	await get_tree().create_timer(0.3, true, false, true).timeout


## Mashes attack while the directions change at random. Every visible cut must sit on the player,
## upright, on the side they face. An air down slash to the left used to flip all later ones.
func _test_slash_spam() -> void:
	var room := await _open("WalkwayMite", Vector2(700.0, 374.0))
	room.get_node("WalkwayMite").queue_free()
	var player: CharacterBody2D = room.player
	var home := Vector2(700.0, 374.0)
	var slash: AnimatedSprite2D = player.get_node("SlashEffect")
	var directions: Array[StringName] = [&"player_left", &"player_right", &"player_up", &"player_down", &"player_jump"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen: Dictionary[StringName, int] = {}
	var astray := 0
	for tick in 1500:
		if tick % 4 == 0:
			var event := InputEventAction.new()
			event.action = &"player_hook"
			event.pressed = tick % 8 == 0
			Input.parse_input_event(event)
		if tick % 7 == 0:
			for direction in directions:
				if rng.randf() < 0.35:
					Input.action_press(direction)
				else:
					Input.action_release(direction)
		if absf(player.position.x - home.x) > 180.0 or player.position.y > 400.0:
			player.position = home
		await _frames(1)
		if not slash.visible:
			continue
		seen[slash.animation] = seen.get(slash.animation, 0) + 1
		var facing := -1.0 if player.sprite.flip_h else 1.0
		var expected := Transform2D(Vector2(2.0 * facing, 0.0), Vector2(0.0, 2.0), player.global_position)
		if not slash.global_transform.is_equal_approx(expected):
			astray += 1
	for direction in directions:
		Input.action_release(direction)
	_check(seen.size() == 4, "mashing attack uses all four cuts")
	_check(astray == 0, "every cut stays on the player and faces their way (%d astray)" % astray)


func _test_oil_and_dash() -> void:
	var room := await _open("WorkshopMite", Vector2(400.0, 680.0))
	var player: CharacterBody2D = room.player
	var mite: Area2D = room.get_node("WorkshopMite")
	Health.refill()
	WorldState.new_game()
	_check(Health.oil == Health.FLARE_COST, "a new game starts with oil for one flare")
	Health.oil = 0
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
	await _hold(&"player_sprint", 3)
	await _frames(20)
	_check(absf(player.position.x - from) < 5.0, "no dash before the boss is beaten")
	WorldState.gain_ability(Ids.LANTERN_DASH)
	player.position = Vector2(400.0, 680.0)
	await _frames(5)
	await _hold(&"player_right", 2)
	await _frames(10)
	from = player.position.x
	await _hold(&"player_sprint", 3)
	await _frames(25)
	_check(player.position.x - from > 90.0, "a tap of sprint dashes forward")

	# A held press is a sprint from start to finish, never a dash.
	player.position = Vector2(400.0, 680.0)
	await _frames(40)
	from = player.position.x
	Input.action_press(&"player_right")
	Input.action_press(&"player_sprint")
	var dashed := false
	for i in 16:
		await _frames(1)
		dashed = dashed or player._dash_left > 0.0
	var ran := player.position.x - from
	Input.action_release(&"player_sprint")
	Input.action_release(&"player_right")
	for i in 5:
		await _frames(1)
		dashed = dashed or player._dash_left > 0.0
	_check(not dashed and ran > 90.0, "holding sprint runs and never dashes (ran %.0f px)" % ran)

	# The burst itself cannot be hurt; the moment it is over, the player can.
	player.position = Vector2(400.0, 680.0)
	Health.refill()
	await _frames(40)
	Input.action_press(&"player_sprint")
	await _frames(3)
	Input.action_release(&"player_sprint")
	await _frames(2)
	var hurt := false
	var ticks := 0
	while player._dash_left > 0.0 and ticks < 30:
		hurt = Health.damage(player, player.position.x + 20.0) or hurt
		ticks += 1
		await _frames(1)
	_check(ticks > 5 and not hurt and Health.flames == 5, "nothing hurts the player during a dash")
	_check(not Health.damage(player, player.position.x + 20.0), "nor in the moment after it")
	await _frames(18)
	_check(Health.damage(player, player.position.x + 20.0), "but they can be hurt again soon after")

	# From any distance the dash reaches, it passes through a mite walking either way.
	for walk: float in [-1.0, 1.0]:
		for gap: float in [10.0, 30.0, 50.0, 70.0]:
			room = await _open("WorkshopMite", Vector2(400.0, 680.0))
			WorldState.gain_ability(Ids.LANTERN_DASH)
			player = room.player
			mite = room.get_node("WorkshopMite")
			Health.refill()
			player.position = Vector2(420.0, 374.0)
			await _frames(20)
			Input.action_press(&"player_right")
			await _frames(3)
			mite.position = Vector2(player.position.x + 35.0 + gap, 374.0)
			mite._home_x = mite.position.x
			mite._direction = walk
			player._dash_tap = player.DASH_TAP_TIME
			await _frames(35)
			Input.action_release(&"player_right")
			_check(Health.flames == 5 and player.position.x > mite.position.x,
					"a dash from %d px passes through a mite walking %s (%d flames, %d px past)" % [gap,
					"away" if walk > 0.0 else "closer", Health.flames, player.position.x - mite.position.x])


func _test_overlapping_hit_stop() -> void:
	var tree: SceneTree = get_tree()
	await tree.create_timer(0.3, true, false, true).timeout
	Engine.time_scale = 0.8
	Juice.impact(Vector2.ZERO, 2.0)
	await tree.create_timer(0.025, true, false, true).timeout
	Juice.impact(Vector2.ZERO, 6.0)
	tree.paused = true
	await tree.create_timer(0.035, true, false, true).timeout
	Juice.impact(Vector2.ZERO, 1.0)
	await tree.create_timer(0.10, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, Juice.FREEZE_SCALE),
			"short hit-stops cannot shorten the later long hit-stop while paused")
	await tree.create_timer(0.25, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, 0.8), "the final hit-stop restores the previous scale while paused")
	tree.paused = false
	Engine.time_scale = 1.0


## LT-018 / LT-052: walking into the warden's hall must not move the player's checkpoint.
## It used to: _wake() wrote R4/arena over the active lamp, so a player who stepped in, left
## by the auction stairs, took the ferry to R2 and pressed Reset woke up back in R4.
func _test_arena_checkpoint() -> void:
	var room := await _load_market(Vector2(1700.0, 405.0))
	var boss: Area2D = room.get_node("Tollkeeper")
	var player: CharacterBody2D = room.player
	var original_position: Vector2 = boss.position
	var original_direction: float = boss._direction
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_FROM_R4)
	var before_room: StringName = WorldState.checkpoint_room
	var before_spawn: StringName = WorldState.checkpoint_spawn

	# Step into the hall so the fight starts for real.
	player.position = Vector2(boss.trigger_x + 20.0, 405.0)
	await _frames(10)
	_check(boss.state != boss.State.SLEEP, "stepping in wakes the warden")
	_check(WorldState.checkpoint_room == before_room and WorldState.checkpoint_spawn == before_spawn,
			"entering the arena leaves the active checkpoint alone")

	# A respawn or a room's own reset can still take the player out of the closed hall.
	boss.position += Vector2(80.0, -50.0)
	boss._direction = -original_direction
	boss.health -= boss.OPEN_DAMAGE
	boss._last_attack = 1
	boss._repeats = 2
	boss.waves.append(Vector3(4210.0, 1.0, 0.0))
	boss.bells.append(Vector3(4210.0, 1.0, 380.0))
	player.position = Vector2(boss.arena_left - 260.0, 405.0)
	await _frames(40)
	_check(boss.state == boss.State.SLEEP, "leaving the hall puts the warden back to sleep")
	_check(boss.health == boss.MAX_HEALTH, "and the fight resets rather than staying half-fought")
	_check(boss.position == original_position and boss._direction == original_direction,
			"the sleeping Tollkeeper returns to its original position and facing")
	_check(boss._last_attack == -1 and boss._repeats == 0 and boss.waves.is_empty() and boss.bells.is_empty()
			and not boss._hud.visible and boss._shut == 0.0 and boss._gate.get_child(0).disabled,
			"leaving clears attack history and hazards, opens the gate, and hides the HUD")
	_check(WorldState.checkpoint_room == before_room,
			"the checkpoint is still the lamp the player actually lit")
