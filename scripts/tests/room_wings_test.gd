extends Node
## Run with: godot --headless --fixed-fps 60 --path . res://scenes/tests/room_wings_test.tscn
## The approach built onto the west of R2 to R5 can be crossed both ways with real input, its
## water never traps anyone, and no room tells the player what to do in words.

const ROOMS: Dictionary[String, String] = {
	"R1": "res://scenes/rooms/r1_shallows_tutorial.tscn",
	"R2": "res://scenes/rooms/r2_shallows_hub.tscn",
	"R3": "res://scenes/rooms/r3_flooded_street.tscn",
	"R4": "res://scenes/rooms/r4_market_entrance.tscn",
	"R5": "res://scenes/rooms/r5_sunken_archive.tscn",
}
## Start and landing of each jump.
const HOPS: Dictionary[String, Array] = {
	"R2": [[Vector2(-1080, 700), Vector2(-880, 712)], [Vector2(-740, 712), Vector2(-520, 700)],
		[Vector2(-540, 700), Vector2(-740, 712)], [Vector2(-910, 712), Vector2(-1100, 700)],
		# up the trestles to the viewpoint
		[Vector2(-545, 700), Vector2(-460, 616)], [Vector2(-415, 616), Vector2(-300, 534)],
		[Vector2(-250, 534), Vector2(-140, 452)], [Vector2(-85, 452), Vector2(-15, 376)], [Vector2(5, 376), Vector2(90, 304)],
		# by the ticket booth instead: crate, awning, roof, landing, bridge
		[Vector2(85, 700), Vector2(135, 628)], [Vector2(160, 628), Vector2(230, 556)], [Vector2(230, 556), Vector2(300, 476)],
		[Vector2(415, 476), Vector2(510, 398)]],
	"R3": [[Vector2(-880, 374), Vector2(-690, 374)], [Vector2(-635, 374), Vector2(-460, 340)],
		[Vector2(-395, 340), Vector2(-220, 366)], [Vector2(-155, 366), Vector2(-50, 374)],
		[Vector2(-70, 374), Vector2(-180, 366)], [Vector2(-245, 366), Vector2(-420, 340)],
		[Vector2(-485, 340), Vector2(-660, 374)], [Vector2(-725, 374), Vector2(-890, 374)],
		# up out of the workshop
		[Vector2(430, 680), Vector2(380, 604)], [Vector2(365, 604), Vector2(314, 527)],
		[Vector2(300, 527), Vector2(248, 450)], [Vector2(235, 450), Vector2(180, 374)],
		# out of the tide shaft at Low Tide, up its ledges to the lever, from either side of each
		[Vector2(1100, 554), Vector2(1075, 464)], [Vector2(1060, 554), Vector2(1075, 464)],
		[Vector2(1085, 464), Vector2(1020, 374)], [Vector2(1060, 464), Vector2(1020, 374)]],
	"R4": [[Vector2(-480, 405), Vector2(-300, 398)], [Vector2(-250, 398), Vector2(-80, 405)],
		[Vector2(-110, 405), Vector2(-270, 398)], [Vector2(-325, 398), Vector2(-490, 405)],
		# the porch of the cashier's booth
		[Vector2(470, 405), Vector2(545, 343)], [Vector2(570, 343), Vector2(640, 280)], [Vector2(665, 280), Vector2(740, 216)],
		# out of the raised basin, which is only knee-deep at Low Tide
		[Vector2(1505, 252), Vector2(1560, 200)], [Vector2(1560, 200), Vector2(1575, 112)], [Vector2(1570, 112), Vector2(1630, 16)]],
	"R5": [[Vector2(-180, 306), Vector2(-250, 226)], [Vector2(-400, 226), Vector2(-460, 146)],
		[Vector2(-620, 146), Vector2(-680, 66)], [Vector2(20, 366), Vector2(-40, 306)],
		[Vector2(-670, 66), Vector2(-500, -20)], [Vector2(-450, -20), Vector2(-280, 20)],
		[Vector2(-220, 20), Vector2(-50, 110)]],
}

