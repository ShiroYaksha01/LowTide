extends TransitionRoom
## F6 only. RoomTransitions rebuilds this fixture on defeat, reset and boundary trips.
const Street = preload("res://scripts/tests/r3_combat_street.gd")
const Enemy = preload("res://scripts/enemies/enemy.gd")
const Mite = preload("res://scripts/enemies/soot_mite.gd")
const Moth = preload("res://scripts/enemies/lamp_moth.gd")
const Sentry = preload("res://scripts/enemies/drowned_sentry.gd")
const LAB: StringName = &"r3_combat_lab"
const MARKET: StringName = &"market"
const GALLERY: StringName = &"gallery"
const WAVES: Array[int] = [3, 2, 3]
const LAMPS: Dictionary = {Ids.R1: "R1   /   Strand", Ids.R2: "CP1   /   Hub",
	Ids.R5: "CP2   /   Archive", Ids.R6: "CP3   /   Conduit"}


class Run extends RefCounted:
	var elapsed: float = 0.0
	var finish: float = -1.0
	var deaths: Array[int] = [0, 0, 0]
	var clears: Array[float] = [0.0, 0.0, 0.0]
	var retry: int = -1


var run: Run
var wave: int = 0
var started: float = 0.0
var last_tick: int
var enemies: Array[Enemy] = []
var clock: Label = Label.new()
var checkpoint: StringName
var retrying: int = -1
var returning: StringName
@onready var street: Street = $Street


# Respawn resolves a named spawn before the destination enters the tree. Use a
# private copy of the marker. The real checkpoint ID and spawn never change.
func find_spawn(id: StringName) -> RoomSpawn:
	var point: RoomSpawn = super(id)
	# The transition service validates this same marker again after _ready()
	# has consumed the retry. Do not replace its tide with the lamp's tide then.
	if point != null and id == Ids.SPAWN_CHECKPOINT and not is_inside_tree():
		var session: Run = WorldState.get_meta(LAB)
		if session.retry >= 0:
			point.position = Street.POINTS[session.retry]
			point.entry_tide = GameTypes.Tide.HIGH if session.retry == 2 else GameTypes.Tide.LOW
		elif WorldState.checkpoint_room == Ids.R6:
			point.entry_tide = GameTypes.Tide.HIGH
	return point


func _enter_tree() -> void:
	if arrival_spawn_id.is_empty():
		run = Run.new()
		WorldState.set_meta(LAB, run)
		WorldState.tide = GameTypes.Tide.LOW
		WorldState.gain_ability(Ids.LANTERN_DASH)
		player.position = $Street/Gallery.position
	else:
		run = WorldState.get_meta(LAB)
		player.position = find_spawn(arrival_spawn_id).position
	checkpoint = WorldState.checkpoint_room
	# Only the F6 process maps the active lamp to a test boundary.
	if not RoomTransitions.register_room(checkpoint, scene_file_path) \
			or not RoomTransitions.register_room(LAB, scene_file_path):
		push_error("R3 combat must be launched separately with F6")
		return


func _exit_tree() -> void:
	# The registry has no unregister API. Release only the fixture's mappings.
	for id: StringName in [checkpoint, LAB]:
		if RoomTransitions._rooms.get(id) == scene_file_path:
			RoomTransitions._rooms.erase(id)


func _ready() -> void:
	last_tick = Time.get_ticks_usec()
	clock.position = Vector2(22, 12)
	clock.add_theme_font_size_override(&"font_size", 20)
	clock.add_theme_constant_override(&"outline_size", 6)
	clock.add_theme_color_override(&"font_color", Color("#fff1cf"))
	$Street/UI.add_child(clock)
	if arrival_spawn_id == Ids.SPAWN_CHECKPOINT and run.retry >= 0:
		retrying = run.retry
		run.retry = -1
		Health.oil = Health.START_OIL
		Health.refill()
	elif arrival_spawn_id in [Ids.SPAWN_CHECKPOINT, MARKET, GALLERY]:
		_boundary()
		return
	for i: int in WAVES.size():
		street.station("Start " + Street.NAMES[i], Street.POINTS[i], _start.bind(i), _ready_for.bind(i))
	street.station("Leave for R2", $Street/Gallery.position, _travel.bind(GALLERY), _idle)
	street.station("Enter Market", $Street/Market.position, _market, _lit)
	$Street/Player/Camera.snap()


