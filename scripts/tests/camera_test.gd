extends Node
## The close room camera: how much it shows, how it follows, and where it opens up.

const RoomCamera = preload("res://scripts/world/room_camera.gd")
const ROOMS: Dictionary[String, String] = {
	"R1": "res://scenes/rooms/r1_shallows_tutorial.tscn",
	"R2": "res://scenes/rooms/r2_shallows_hub.tscn",
	"R3": "res://scenes/rooms/r3_flooded_street.tscn",
	"R4": "res://scenes/rooms/r4_market_entrance.tscn",
	"R5": "res://scenes/rooms/r5_sunken_archive.tscn",
}

var _checks := 0
var _failures := 0
var _player: CharacterBody2D
var _camera: RoomCamera


func _ready() -> void:
	# A headless window is square; the framing is judged at the game's own shape.
	get_window().size = Vector2i(1152, 648)
	_run.call_deferred()


func _run() -> void:
	for id: String in ROOMS:
		var room := await _open(id)
		var view := _view()
		var width := _camera.limit_right - _camera.limit_left
		_check(view.size.x < width * 0.6, "%s hides most of its width (%d of %d px)" % [id, view.size.x, width])
		_check(view.has_point(_player.global_position), "%s shows the player on arrival" % id)
		_check(_inside_limits(), "%s stays inside the room" % id)
		await _close(room)
	await _test_following()
	await _test_frame("R2", Vector2(820.0, 258.0), [Vector2(570.0, 200.0), Vector2(1080.0, 200.0)], "all three hoists")
	await _test_frame("R3", Vector2(985.0, 374.0), [Vector2(1266.0, 648.0), Vector2(1492.0, 374.0)], "the log and the far landing")
	await _test_frame("R4", Vector2(1905.0, 405.0), [Vector2(1378.0, 164.0), Vector2(1700.0, 405.0)], "the crate and SW1")
	await _test_frame("R5", Vector2(2116.0, 398.0), [Vector2(1392.0, 232.0)], "the return bridge")
	await _test_arena()
	print("Camera tests: %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


func _test_following() -> void:
	var room := await _open("R1")
	_player.global_position = Vector2(1500.0, 460.0)
	await _frames(120)
	var rest := _camera.global_position
	_check(rest.x > _player.global_position.x + 60.0, "the view leads the way the player faces")
	Input.action_press(&"player_jump")
	var drift := 0.0
	for i in 50:
		await _frames(1)
		drift = maxf(drift, absf(_camera.global_position.y - rest.y))
	Input.action_release(&"player_jump")
	_check(drift < 2.0, "a jump on the spot leaves the view still (moved %.1f px)" % drift)

	await _frames(20)
	Input.action_press(&"player_up")
	await _frames(15)
	_check(absf(_camera.global_position.y - rest.y) < 2.0, "a quick press up does not move the view")
	await _frames(90)
	_check(_camera.global_position.y < rest.y - 100.0, "holding up looks up")
	Input.action_release(&"player_up")
	await _frames(90)
	_check(absf(_camera.global_position.y - rest.y) < 4.0, "letting go looks back")

	Input.action_press(&"player_left")
	Input.action_press(&"player_sprint")
	var seen := true
	for i in 150:
		await _frames(1)
		seen = seen and _view().grow(-60.0).has_point(_player.global_position + Vector2(0.0, -33.0))
	Input.action_release(&"player_left")
	Input.action_release(&"player_sprint")
	_check(seen, "a sprint and a turn keep the player well inside the view")

	_player.global_position = Vector2(2100.0, -500.0)
	_player.velocity = Vector2(0.0, 900.0)
	_camera.snap()
	_player.global_position.x = 1330.0
	seen = true
	_camera.snap()
	for i in 90:
		await _frames(1)
		seen = seen and _view().has_point(_player.global_position)
	_check(seen, "a long fall never leaves the view")
	_check(_inside_limits(), "the view stops at the room's edge")
	await _close(room)


func _test_frame(id: String, stand: Vector2, sights: Array[Vector2], what: String) -> void:
	var room := await _open(id)
	_player.global_position = stand
	await _frames(150)
	var view := _view()
	var shown := view.has_point(_player.global_position)
	for sight: Vector2 in sights:
		shown = shown and view.has_point(sight)
	_check(shown, "%s: the wide shot shows %s" % [id, what])
	await _close(room)


func _test_arena() -> void:
	var room := await _open("R4")
	var boss: Area2D = room.get_node("Tollkeeper")
	_player.global_position = Vector2(boss.arena_left + 160.0, 405.0)
	boss.begin(boss.State.INTRO)
	await _frames(100)
	var view := _view()
	_check(view.has_point(boss.global_position) and view.has_point(_player.global_position)
			and view.has_point(Vector2(boss.global_position.x, boss.rack.mouth_y() - 40.0)),
			"the shot holds the player, the Tollkeeper and the bells above it")
	_check(view.position.x > boss.arena_left - 160.0 and view.end.x < boss.arena_right + 160.0,
			"and does not stray past the hall's walls")
	boss._sleep()
	await _frames(150)
	_check(is_equal_approx(snappedf(_camera.zoom.x, 0.01), 1.25), "the view closes in again when the fight ends")
	await _close(room)


func _open(id: String) -> Node:
	WorldState.new_game()
	Health.flames = 5
	var room: Node = (load(ROOMS[id]) as PackedScene).instantiate()
	add_child(room)
	_player = room.get_node("Player")
	_camera = get_viewport().get_camera_2d() as RoomCamera
	await _frames(10)
	return room


func _close(room: Node) -> void:
	room.queue_free()
	await _frames(2)


func _view() -> Rect2:
	var size := _camera.get_viewport_rect().size / _camera.zoom
	return Rect2(_camera.get_screen_center_position() - size * 0.5, size)


func _inside_limits() -> bool:
	var limits := Rect2(_camera.limit_left, _camera.limit_top, _camera.limit_right - _camera.limit_left,
			_camera.limit_bottom - _camera.limit_top)
	return limits.grow(1.0).encloses(_view())


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAIL: " + what)
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