## Where a fall into the water starts, and the dry footing a player can climb out to without the
## Diving Bell.
const SWIMS: Dictionary[String, Array] = {
	"R1": [[Vector2(-820, 560), Vector2(-900, 618)], [Vector2(-790, 560), Vector2(-680, 618)]],
	"R2": [[Vector2(-1000, 640), Vector2(-1100, 700)], [Vector2(-990, 640), Vector2(-900, 712)],
		[Vector2(-630, 640), Vector2(-740, 712)], [Vector2(-630, 640), Vector2(-530, 700)]],
	"R3": [[Vector2(-800, 320), Vector2(-890, 374)], [Vector2(-800, 320), Vector2(-710, 374)],
		[Vector2(-560, 320), Vector2(-650, 374)], [Vector2(-560, 320), Vector2(-470, 340)],
		[Vector2(-320, 320), Vector2(-410, 340)], [Vector2(-320, 320), Vector2(-230, 366)],
		[Vector2(-110, 330), Vector2(-50, 374)], [Vector2(1140, 480), Vector2(1090, 554)]],
	"R4": [[Vector2(-400, 340), Vector2(-490, 405)], [Vector2(-400, 340), Vector2(-310, 398)],
		[Vector2(-180, 340), Vector2(-260, 398)], [Vector2(-180, 340), Vector2(-90, 405)]],
}

var _checks := 0
var _failures := 0


func _ready() -> void:
	for id: String in ROOMS:
		WorldState.new_game()
		var room: TransitionRoom = (load(ROOMS[id]) as PackedScene).instantiate()
		add_child(room)
		await _frames(5)
		_check_wordless(id, room)
		for hop: Array in HOPS.get(id, []):
			Health.flames = 5
			await _jump(id, room.player, hop[0], hop[1])
		for swim: Array in SWIMS.get(id, []):
			Health.flames = 5
			await _fall_in(id, room.player, swim[0], swim[1])
		room.queue_free()
		await _frames(3)
	print("Room wing tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Nothing is written in a room but its name.
func _check_wordless(id: String, room: Node) -> void:
	var words: Array[String] = []
	for label: Control in room.find_children("*", "Label", true, false) + room.find_children("*", "RichTextLabel", true, false):
		if label.is_visible_in_tree() and label.name != &"AreaTitle" \
				and not (label.get(&"text") as String).is_empty():
			words.append(str(room.get_path_to(label)))
	_check(words.is_empty(), "%s gives no written directions (found %s)" % [id, words])


func _jump(id: String, player: CharacterBody2D, from: Vector2, to: Vector2) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = from
	await _frames(30)
	_check(player.is_on_floor() and absf(player.global_position.y - from.y) < 4.0, "%s: %s is a surface" % [id, from])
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
	_check(landed, "%s: jump from %s lands at %s (got %s)" % [id, from, to, player.global_position])


## Water has to act like water: it takes the player in, holds them up at the surface, and lets
## them swim to the bank and climb out.
func _fall_in(id: String, player: CharacterBody2D, from: Vector2, to: Vector2) -> void:
	player.velocity = Vector2.ZERO
	player.global_position = from
	await _frames(150)
	var depth: float = player.get_water_depth()
	_check(player.is_underwater() and not player.is_on_floor() and absf(depth - player.FLOAT_DEPTH) < 6.0,
			"%s: a fall from %s ends afloat (depth %.0f)" % [id, from, depth])
	var action := &"player_right" if to.x > from.x else &"player_left"
	Input.action_press(action)
	Input.action_press(&"player_jump")
	var out := false
	for i in 240:
		await get_tree().physics_frame
		if absf(player.global_position.x - to.x) < 12.0:
			Input.action_release(action)
		if player.is_on_floor() and absf(player.global_position.y - to.y) < 4.0:
			out = true
			break
	Input.action_release(action)
	Input.action_release(&"player_jump")
	await _frames(5)
	_check(out, "%s: from the water at %s out onto %s (got %s)" % [id, from, to, player.global_position])


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		printerr("FAIL: ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