func _boundary() -> void:
	returning = Ids.SPAWN_FROM_R2
	street.boundary = LAMPS[checkpoint] if arrival_spawn_id == Ids.SPAWN_CHECKPOINT else "R2   /   Gallery"
	if arrival_spawn_id == MARKET:
		returning = Ids.SPAWN_FROM_R4
		street.boundary = "R4   /   Market"
		var splits: Label = Label.new()
		splits.position = Vector2(300, 90)
		splits.add_theme_font_size_override(&"font_size", 22)
		for i: int in WAVES.size():
			splits.text += "%d   %s     %.2fs     /     Deaths %d\n" % [
				i + 1, Street.NAMES[i], run.clears[i], run.deaths[i]]
		$Street/UI.add_child(splits)
	street._block(119, 22, 136, 26)
	street._block(119, 12, 120, 22)
	street._block(135, 12, 136, 22)
	$Street/Player/Camera.limit_right = 4800
	$Street/Player/Camera.snap()
	street.station("Return to R3", player.position, _travel.bind(returning), _idle)
	street.queue_redraw()


func _travel(destination: StringName) -> void:
	RoomTransitions.travel_to(LAB, destination)


func _idle() -> bool:
	return street.fight < 0 and not Respawn.is_respawning() and not RoomTransitions.is_travelling()


func _lit() -> bool:
	return _idle() and street.raised() and WorldState.has_flag(Street.CLEARS[0]) \
		and WorldState.has_flag(Street.CLEARS[1]) and WorldState.has_flag(Street.CLEARS[2])


func _market() -> void:
	if run.finish < 0:
		run.finish = run.elapsed
		print("R3 first Market %.2fs | clears %.2fs / %.2fs / %.2fs | deaths %s" % [
			run.finish, run.clears[0], run.clears[1], run.clears[2], run.deaths])
	_travel(MARKET)


func _ready_for(i: int) -> bool:
	if not _idle() or WorldState.has_flag(Street.CLEARS[i]) or street.controller.is_changing:
		return false
	if i > 0 and not WorldState.has_flag(Street.CLEARS[i - 1]):
		return false
	return street.raised() if i == 2 else WorldState.tide == GameTypes.Tide.LOW


func _start(i: int) -> void:
	run.retry = i
	if retrying == i:
		Health.oil = Health.START_OIL
		Health.refill()
	retrying = -1
	started = run.elapsed
	street.fight = i
	street.notice_left = 0
	street.refresh()
	wave = 0
	print("R3 %d %s start at %.2fs" % [i + 1, Street.NAMES[i], started])
	_spawn_wave()


# Choose the far end if a kill left the player on the next spawn.
func _away(a: int, b: int) -> int:
	return a if absf(player.position.x - a) > absf(player.position.x - b) else b


func _spawn_wave() -> void:
	street.frame_wave(wave)
	match [street.fight, wave]:
		[0, 0]:
			_spawn(Mite.new(), 1670, 1472, 92)
			_spawn(Mite.new(), 2280, 1472, 30)
		[0, 1]:
			_spawn(Sentry.new(), _away(1780, 2110), 1472, 190)
		[0, 2]:
			if player.position.x < 1936:
				_spawn(Sentry.new(), 2080, 1472, 190)
				_spawn(Mite.new(), 2250, 1472, 52)
			else:
				_spawn(Sentry.new(), 1790, 1472, 190)
				_spawn(Mite.new(), 1620, 1472, 52)
		[1, 0]:
			_spawn(Moth.new(), 270, 1252)
			_spawn(Mite.new(), 170, 1536, 76)
			_spawn(Mite.new(), 408, 1536, 80)
		[1, 1]:
			_moth(140, 1284, 256)
			_moth(420, 1218, 238)
			_spawn(Mite.new(), _away(192, 392), 1536, 90)
		[2, 0]:
			_spawn(Moth.new(), 1270, 388)
			_spawn(Moth.new(), 1624, 315)
		[2, 1]:
			_moth(2120, 274, 2230)
			_spawn(Mite.new(), _away(2510, 2630), 320, 94)
		[2, 2]:
			_spawn(Sentry.new(), _away(2460, 2628), 320, 98)
			_moth(2672, 142, 2544)


# The previous wave can end on a plank or in midair.
func _moth(x: int, y: int, alternate: int) -> void:
	var center: Vector2 = player.position - Vector2(0, 32)
	if center.distance_to(Vector2(x, y)) < 90:
		x = _away(x, alternate)
	_spawn(Moth.new(), x, y)


func _spawn(enemy: Enemy, x: int, y: int, extent: int = 0) -> void:
	if enemy is Mite:
		enemy.patrol = extent
	elif enemy is Sentry:
		enemy.patrol = extent
	enemy.position = Vector2(x, y)
	enemies.append(enemy)
	enemy.defeated.connect(_defeated.bind(enemy), CONNECT_ONE_SHOT)
	add_child(enemy)


func _defeated(enemy: Enemy) -> void:
	enemies.erase(enemy)
	if not enemies.is_empty():
		return
	if wave + 1 == WAVES[street.fight]:
		# Commit before a same-frame defeat can send the player back.
		WorldState.set_flag(Street.CLEARS[street.fight])
		if street.fight == 1:
			WorldState.set_flag(Street.FREE)
		_end.call_deferred("clear")
	else:
		_next.call_deferred()


func _next() -> void:
	if street.fight >= 0 and not Respawn.is_respawning():
		wave += 1
		_spawn_wave()


func _end(result: String) -> void:
	var i: int = street.fight
	if i < 0:
		return
	if WorldState.has_flag(Street.CLEARS[i]):
		result = "clear"
	if Respawn.is_dying():
		run.deaths[i] += 1
	if not Respawn.is_respawning():
		run.retry = -1
	var seconds: float = run.elapsed - started
	if result == "clear":
		run.clears[i] = seconds
		street.notice(["Grille open   /   Go west to D", "Shackle released   /   Log low   /   Climb to F",
			"Market lit   /   Climb the switchbacks"][i])
		Sound.play(&"switch", player.position)
	print("R3 %d %s %s | %.2fs | deaths %d | elapsed %.2fs" % [
		i + 1, Street.NAMES[i], result, seconds, run.deaths[i], run.elapsed])
	for enemy: Enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	street.fight = -1
	street.frame_wave(0)
	street.refresh()


func _physics_process(_delta: float) -> void:
	if street.fight < 0:
		if retrying >= 0 and player.position.distance_to(Street.POINTS[retrying]) > 80:
			retrying = -1
		return
	if Respawn.is_respawning():
		_end("death" if Respawn.is_dying() else "reset")
		return
	var pos: Vector2 = player.position
	match street.fight:
		0:
			if pos.y < 1280:
				_end("retreat")
		1:
			if pos.x > 612:
				_end("retreat")
		2:
			if pos.y > 538:
				Respawn.respawn(Respawn.REASON_OUT_OF_BOUNDS)
				_end("fall")
			elif pos.x < 882:
				_end("retreat")


func _objective() -> String:
	if not returning.is_empty():
		return "Return through the center of the landing"
	if street.fight >= 0:
		if enemies.any(func(e: Enemy) -> bool: return e is Sentry):
			return "R · Retry     /     Jump the charge and slash during recovery"
		if enemies.any(func(e: Enemy) -> bool: return e is Moth):
			return "R · Retry     /     {up} + {slash} · Slash up"
		return "R · Retry     /     {slash} · Slash     /     Tap {sprint} · Dodge"
	if not WorldState.has_flag(Street.CLEARS[0]):
		return "Follow the drain steps down to flag 1   /   Workshop"
	if not WorldState.has_flag(Street.FREE):
		return "Cross the service shelves west to flag 2   /   Mill race"
	if street.controller.is_changing:
		return "Wait for the log to settle"
	if not street.raised():
		if player.position.x > 1600 and player.position.y < 540:
			return "Log low   /   Drop between the loading stages to B"
		return "Climb the west stair to F and raise the log"
	if not WorldState.has_flag(Street.CLEARS[2]):
		return "Start at flag 3 on the west bank   /   Market approach"
	return "Market open   /   T · Test Low return"


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		last_tick = Time.get_ticks_usec()


func _process(delta: float) -> void:
	# Hit-stop can change the time scale between physics and rendering.
	var now: int = Time.get_ticks_usec()
	if not Respawn.is_respawning() and returning.is_empty() and not player.is_down() \
			and not RoomTransitions.is_travelling() and run.finish < 0:
		run.elapsed += (now - last_tick) / 1000000.0
	last_tick = now
	var tide: String = "High" if WorldState.tide == GameTypes.Tide.HIGH else "Low"
	if street.controller.is_changing:
		tide = "Rising" if WorldState.tide == GameTypes.Tide.HIGH else "Falling"
	var time: float = snappedf(run.elapsed, 0.01)
	clock.text = "R3    /    %02d:%05.2f    ·    %s" % [floori(time / 60), fmod(time, 60), tide]
	var i: int = street.fight
	if i >= 0:
		clock.text += "     /     %s     %d of %d    ·    %.1fs    ·    Deaths %d" % [
			Street.NAMES[i], wave + 1, WAVES[i], run.elapsed - started, run.deaths[i]]
	elif WorldState.has_flag(Street.OPEN):
		clock.text += "     /     F to A open"
	elif WorldState.has_flag(Street.HANDLE):
		clock.text += "     /     Brass handle"
	street.hint(delta, _objective())
